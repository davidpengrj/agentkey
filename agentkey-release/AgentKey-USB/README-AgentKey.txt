AgentKey USB demo

Goal:
- Plug this USB into a new Mac or Linux computer.
- Run one setup command.
- Choose an API provider, enter an API key, and set a local vault password.
- Start a portable Codex agent from the USB.
- Optionally copy local Codex skills, memories, plugins, and MCP config into the USB.

First run on macOS:
  cd /Volumes/USB
  ./start

First run on Ubuntu:
  cd /media/$USER/USB
  ./start

Daily use after setup:
  agent --cd ~/Downloads

Zero-install daily use:
  cd /Volumes/USB
  ./agent --cd ~/Downloads

Update AgentKey:
  agent update

Update from a downloaded archive:
  ./agentkey-update --from ~/Downloads/agentkey-usb-demo-0.3.3-full.tar.gz

Diagnostics:
  agent status
  agent doctor
  agent doctor --provider
  agent test-provider

Portable profile:
  agent profile export
  agent profile import agentkey-profile-YYYYMMDD-HHMMSS.tar.gz

Refresh portable profile from this computer:
  agent sync
  agent sync --plugins

Manual setup commands:
  ./agentkey-setup
  ./install-agent-command
  ./sync-local-codex
  ./agentkey-status
  ./agentkey-doctor
  ./agentkey-profile
  ./agentkey-provider-test
  ./agentkey-update

What setup does:
- Checks this computer is a supported macOS/Linux platform.
- Checks Python is available for the local DeepSeek compatibility proxy.
- Creates an encrypted API vault when missing.
- Tests the selected provider with one small request before saving the vault.
- Optionally installs the one-word shell command: agent
- Bootstraps local Codex data from ~/.codex and ~/.agents only when no portable profile exists yet.
- On later computers, uses the USB profile directly and does not ask to merge that computer's local Codex data.

What sync does:
- Run agent sync when you want to intentionally refresh AgentKey from the current computer.
- Updates skills, memories, agents, MCP/plugin config, and profile metadata.
- Use agent sync --plugins to also copy large plugin caches, external skill repos, vendor imports, and bundled marketplace cache.
- Still skips auth.json, sessions, SQLite databases, logs, and OAuth tokens.

What profile export/import carries:
- encrypted API vault
- Codex config
- skills
- memories
- agents
- plugins cache
- external skill repos
- vendor imports
- MCP/plugin config sections inside config.toml

What update does:
- Downloads the latest GitHub release asset when agentkey/UPDATE_REPO is configured.
- Can also install from a local .tar.gz archive.
- Preserves encrypted API keys, Codex skills, memories, MCP config, plugins, and cache.
- Replaces runtime scripts, provider gateway code, and bundled binaries.

What status does:
- Shows version, platform, Codex runtime, vault presence, skills, memories, MCP count, profile state, and update repo.
- Does not unlock encrypted secrets unless you run: agent status --unlock

What local sync copies:
- skills
- memories
- agents
- plugins cache
- external skill repos
- vendor imports
- bundled marketplace cache
- AGENTS.md
- models_cache.json
- [features], [plugins.*], and [mcp_servers.*] config sections

What local sync intentionally skips:
- auth.json
- sessions and archived_sessions
- SQLite databases
- logs and temp files
- OAuth tokens

Included runtimes:
- Codex CLI 0.133.0
- macOS arm64, macOS x64
- Linux arm64, Linux x64
- Lite release packages omit runtimes and fetch the current platform on install.

Notes:
- AgentKey starts a local provider gateway on 127.0.0.1:18787. The gateway lets Codex talk Responses API locally, then translates to OpenAI-compatible chat completions upstream.
- Supported setup choices today: DeepSeek, OpenAI-compatible custom endpoint, OpenRouter, and OpenAI.
- Claude/Gemini can be added as separate non-OpenAI-compatible adapters later.
- Codex SQLite runtime state is stored on the host at ~/.agentkey/codex-sqlite by default to avoid database write failures on exFAT USB drives.
