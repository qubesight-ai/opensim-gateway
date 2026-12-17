# OpenSIM Gateway

**Your SIM. Your infrastructure. Your AI.**

[![License: GPL v2+](https://img.shields.io/badge/License-GPLv2%2B-blue.svg)](LICENSE)
[![Release: v0.1.0-alpha](https://img.shields.io/badge/release-v0.1.0--alpha-orange.svg)](CHANGELOG.md)
[![Android: 11â€“16 (Rootless + Shizuku)](https://img.shields.io/badge/Android-11--16%20(Rootless)-green.svg)](#requirements)
[![SIP: TLS + SRTP + noRegister](https://img.shields.io/badge/SIP-TLS%20%2B%20SRTP%20%2B%20noRegister-informational.svg)](docs/OPENSIM_ARCHITECTURE.md)

**OpenSIM Gateway** is an open-source, rootless Android cellular-to-SIP bridge that connects a physical SIM card to any standards-compliant SIP infrastructure â€” including self-hosted SIP servers, PBXs, WebRTC gateways, and conversational AI voice agents.

> **Upstream Attribution:** OpenSIM Gateway is a fork of [sparkcyf/android-voice-sip-agent](https://github.com/sparkcyf/android-voice-sip-agent) (`v0.4.4`, Copyright Â© 2026 sparkcyf), preserving its full Git history, authorship, and **GNU GPL v2.0 or later (with Apache-2.0 linking exception)** license. See [Upstream README](docs/UPSTREAM_README.md) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## Core Principles

- **Provider-agnostic:** Bring your own carrier SIM and your own SIP server. No mandatory reliance on Twilio, LiveKit Cloud, or any commercial telephony SaaS.
- **AI-agnostic:** Standard SIP/RTP (TLS + SRTP + Digest Auth) lets you connect any voice AI stack, STT/LLM/TTS pipeline, or human PBX extension.
- **SIP-first:** Uses standard SIP signaling (`INVITE`, `BYE`, `P-Asserted-Identity`, RFC 4733 DTMF) and encrypted media (SDES-SRTP) via PJSIP (`pjsua2`).
- **Rootless Android:** Operates on stock, locked-bootloader Android devices (Android 11â€“16) via [Shizuku](https://shizuku.rikka.app/) (`UID 2000 / shell`) without rooting or custom ROMs.
- **Self-hosting friendly:** Works directly over Wi-Fi behind consumer NAT without requiring Asterisk, Kamailio, or a VPN for inbound cellular calls to INVITE-only SIP servers.
- **Open source:** Licensed under GPL-2.0-or-later with Apache-2.0 linking exception. No proprietary blobs, telemetry, or cloud lock-in.

---

## What This Fork Adds (`v0.1.0-alpha`)

Building directly on top of `sparkcyf/android-voice-sip-agent` `v0.4.4`, our initial contributions are:

1. **SIP `noRegister` Mode (`register=false`):** Enables direct SIP `INVITE` calls over TLS + SRTP with Digest Authentication to INVITE-only SIP servers (such as self-hosted LiveKit SIP) without sending `SIP REGISTER` (which INVITE-only trunks reject with `405 Method Not Allowed`).
2. **Unisoc Hardware Mic Mute Fix (`mic_mute=hardware`):** Adds configurable `MicMuteMode` (`telecom | hardware | off`) to work around a Unisoc Audio HAL issue (empirically verified on **OUKITEL C17, Android 16 Go, Unisoc UMS312 / `audio.primary.ums312.so`**) where Android's global `setMicrophoneMute(true)` causes `in_read_pcm_data()` to zero out `AUDIO_SOURCE_VOICE_DOWNLINK`. Mode `hardware` latches hardware uplink mute (`VBC_UL_MUTE`) in `MODE_IN_CALL`, clears the HAL `mic_mute` flag during a brief `MODE_CALL_REDIRECT` hold, and restores `MODE_IN_CALL` so digital downlink audio remains active while the physical handset microphone stays muted.
3. **Reproducible Self-Hosted Integration Docs & Examples:** End-to-end architecture diagrams, sanitized configuration templates, and step-by-step guides for connecting a physical SIM directly to self-hosted LiveKit SIP and any conversational AI framework.

---

## Architecture Overview

```mermaid
flowchart LR
    CALLER["PSTN / Mobile Caller"] <-->|"Cellular Voice<br/>(Physical SIM)"| PHONE["Android Handset (Rootless)<br/>OpenSIM Gateway + Shizuku<br/>(Direct Telephony Audio + pjsua2)"]
    PHONE <-->|"SIP over TLS (:5061)<br/>Digest Auth + Mandatory SRTP<br/>(REGISTER or noRegister INVITE)"| SIP["Any SIP Infrastructure<br/>(LiveKit SIP / Asterisk /<br/>FreeSWITCH / Kamailio / PBX)"]
    SIP <-->|"WebRTC / RTP / SIP"| AI["Any Voice Endpoint<br/>(Conversational AI Agent,<br/>STT/LLM/TTS Pipeline, or PBX)"]
```

For the full audio-routing pipeline, Unisoc HAL findings, and SIP state flow, see [docs/OPENSIM_ARCHITECTURE.md](docs/OPENSIM_ARCHITECTURE.md).

---

## Feature Verification Status

We explicitly distinguish **empirically verified** behavior (and the exact hardware/OS scope tested) from **experimental or planned** capabilities:

| Capability | Status | Verified Scope & Details |
|---|---|---|
| Inbound cellular auto-answer & SIP `noRegister` over TLS `:5061` + Digest Auth + Mandatory SRTP | **Verified (single device)** | Verified end-to-end on **OUKITEL C17 (Android 16 Go, Unisoc UMS312, Shizuku 13.6)** â†’ self-hosted LiveKit SIP `v1.29.0` (`753 ms` INVITE-to-Accept, `0` lost RTP packets, `0` `REGISTER` attempts). |
| Bidirectional digital cellular audio (`audio_method=2:direct`, 16 kHz PCM16, `earpiece_mute=on`) | **Verified (single device)** | Verified two-way cellular voice calls (`VOICE_DOWNLINK` capture + `AUDIO_DEVICE_OUT_TELEPHONY_TX` injection) with local handset speaker muted on **OUKITEL C17 (Android 16 Go, Unisoc UMS312)**. |
| Unisoc Hardware Mic Mute (`mic_mute=hardware`) | **Verified (OUKITEL C17 / Android 16 / Unisoc UMS312 only)** | Live inbound cellular call verified with automatic answer, immediate bidirectional digital audio without manual unmute (`hardware mic mute: unlatched global mic_mute in mode=5; restored mode=2`, `downPeak=1453`, `upPeak=25980`, `earpiece_mute=on`). Behavior on other Unisoc SoCs or other OEMs has **not** been tested yet. |
| 3G-locked cellular reception on carriers without VoLTE/IMS | **Verified (single carrier/device)** | Locking the SIM to 3G WCDMA/UMTS eliminated CSFB paging timeouts on weak LTE bands without VoLTE on the test device. Requires carrier 3G availability. |
| Traditional PBX `REGISTER` mode (`register=true`, Asterisk / FreeSWITCH) | **Inherited from Upstream** | Supported by upstream `android-voice-sip-agent` `v0.4.4`; preserved as default (`register=true`, `mic_mute=telecom`). |
| Outbound cellular calls from INVITE-only SIP servers behind NAT | **Planned / Roadmap** | Requires a reverse-outbound signaling channel (e.g., authenticated WebSocket) when the handset is behind NAT/CGNAT without a SIP registrar. |
| Multi-vendor Android SoC matrix (Qualcomm, MediaTek, Exynos, Tensor) | **Experimental / Untested in Fork** | Audio HAL behavior (`VOICE_DOWNLINK`, `TYPE_TELEPHONY`, `setMicrophoneMute`) varies significantly across vendors and OS releases. See [CONTRIBUTING.md](CONTRIBUTING.md) to submit device reports. |
| 24/7 unattended operation & automatic Shizuku/modem recovery | **Experimental / Roadmap** | Requires stable power, Doze allowlisting, and restarting Shizuku after device reboots (ADB or wireless debugging). |

---

## Quickstart

### Requirements

- An Android 11â€“16 device (`arm64-v8a`) with an active physical SIM and Wi-Fi connectivity
- [Shizuku](https://shizuku.rikka.app/) installed and running (via ADB or Wireless Debugging)
- Any SIP server supporting TLS + SRTP + Digest Auth (e.g., self-hosted [LiveKit SIP](docs/LIVEKIT_SELF_HOSTED_GUIDE.md), Asterisk, FreeSWITCH, or Kamailio)
- ADB (`platform-tools`) on your workstation for initial setup and provisioning

### 1. Build from Source

The native `libpjsua2.so` bindings are built deterministically from SHA-256-pinned upstream tarballs (`pjproject 2.17`, `OpenSSL 3.5.9`, `libopus 1.6.1`) via `sip-pjsua2/native/build-pjsua2.sh`, then assembled with Gradle:

```bash
# 1. Build native pjsua2 JNI libraries (see TECHNICAL.md for NDK/SWIG prerequisites)
./sip-pjsua2/native/build-pjsua2.sh

# 2. Run all JVM & Android unit tests (all 7 modules)
./gradlew :voice-api:test :gateway:test :sip:test \
  :telephony:testDebugUnitTest :privileged:testDebugUnitTest \
  :sip-pjsua2:testDebugUnitTest :app:testDebugUnitTest

# 3. Assemble an unsigned release APK (or supply your own signing keystore via Gradle properties)
./gradlew :app:assembleRelease
```

To sign a release APK with your own keystore (keep keystores outside the repository):

```bash
./gradlew :app:assembleRelease \
  -Pvsa.signing.storeFile=/path/to/your-release.jks \
  -Pvsa.signing.storePassword=CHANGE_ME \
  -Pvsa.signing.keyAlias=opensim \
  -Pvsa.signing.keyPassword=CHANGE_ME
```

### 2. Grant Permissions & Provision via ADB

See [examples/adb/provision-direct-sip.example.sh](examples/adb/provision-direct-sip.example.sh) (Linux/macOS) or [examples/adb/provision-direct-sip.example.ps1](examples/adb/provision-direct-sip.example.ps1) (Windows PowerShell) for a complete, sanitized provisioning script.

Example direct `noRegister` provisioning command:

```bash
R="io.github.sparkcyf.voicesipagent/io.github.sparkcyf.voicesipagent.app.AdbControlReceiver"

adb shell am broadcast -n "$R" \
  --es op provision \
  --es server sip.example.com \
  --ei port 5061 \
  --es transport tls \
  --es srtp mandatory \
  --ez tls_verify true \
  --es tls_ca system \
  --es domain sip.example.com \
  --es user CHANGE_ME_SIP_USER \
  --es password CHANGE_ME_SIP_PASSWORD \
  --es target sim-inbound-target \
  --es prefixes "+1" \
  --ei audio_method 2 \
  --ez register false \
  --ez hold_sip false \
  --es mic_mute hardware

adb shell am broadcast -n "$R" --es op earpiece-mute --ez on true
adb shell am broadcast -n "$R" --es op status
```

Expected healthy status output:

```text
ok: ready=true (Gateway ready) takeover=on sip=ready (direct (pjsua2, noRegister)) stack=pjsua2 shizuku=CONNECTED audio_method=2:direct audioReady=true tap=idle earpiece_mute=on mic_mute=hardware loopback=off ...
```

### 3. Self-Hosted LiveKit SIP Integration

Follow [docs/LIVEKIT_SELF_HOSTED_GUIDE.md](docs/LIVEKIT_SELF_HOSTED_GUIDE.md) and the sanitized templates in [examples/livekit-sip/](examples/livekit-sip/) to connect OpenSIM Gateway to a self-hosted LiveKit Server + LiveKit SIP + any AI agent.

---

## Reference Implementations

OpenSIM Gateway does not depend on any specific AI agent or commercial platform.

- **Matilda Voice** (external reference implementation): Demonstrated end-to-end cellular voice conversations using OpenSIM Gateway (`noRegister` + TLS + SRTP + `mic_mute=hardware`) bridged into a self-hosted LiveKit SIP server and a conversational AI agent. Proprietary agent code, prompts, and infrastructure are kept strictly outside this repository.

---

## Roadmap

- [x] **Live verification of `mic_mute=hardware` on OUKITEL C17 (Android 16 Go, Unisoc UMS312)**
- [ ] **Outbound cellular calls** via NAT-friendly reverse-outbound signaling (authenticated WebSocket/control channel)
- [ ] **Universal call control API** (provider-agnostic REST/WebSocket control plane)
- [ ] **Event webhooks** (incoming call, answered, DTMF, hangup, audio health)
- [ ] **Automatic recovery** (cellular registration watchdog, Shizuku/tap self-healing)
- [ ] **24/7 unattended stability** (battery/thermal guidelines, memory watchdog hardening on Android Go)
- [ ] **Expanded Android hardware compatibility** (Qualcomm, MediaTek, Exynos, Tensor, and additional Unisoc SoCs)
- [ ] **Broader SIP server interoperability** (documented templates for Asterisk, FreeSWITCH, Kamailio, Drachtio, OpenSIPS)

---

## Documentation

- [docs/OPENSIM_ARCHITECTURE.md](docs/OPENSIM_ARCHITECTURE.md) â€” Universal architecture, `noRegister`, and Unisoc hardware mic mute analysis
- [docs/LIVEKIT_SELF_HOSTED_GUIDE.md](docs/LIVEKIT_SELF_HOSTED_GUIDE.md) â€” Reproducible self-hosted LiveKit SIP + AI agent integration guide
- [TECHNICAL.md](TECHNICAL.md) â€” Upstream Android audio tap, Shizuku privileged helper, and PJSIP internals
- [docs/UPSTREAM_README.md](docs/UPSTREAM_README.md) â€” Original `android-voice-sip-agent` `v0.4.4` README
- [SECURITY.md](SECURITY.md) â€” Security model, threat mitigations, and vulnerability disclosure
- [CONTRIBUTING.md](CONTRIBUTING.md) â€” How to contribute code, SIP templates, and device compatibility reports
- [CHANGELOG.md](CHANGELOG.md) â€” Release history

---

## License & Attribution

- Upstream original work: Copyright Â© 2026 **sparkcyf** ([sparkcyf/android-voice-sip-agent](https://github.com/sparkcyf/android-voice-sip-agent))
- Fork modifications & documentation: Copyright Â© 2026 **Ernesto Libby Lugo** and OpenSIM Gateway contributors

This program is free software; you can redistribute it and/or modify it under the terms of the **GNU General Public License** as published by the Free Software Foundation; either **version 2** of the License, or (at your option) any later version. See [LICENSE](LICENSE).

As a special exception (preserved from upstream), linking with any library licensed under the **Apache License, Version 2.0** is permitted, provided all other code complies with the GPL. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for all bundled third-party components and GPL Corresponding Source obligations if prebuilt APKs are distributed.

## Disclaimer

THIS SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND.

- **Not for emergency calls:** Emergency numbers are blocked by design. Do not rely on this gateway for emergency services.
- **Carrier billing:** Cellular calls are billed by your mobile operator. Always configure strict dial-out prefix allowlists and SIP authentication.
- **Alpha software:** Cellular audio interception relies on privileged Android/vendor HAL behavior that can change across devices and OS updates.
