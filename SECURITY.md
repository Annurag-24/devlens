# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| 0.x     | Yes       |

## Reporting a Vulnerability

**Do not report security vulnerabilities through public GitHub issues.**

To report a vulnerability, please email the maintainers directly through the GitHub Security Advisory system: go to the repository's **Security** tab and select **Report a vulnerability**.

Include as much of the following information as possible:

- Type of issue (e.g., buffer overflow, injection, authentication bypass)
- Full paths of source files related to the issue
- Location of the affected source code (tag/branch/commit or direct URL)
- Step-by-step instructions to reproduce the issue
- Proof-of-concept or exploit code (if possible)
- Impact of the issue

## Response Timeline

- **Initial response**: Within 48 hours of receipt
- **Triage and severity assessment**: Within 5 business days
- **Fix or mitigation**: Dependent on severity — critical issues within 7 days, high within 30 days
- **Public disclosure**: Coordinated with the reporter after a fix is available

## Scope

The following are in scope:

- `apps/desktop` — Flutter desktop application
- `sdks/flutter`, `sdks/ios`, `sdks/android` — mobile SDKs
- `packages/devlens_protocol` — shared protocol package
- `core/security` — security infrastructure

The following are out of scope:

- Vulnerabilities in demo applications (`apps/demo_apps/`)
- Vulnerabilities in third-party dependencies (report these to the respective maintainers)
- Issues related to self-signed certificates used in development environments

## Security Considerations

DevLens is a local debugging tool and is designed to be used only on a developer's own machine and devices. By design:

- No data leaves the local network without explicit user action
- The WebSocket server binds only to localhost by default
- All pairing tokens are ephemeral and session-scoped
- Release-build safeguards prevent accidental SDK inclusion in production apps

Please refer to `docs/security/SECURITY_ARCHITECTURE.md` for a full threat model.
