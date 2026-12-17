# Integrating OpenSIM Gateway with Self-Hosted LiveKit SIP

This guide shows how to connect **OpenSIM Gateway** (running on a rootless Android phone with a physical SIM) directly to a **self-hosted LiveKit Server + LiveKit SIP** instance â€” with **no Asterisk, no VPN, no Twilio, and no LiveKit Cloud dependency**.

Once bridged into a LiveKit Room, you can attach **any** conversational AI agent (LiveKit Agents, custom WebRTC workers, or your choice of STT/LLM/TTS providers).

---

## Architecture

```mermaid
flowchart LR
    SIM["Physical SIM<br/>(Cellular Network)"] <-->|"3G/4G Voice"| C17["Android Phone<br/>OpenSIM Gateway<br/>(noRegister + TLS + SRTP)"]
    C17 -->|"SIP INVITE TLS :5061<br/>Digest Auth + Mandatory SRTP"| LKSIP["LiveKit SIP<br/>(Self-Hosted, Docker)"]
    LKSIP <-->|"Local WS + Redis"| LK["LiveKit Server<br/>(Self-Hosted)"]
    LK <-->|"LiveKit Room"| AGENT["Any Voice AI Agent<br/>(Your STT / LLM / TTS)"]
```

---

## Prerequisites

1. A self-hosted **LiveKit Server** + **Redis** + valid TLS certificate for your SIP domain (e.g., `sip.example.com` via Let's Encrypt / Caddy / Nginx).
2. Firewall ports open **only** as required for encrypted SIP + media:
   - `TCP 5061` (SIP over TLS â€” keep unencrypted `5060` closed externally)
   - `UDP 10000-20000` (SRTP media range matching your `sip-config.yaml`)
3. An Android 11â€“16 device with **Shizuku** running and **OpenSIM Gateway** installed.

---

## Step 1: Configure Self-Hosted `livekit/sip`

Copy [examples/livekit-sip/sip-config.example.yaml](../examples/livekit-sip/sip-config.example.yaml) to your server and replace all placeholders (`sip.example.com`, API key/secret, TLS certificate paths):

Key hardening settings included in the template:
- `tls.min_version: tls1.2` with a valid CA-signed certificate (validated by Android's system trust store when `tls_verify=true`).
- `max_active_calls: 1` (matches a single-SIM gateway and caps blast radius).
- `symmetric_rtp: true` and `ignore_local_addr_in_sdp: true` (essential for Android handsets behind home/office Wi-Fi NAT).
- `enable_jitter_buffer: true` (smooths bursty audio HAL read/write timing on budget SoCs such as Unisoc).

---

## Step 2: Create a LiveKit SIP Inbound Trunk & Dispatch Rule

Use the LiveKit CLI (`lk`) or Server API against your self-hosted LiveKit Server (`http://127.0.0.1:7880`) with the sanitized templates in [examples/livekit-sip/](../examples/livekit-sip/):

1. Edit [inbound-trunk.example.json](../examples/livekit-sip/inbound-trunk.example.json):
   - Set a strong random `auth_username` and `auth_password` (Digest Authentication â€” does not require a static IP on the Android device).
   - Keep `"media_encryption": "SIP_MEDIA_ENCRYPT_REQUIRE"` to enforce mandatory SRTP.
   - Map `P-Asserted-Identity` and `X-VSA-SIMSLOT` via `headers_to_attributes` so your agent receives the caller number and SIM slot metadata.
2. Edit [dispatch-rule.example.json](../examples/livekit-sip/dispatch-rule.example.json):
   - Bind the rule to your newly created `trunk_ids`.
   - Set `roomPrefix` and your agent's `agentName` (any LiveKit Agents worker or custom participant).

Create both resources:

```bash
export LIVEKIT_URL="http://127.0.0.1:7880"
export LIVEKIT_API_KEY="CHANGE_ME_LIVEKIT_API_KEY"
export LIVEKIT_API_SECRET="CHANGE_ME_LIVEKIT_API_SECRET"

lk sip inbound create inbound-trunk.json
lk sip dispatch create dispatch-rule.json
```

---

## Step 3: Provision OpenSIM Gateway on Android

Use the example script in [examples/adb/provision-direct-sip.example.sh](../examples/adb/provision-direct-sip.example.sh) (or `.ps1` on Windows) with your SIP domain, Digest credentials, and target identifier (`numbers[0]` from your inbound trunk, e.g. `sim-gateway-inbound`).

Verify readiness:

```bash
adb shell am broadcast \
  -n io.github.sparkcyf.voicesipagent/io.github.sparkcyf.voicesipagent.app.AdbControlReceiver \
  --es op status
```

Confirm:
- `ready=true (Gateway ready)`
- `sip=ready (direct (pjsua2, noRegister))`
- `shizuku=CONNECTED`
- `audioReady=true`
- `audio_method=2:direct` (recommended on Unisoc/MediaTek devices where Android's Call Redirection API yields digital silence)
- `earpiece_mute=on`
- `mic_mute=hardware` (verified on OUKITEL C17 / Android 16 Go / Unisoc UMS312; use `telecom` on Pixel/Qualcomm devices where `VOICE_DOWNLINK` is unaffected by global mic mute)

---

## Step 4: Connect Any Conversational AI Agent

Any LiveKit-compatible agent subscribed to `agentName` will automatically be dispatched into the room when a cellular call arrives. Your agent can use any combination of:
- **STT:** Deepgram, Whisper, Google STT, Azure, self-hosted ASR, etc.
- **LLM:** OpenAI-compatible endpoints, NVIDIA NIM, OpenRouter, Anthropic, Gemini, local vLLM/Ollama, etc.
- **TTS:** ElevenLabs, Cartesia, OpenAI TTS, Piper, Kokoro, etc.

OpenSIM Gateway remains completely decoupled from your AI stack â€” it only speaks standard SIP/TLS/SRTP.

---

## Troubleshooting

| Symptom | Likely Cause | Action |
|---|---|---|
| Incoming call goes straight to voicemail; Android `Telecom` logs 0 calls | Weak LTE signal + no VoLTE/IMS causing CSFB paging timeout | Check `dumpsys telephony.registry`. If carrier supports 3G voice, lock gateway SIM to 3G WCDMA/UMTS while keeping Wi-Fi active for SIP. |
| Call answers, agent greeting plays, but agent cannot hear caller (`downPeak5s=0` in `VsaTap`) | Vendor Audio HAL zeroes `VOICE_DOWNLINK` when Telecom `setMuted(true)` is active (confirmed on Unisoc UMS312) | Switch to `--es op mic-mute --es mode hardware` (or compare with `--es mode off`). |
| LiveKit SIP logs `405 Method Not Allowed` | `register=true` is still enabled | Re-run `provision` with `--ez register false`. |
| TLS handshake fails | Self-signed certificate without custom CA bundle | Use a public CA cert (e.g., Let's Encrypt) with `--es tls_ca system`, or provide a PEM CA file via `--es tls_ca /path/to/ca.pem`. |
