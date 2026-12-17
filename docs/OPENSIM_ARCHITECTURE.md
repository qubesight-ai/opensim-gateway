# OpenSIM Gateway â€” Technical Architecture

This document describes the provider-agnostic architecture of **OpenSIM Gateway**, focusing on the fork's core additions on top of `sparkcyf/android-voice-sip-agent` `v0.4.4`.

---

## 1. End-to-End Signaling and Media Flow

```mermaid
sequenceDiagram
    participant Caller as PSTN / Mobile Caller
    participant Modem as Android Cellular Modem (SIM)
    participant VSA as OpenSIM Gateway (App + Shizuku Helper)
    participant SIP as SIP Server (e.g. LiveKit SIP / PBX)
    participant Endpoint as Conversational AI / Voice Endpoint

    Caller->>Modem: Incoming Cellular Call
    Modem->>VSA: Telecom InCallService (STATE_RINGING)
    VSA->>SIP: SIP INVITE over TLS :5061 (noRegister, SDP + SDES-SRTP)
    SIP-->>VSA: 401/407 Digest Challenge
    VSA->>SIP: SIP INVITE with Digest Auth + P-Asserted-Identity + X-VSA-SIMSLOT
    SIP->>Endpoint: Dispatch Room / Session
    SIP-->>VSA: 200 OK (SRTP negotiated)
    VSA->>Modem: Call.answer() -> STATE_ACTIVE
    VSA->>Modem: Hardware Mic Mute sequence (mic_mute=hardware)
    VSA->>Modem: Open Direct Telephony Tap (VOICE_DOWNLINK + TYPE_TELEPHONY) + Mute Earpiece
    VSA<<-->>SIP: Bidirectional Encrypted Audio (SRTP: Opus / PCMU)
    SIP<<-->>Endpoint: Bidirectional Real-Time Audio
    Caller->>Modem: Hangup
    VSA->>SIP: SIP BYE
    VSA->>Modem: Close Audio Tap & Restore Earpiece Stream
```

---

## 2. Contribution 1: SIP `noRegister` Mode

### Problem
Upstream `android-voice-sip-agent` `v0.4.4` unconditionally sets `AccountConfig.regConfig.registrarUri` and gates `EndpointStatus.ready` on receiving a `200 OK` response to `SIP REGISTER`.

INVITE-only SIP infrastructures (such as **LiveKit SIP Inbound Trunks**) intentionally reject `REGISTER` requests with `405 Method Not Allowed`, preventing the gateway from ever becoming ready without deploying an intermediate PBX (such as Asterisk or Kamailio).

### Solution
When `sipRegister = false` (`--ez register false`):
1. `PjsipConfig` carries `register: Boolean = true` (default `true` preserves 100% upstream behavior).
2. `PjsipEndpoint` leaves `regConfig.registrarUri` empty and sets `regConfig.registerOnAdd = false`, so PJSIP sends **zero `REGISTER` packets**.
3. `PjsipEndpoint` retains `sipConfig.authCreds` (`AuthCredInfo("digest", "*", user, 0, password)`) and TLS certificate verification (`verifyServer = true`, Android system CAs or custom PEM bundle), allowing PJSIP to answer `401`/`407` Digest challenges on outbound `INVITE`s directly.
4. `PjsipEndpoint` marks itself `ready = true` (`detail = "direct (pjsua2, noRegister)"`) immediately after endpoint/account initialization.
5. `PjsipCall` resolves the destination SIP URI cleanly using `domain` / `server`, `port`, and `transport=tls`.

---

## 3. Contribution 2: Unisoc Hardware Mic Mute Fix (`MicMuteMode`)

### Empirical Diagnosis on OUKITEL C17 (Android 16 Go, Unisoc UMS312 / `audio.primary.ums312.so`)
During live cellular testing with `audio_method=2:direct`:
- When `CellularLeg` called `GatewayInCallService.setMuted(true)` on `STATE_ACTIVE`, Android Telecom invoked `AudioManager.setMicrophoneMute(true)` â†’ `AudioFlinger::setMicMute(true)` â†’ Unisoc HAL `adev_set_mic_mute(adev, 1)`.
- In `audio.primary.ums312.so`:
  - `voice_set_mic_mute()` sets `adev->mic_mute = 1` and, when `(adev->mode & ~1) == 2` (`MODE_IN_CALL` or `MODE_IN_COMMUNICATION`), sets ALSA mixer control `VBC_UL_MUTE = "enable"` to mute the physical handset microphone in DSP hardware.
  - However, `in_read_pcm_data()` unconditionally checks `if (adev->mic_mute)` and executes `memset(buffer, 0, bytes)` on **all** capture streams â€” failing to exempt `AUDIO_SOURCE_VOICE_DOWNLINK` (`AUDIO_DEVICE_IN_TELEPHONY_RX`).
  - Result: Downlink capture produced 100% digital zeros (`downPeak5s=0`) until the user manually unmuted in the dialer, even though `earpiece_mute=on` (`STREAM_VOICE_CALL` mute) did not interfere with downlink capture.

### Architectural Fix (`MicMuteMode`)

```mermaid
flowchart TD
    A["Call reaches STATE_ACTIVE (MODE_IN_CALL = 2)"] --> B{"mic_mute mode?"}
    B -- "telecom (default)" --> C["Hold InCallService.setMuted(true)<br/>(Upstream v0.4.4 behavior)"]
    B -- "off" --> D["Skip Telecom setMuted(true)<br/>Open CallAudioTap directly"]
    B -- "hardware (Unisoc fix)" --> E["1. InCallService.setMuted(true) in MODE_IN_CALL<br/>-> Latches hardware VBC_UL_MUTE = enable"]
    E --> F["2. PrivilegedService verifies MODE_IN_CALL & isMicrophoneMute=true<br/>-> Temporarily sets AudioManager.mode = MODE_CALL_REDIRECT (5)"]
    F --> G["3. Release Telecom mute: InCallService.setMuted(false) while mode=5<br/>-> Clears HAL adev->mic_mute = 0 (unblocks VOICE_DOWNLINK)<br/>-> HAL skips platform_set_mic_mute (VBC_UL_MUTE stays enabled)"]
    G --> H["4. finally: PrivilegedService sets mode = MODE_NORMAL<br/>-> AudioService restores Telecom's MODE_IN_CALL (2)"]
    H --> I["5. Open Direct CallAudioTap + earpiece_mute=on"]
```

- **Live validation (OUKITEL C17, Android 16 Go, Unisoc UMS312 only):** Confirmed automatic call answer, `hardware mic mute: unlatched global mic_mute in mode=5; restored mode=2`, `earpiece_mute=on`, and immediate bidirectional audio (`downPeak=1453`, `upPeak=25980`, `0` lost RTP packets) without manual intervention.
- **Fail-safe restoration:** The `MODE_CALL_REDIRECT` hold is wrapped in a guaranteed `finally` block so the audio mode is always returned to Telecom even if an IPC or timing error occurs.
- **Next-call hygiene:** On subsequent normal user calls, Unisoc's `voice_start_call()` synchronizes `VBC_UL_MUTE` to `adev->mic_mute` (`0`), restoring normal handset microphone operation automatically.
- **Runtime switchability:** Operators can switch between `telecom`, `hardware`, and `off` at runtime via ADB (`--es op mic-mute --es mode <value>`) without rebuilding the APK.

---

## 4. Cellular Network Considerations (VoLTE vs. 3G CSFB)

On devices or carriers where VoLTE/IMS is unavailable (`ImsService = UNAVAILABLE`), an LTE-attached handset relies on **Circuit-Switched Fallback (CSFB)** to drop from LTE to 3G UMTS when an incoming call page arrives.

If LTE signal quality is weak (`RSRP < -105 dBm`, `RSRQ < -18 dB`) or triggers a cross-LAC cell reselection during fallback, the carrier may time out paging and send incoming calls straight to voicemail before Android's Telecom stack receives any event.

Because all SIP/TLS/SRTP signaling and media flow over **Wi-Fi**, locking the gateway SIM to **3G WCDMA/UMTS** (when the carrier maintains 3G voice coverage) eliminates CSFB latency and fallback failures completely. Operators should verify local carrier 3G availability before applying this optimization.

---

## 5. Audio Tap Internals

For complete details on Android's `AudioRecord` / `AudioTrack` call interception permissions, Shizuku `UserService` UID 2000 boundaries, `PcmSocketPort`, and `LocalOutputMute`, refer to [../TECHNICAL.md](../TECHNICAL.md) and the Android AOSP source audits in [`docs/`](./).
