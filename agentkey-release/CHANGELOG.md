# Changelog

## 0.3.3

- Removed Windows launchers and Windows runtime binaries from the release payload.
- Kept the product focused on macOS/Linux, which are the supported setup targets today.
- Reduced the full release package size by dropping unused Windows assets.

## 0.3.2

- Changed setup behavior to bootstrap local Codex data only when no portable AgentKey profile exists.
- Added `agent sync` as the explicit command to refresh skills, memories, MCP config, plugins, and profile from the current computer.
- Made `agent sync` default to a fast core sync; large plugin caches now require `agent sync --plugins`.
- Prevented new host onboarding from repeatedly asking to sync that host's local Codex data into an already configured AgentKey.
- Added sync status to `agent status`.

## 0.3.1

- Added `agent status` for a quick non-unlocking summary of runtime, vault, profile, skills, memories, MCP config, and update repo.
- Made provider testing stricter: HTTP 200 with an empty or unparsable model reply now fails instead of passing silently.
- Added `SHA256SUMS` generation for release archives.
- Added `scripts/test-release.sh` for local release validation.

## 0.3.0

- Added `agent doctor` for runtime, permission, vault, leak, and optional provider diagnostics.
- Added `agent test-provider` and first-run provider testing before saving a new encrypted vault.
- Added `agent profile show|refresh|export|import` for portable agent identity migration.
- Added full, macOS-only, Linux-only, and lite release package builds.
- Added `agentkey-runtime-fetch` so lite packages can download the current platform runtime.

## 0.2.0

- Added USB target auto-detection for macOS and Linux installers.
- Added install self-checks for shell syntax, executable bits, Codex runtime, and Python availability.
- Added `agent update` and `./agentkey-update` with local archive and GitHub latest-release support.
- Preserved encrypted API keys, skills, memories, MCP config, plugins, and cache during updates.
- Added GitHub Release helper scripts and release notes.

## 0.1.0

- First portable USB demo.
- Bundled Codex CLI 0.133.0 and age binaries for macOS/Linux.
- Added encrypted provider setup for DeepSeek, OpenAI, OpenRouter, and custom OpenAI-compatible endpoints.
- Added local Responses-to-chat-completions gateway.
- Added optional local Codex skills/MCP/memory sync.
