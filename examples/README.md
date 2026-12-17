# Configuration Examples

All files in this directory are **sanitized templates** using placeholder domains, credentials, and identifiers (`sip.example.com`, `CHANGE_ME_*`). Replace all placeholders before use and never commit populated files containing real credentials.

- [`livekit-sip/sip-config.example.yaml`](livekit-sip/sip-config.example.yaml) â€” Hardened self-hosted LiveKit SIP server configuration (TLS 1.2+, NAT-friendly RTP, jitter buffer, `max_active_calls: 1`).
- [`livekit-sip/inbound-trunk.example.json`](livekit-sip/inbound-trunk.example.json) â€” LiveKit SIP Inbound Trunk requiring Digest Auth and Mandatory SRTP (`SIP_MEDIA_ENCRYPT_REQUIRE`).
- [`livekit-sip/dispatch-rule.example.json`](livekit-sip/dispatch-rule.example.json) â€” LiveKit SIP Dispatch Rule routing inbound SIM calls to any conversational AI agent.
- [`adb/provision-direct-sip.example.sh`](adb/provision-direct-sip.example.sh) â€” Linux/macOS ADB script for provisioning OpenSIM Gateway in `noRegister` + TLS + SRTP mode.
- [`adb/provision-direct-sip.example.ps1`](adb/provision-direct-sip.example.ps1) â€” Windows PowerShell ADB provisioning script.
