# Changelog

All notable changes to **OpenSIM Gateway** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.1.0-alpha] - 2026-12-17

Initial public open-source alpha release of **OpenSIM Gateway** (`versionCode 11`, `versionName 0.1.0-alpha`), forked from [`sparkcyf/android-voice-sip-agent` `v0.4.4`](https://github.com/sparkcyf/android-voice-sip-agent/releases/tag/v0.4.4) (commit `eb9850c`) with full upstream Git history, authorship, and GPL-2.0-or-later (+ Apache-2.0 linking exception) licensing preserved.

### Added
- **SIP `noRegister` mode (`register=false`):**
  - Allows direct SIP `INVITE` calls over TLS + Digest Auth + Mandatory SRTP to INVITE-only SIP servers (such as self-hosted LiveKit SIP) without sending `SIP REGISTER`.
  - Exposed via `AdbControlReceiver` (`--ez register false`), persisted in `SettingsStore` and `ConfigFile`.
  - **Verification:** End-to-end verified on **OUKITEL C17 (Android 16 Go, Unisoc UMS312)** against self-hosted LiveKit SIP `v1.29.0` (`753 ms` INVITE-to-Accept, `0` `REGISTER` attempts, `0` lost RTP packets).
- **Unisoc Hardware Mic Mute mode (`MicMuteMode`: `telecom | hardware | off`):**
  - Works around Unisoc Audio HAL (`audio.primary.ums312.so`) behavior where `in_read_pcm_data()` zeroes `AUDIO_SOURCE_VOICE_DOWNLINK` whenever global `mic_mute == 1`.
  - Mode `hardware` latches hardware uplink mute (`VBC_UL_MUTE`) via Telecom in `MODE_IN_CALL`, clears HAL `mic_mute` during a brief `MODE_CALL_REDIRECT` hold (restored in `finally`), and opens `CallAudioTap` in `MODE_IN_CALL` with `earpiece_mute=on`.
  - Exposed via `AdbControlReceiver` (`--es op mic-mute --es mode telecom|hardware|off` and `--es mic_mute` in `provision`), persisted in `SettingsStore` and `ConfigFile`.
  - **Verification:** Unit-tested across all 7 modules and **validated in live inbound cellular calls on OUKITEL C17 (Android 16 Go, Unisoc UMS312)** with automatic answer, immediate bidirectional digital audio without manual unmute (`hardware mic mute: unlatched global mic_mute in mode=5; restored mode=2`, `earpiece_mute=on`, `0` lost RTP packets). Behavior on other devices/SoCs remains untested.
- **Provider-agnostic documentation, governance, CI, and sanitized examples:**
  - `README.md`, `docs/OPENSIM_ARCHITECTURE.md`, `docs/LIVEKIT_SELF_HOSTED_GUIDE.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `.github/workflows/ci.yml`, and `examples/` (`livekit-sip/` and `adb/`).

### Preserved from Upstream (`android-voice-sip-agent` `v0.4.4`)
- Rootless Android 11â€“16 cellular audio bridging via Shizuku (`UID 2000`), Direct Telephony (`VOICE_DOWNLINK` + `TYPE_TELEPHONY`) and Call Redirection API backends.
- PJSIP 2.17 (`pjsua2`) with TLS 1.2+, SDES-SRTP, Opus 16 kHz / G.711 PCMU/PCMA, RFC 4733 DTMF, Dual-SIM slot metadata (`X-VSA-SIMSLOT`), and `P-Asserted-Identity`.
- Default settings (`register=true`, `mic_mute=telecom`) remain 100% backward-compatible with upstream PBXs.
