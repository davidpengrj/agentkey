# Contributing To AgentKey

AgentKey is an early portable AI agent runtime for macOS and Linux. Contributions that improve reliability, provider support, installation, docs, and security are welcome.

## Good First Contributions

- Improve install docs for a specific Linux distribution.
- Add a provider adapter for a popular OpenAI-compatible API.
- Improve `agent doctor` checks and error messages.
- Add release validation for a new class of accidental local-state leaks.
- Write a small demo or troubleshooting guide.

## Development Workflow

1. Fork the repository.
2. Create a focused branch.
3. Make the smallest change that solves the issue.
4. Run the release validation:

   ```sh
   sh agentkey-release/scripts/test-release.sh
   ```

5. Open a pull request with:
   - what changed
   - why it changed
   - how you tested it
   - any known limitations

## Scope

Keep changes portable and terminal-first. AgentKey should continue to work from a USB drive on a clean macOS or Linux machine with Python 3 and network access.

Avoid committing:

- API keys
- local vaults
- Codex sessions
- SQLite state databases
- generated runtime caches
- platform binaries outside release assets

## Provider Adapters

The current gateway targets OpenAI-compatible `/chat/completions` APIs. Native Claude, Gemini, DashScope, and similar APIs need dedicated adapters that translate Codex-style requests into provider-specific request and response shapes.

When adding provider support, include:

- setup prompt changes
- gateway mapping
- provider test coverage
- documentation
- failure messages for common auth/network/model errors
