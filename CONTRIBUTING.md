# Contributing to OpenSIM Gateway

Thank you for your interest in **OpenSIM Gateway**! Contributions of code, SIP server templates, documentation, and Android device compatibility reports are warmly welcomed.

## License & Upstream Attribution

OpenSIM Gateway is a fork of [sparkcyf/android-voice-sip-agent](https://github.com/sparkcyf/android-voice-sip-agent) and is licensed under **GNU GPL v2.0 or later with the Apache-2.0 linking exception** (see [LICENSE](LICENSE)).

By submitting a pull request, you agree that your contributions are licensed under the same terms. Always preserve original copyright notices and clearly attribute upstream work.

## What We Especially Welcome

1. **Android Device / SoC Compatibility Reports:**
   Please include:
   - Manufacturer, model, SoC (Qualcomm, MediaTek, Unisoc, Exynos, Tensor)
   - Android version / API level and Shizuku version
   - Working `audio_method` (`0:auto`, `1:redirection`, `2:direct`)
   - Working `earpiece_mute` (`on` / `off`) and `mic_mute` (`telecom` / `hardware` / `off`)
   - Redacted `VsaTap` log snippets (`downPeak5s`, `upPeak5s`, `downGap5s`, `upWrite5s`) â€” **never include phone numbers, IP addresses, or credentials**
2. **SIP Server Interoperability Guides & Example Configs:**
   Sanitized, reproducible configs for Asterisk, FreeSWITCH, Kamailio, OpenSIPS, Drachtio, or LiveKit SIP.
3. **Bug Fixes & Roadmap Features:**
   Outbound call signaling (NAT-friendly), call control API, webhooks, watchdog/recovery improvements, and unit tests.

## Development Workflow

1. Fork the repository and create a feature branch from `main`.
2. Keep changes focused, minimal, and provider-agnostic (no hard-coded vendor URLs, proprietary SDKs, or personal configuration).
3. Add or update unit tests for any behavioral changes.
4. Run unit tests before opening a pull request:
   ```bash
   ./gradlew :voice-api:test :gateway:test :sip:test \
     :telephony:testDebugUnitTest :privileged:testDebugUnitTest \
     :sip-pjsua2:testDebugUnitTest :app:testDebugUnitTest
   ```
5. Verify your diff contains **no secrets, private domains/IPs, phone numbers, keystores, or compiled binaries** (`.apk`, `.so`).

## Pull Request Checklist

- [ ] Code compiles and all unit tests pass
- [ ] Provider-agnostic and AI-agnostic (no mandatory commercial dependencies)
- [ ] Documentation / examples updated if behavior or ADB flags changed
- [ ] Zero secrets, personal data, or proprietary artifacts in diff or commit history
- [ ] Clear distinction between unit-tested changes and live-device-verified changes
