# Security Policy

AgentKey is designed to carry an encrypted personal agent profile across machines. Security reports are taken seriously because the project handles API credentials, local configuration, and portable agent memory.

## Supported Versions

Security fixes target the latest public release.

| Version | Supported |
| --- | --- |
| 0.3.x | Yes |
| older | No |

## Reporting A Vulnerability

Please do not open a public issue for sensitive security problems.

Report vulnerabilities by opening a private GitHub security advisory for this repository, or contact the maintainer through GitHub if advisory access is not available.

Useful report details:

- affected version
- operating system and architecture
- reproduction steps
- expected behavior
- actual behavior
- whether secrets, sessions, or local files can be exposed

## Security Model

AgentKey release payloads should not include user API keys, OAuth tokens, sessions, SQLite state databases, logs, or generated temporary files.

User API credentials are stored in:

```text
agentkey/secrets/secrets.env.age
```

That file is encrypted with an `age` passphrase chosen by the user. The passphrase is not stored in the repository or release payload.

## Known Boundaries

- Host machines are trusted while AgentKey is running on them.
- A compromised host can observe terminal input, process memory, or decrypted environment variables.
- Provider requests leave the local machine and are subject to the selected provider's terms and infrastructure.
- The project is alpha software and should be reviewed before use in high-security environments.
