# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in **OpenSIM Gateway**, please report it responsibly **without** opening a public GitHub issue:

- Use **GitHub Security Advisories** on `qubesight-ai/opensim-gateway` (private vulnerability reporting).
- Include reproduction steps, affected component/version, Android version/SoC if relevant, and potential impact.
- We will acknowledge receipt promptly and coordinate a fix before public disclosure.

For vulnerabilities strictly inside upstream `android-voice-sip-agent`, we will also coordinate upstream disclosure with `sparkcyf/android-voice-sip-agent`.

---

## Security Architecture & Threat Model

A cellular-to-SIP gateway bridges the public telephone network (PSTN) with IP networks and therefore carries **real financial (toll-fraud) and privacy risks** if misconfigured.

### Built-In Protections
- **Encrypted Signaling & Media:** Supports SIP over **TLS 1.2+** with Android system CA (or pinned custom PEM CA) verification (`tls_verify=true`), **Digest Authentication**, and **Mandatory SDES-SRTP** (`srtp=mandatory`).
- **No Unauthenticated Local IPC:** `PrivilegedService` enforces `Binder.getCallingUid() == appUid`; `AdbControlReceiver` is protected by Android's `DUMP` permission (`shell` only).
- **Credential Protection:** SIP passwords are encrypted at rest with an Android Keystore AES-GCM key; `allowBackup=false`; phone numbers are redacted in logs; call audio is kept strictly in memory and never written to disk.
- **Emergency Call Refusal:** Emergency numbers are blocked by design.
- **Dial-Out Prefix Allowlist:** Outbound dialing can be restricted to explicit country/number prefixes (`allowedPrefixes`).

### Operator Hardening Checklist (Required for Any Deployment)
1. **Never expose unencrypted SIP (`5060/udp` or `5060/tcp`) to the public Internet.** Use TLS on `5061/tcp` with `tls_verify=true` and `srtp=mandatory`.
2. **Use strong, unique Digest Auth credentials** (at least 128 bits of entropy) on your SIP trunk.
3. **Limit concurrency** (`max_active_calls: 1` on single-SIM trunks) and **do not create outbound SIP trunks** unless explicitly needed and guarded by strict prefix allowlists on both the handset and the SIP server.
4. **Never commit secrets, `.env` files, keystores (`.jks`), certificates/keys, or device backups** to version control.
5. **Keep the gateway handset dedicated** to gateway operation, updated with security patches, and on a trusted Wi-Fi network.
