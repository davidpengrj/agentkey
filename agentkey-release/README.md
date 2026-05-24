# AgentKey USB Demo

AgentKey is a portable Codex-style agent demo that runs from a USB drive.

It includes:

- Codex CLI binaries for macOS and Linux.
- A first-run setup flow.
- Encrypted API key vault setup.
- A local provider gateway for OpenAI-compatible `/chat/completions` APIs.
- Optional sync from local `~/.codex` and `~/.agents` skills/MCP/memory.
- A safe update command that preserves user secrets and portable memory.
- `agent doctor`, provider testing, and portable profile export/import.

## Install To USB

Format or mount a USB drive, then run:

```sh
./install-to-usb.sh
```

The installer auto-detects common macOS/Linux USB mount points and runs a smoke test after copying.

You can also pass the mount path explicitly:

```sh
./install-to-usb.sh /Volumes/USB
```

On Ubuntu, the mount path is often:

```sh
./install-to-usb.sh /media/$USER/USB
```

## First Run

On the target computer:

```sh
cd /Volumes/USB
./start
```

Ubuntu:

```sh
cd /media/$USER/USB
./start
```

The setup asks for:

- Provider: DeepSeek, OpenAI-compatible custom endpoint, OpenRouter, or OpenAI.
- API base URL when needed.
- Model name.
- API key.
- Local vault password.
- Whether to install the `agent` shell command.
- Whether to sync local Codex skills/MCP/memory into the USB.

After setup:

```sh
agent --cd ~/Downloads
```

Update AgentKey later:

```sh
agent update
```

Or update from a downloaded archive:

```sh
./agentkey-update --from ~/Downloads/agentkey-usb-demo-0.3.3-full.tar.gz
```

Diagnostics:

```sh
agent status
agent doctor
agent doctor --provider
agent test-provider
```

Refresh the portable agent from the current computer:

```sh
agent sync
agent sync --plugins
```

Portable profile:

```sh
agent profile export
agent profile import agentkey-profile-20260525-120000.tar.gz
```

## Requirements

- macOS arm64/x64 or Linux arm64/x64.
- Python 3 on the host computer.
- Network access to the selected provider.
- A provider API key.

## Security

The release payload does not include user API keys, sessions, OAuth tokens, or SQLite state.

The setup stores API credentials in:

```text
agentkey/secrets/secrets.env.age
```

That vault is encrypted with an `age` passphrase chosen by the user.

## Provider Support

Current gateway support is for OpenAI-compatible `/chat/completions` APIs:

- DeepSeek
- OpenRouter
- OpenAI-compatible custom endpoints
- OpenAI Chat Completions

Native Anthropic Claude, Gemini, DashScope, and other non-compatible APIs need separate adapters.

## GitHub Release

The release asset should be named:

```text
agentkey-usb-demo-0.3.3-full.tar.gz
agentkey-usb-demo-0.3.3-macos.tar.gz
agentkey-usb-demo-0.3.3-linux.tar.gz
agentkey-usb-demo-0.3.3-lite.tar.gz
SHA256SUMS
```

Package choices:

- `full`: all bundled macOS/Linux runtimes.
- `macos`: macOS arm64/x64 runtimes.
- `linux`: Linux arm64/x64 runtimes.
- `lite`: no bundled runtime; downloads the current platform runtime on install.

Publish it with:

```sh
./scripts/publish-github-release.sh owner/repo
```

If the GitHub repository is not `davidpengrj/agentkey`, update `AgentKey-USB/agentkey/UPDATE_REPO` before publishing.
