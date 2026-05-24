# AgentKey USB Demo 0.3.3

This release packages a portable Codex-style agent that can be copied to a USB drive and run on macOS or Linux without installing Codex on the host.

## What's New

- Removed unused Windows wrappers and Windows runtime binaries. AgentKey is now packaged as a focused macOS/Linux release.
- First setup now bootstraps local Codex data only once, when AgentKey has no portable profile yet.
- After bootstrap, plugging into another computer uses the USB profile directly and does not automatically ask to merge that host's local Codex data.
- `agent sync` is the explicit opt-in path to refresh skills, memories, MCP config, and profile from the current computer.
- `agent sync --plugins` copies large plugin caches when you explicitly want a fuller offline USB.
- `agent status` gives a quick runtime/vault/profile/sync summary without unlocking secrets.
- Provider tests now fail if the model returns an empty or invalid reply.
- Release builds now generate `SHA256SUMS`.
- Maintainers can run `./scripts/test-release.sh` before publishing.
- `agent doctor` for install/runtime/permission/vault/security checks, plus `agent doctor --provider` for live provider testing.
- `agent test-provider` runs one tiny request through the local gateway and configured model.
- `agent profile export/import` packages encrypted vault, skills, memories, MCP/plugin config, agents, and plugin cache while skipping auth/session/sqlite state.
- Split release packages: full, macOS, Linux, and lite.
- Lite package can fetch the current platform runtime with `agentkey-runtime-fetch`.
- One-command USB installer with automatic mount detection.
- First-run setup for API provider, model, API key, encrypted local vault password, one-word `agent` command, and optional local Codex skills/MCP/memory sync.
- `agent update` for safe in-place updates while preserving user secrets, skills, memories, MCP config, plugins, and cache.
- GitHub Release publishing scripts for maintainers.

## Install

```sh
tar -xzf agentkey-usb-demo-0.3.3-full.tar.gz
cd agentkey-release
./install-to-usb.sh
```

Or pass a USB path explicitly:

```sh
./install-to-usb.sh /Volumes/USB
./install-to-usb.sh /media/$USER/USB
```

## First Run

```sh
cd /Volumes/USB
./start
```

## Diagnostics And Profile

```sh
agent doctor
agent status
agent sync
agent doctor --provider
agent profile export
agent profile import agentkey-profile-YYYYMMDD-HHMMSS.tar.gz
```

## Release Assets

- `agentkey-usb-demo-0.3.3-full.tar.gz`: macOS and Linux runtimes.
- `agentkey-usb-demo-0.3.3-macos.tar.gz`: macOS runtimes only.
- `agentkey-usb-demo-0.3.3-linux.tar.gz`: Linux runtimes only.
- `agentkey-usb-demo-0.3.3-lite.tar.gz`: downloads runtime during install.
- `SHA256SUMS`: checksums for all release archives.

## Requirements

- macOS arm64/x64 or Linux arm64/x64.
- Python 3 on the host machine.
- Network access to the selected API provider.
- A provider API key.

## Provider Support

DeepSeek, OpenAI, OpenRouter, and OpenAI-compatible `/chat/completions` endpoints are supported through the local AgentKey gateway. Native Claude/Gemini/DashScope adapters are not included yet.
