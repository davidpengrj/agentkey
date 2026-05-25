# Roadmap

AgentKey is currently an alpha demo that proves the portable agent workflow on macOS and Linux. The roadmap is intentionally focused on features that make the product more useful, safer, and easier to try.

## Near Term

- Record and publish a short install-to-agent demo.
- Improve first-run setup copy and provider error messages.
- Add native provider adapters beyond OpenAI-compatible `/chat/completions`.
- Add more Linux distribution install notes.
- Add a faster update path for large personalized USB drives.
- Add optional unlock-session caching with a clear security tradeoff.

## Provider Support

- DeepSeek: supported through OpenAI-compatible chat completions.
- OpenRouter: supported through OpenAI-compatible chat completions.
- OpenAI: supported through chat completions and the local gateway.
- Custom OpenAI-compatible endpoints: supported.
- Anthropic Claude: planned native adapter.
- Google Gemini: planned native adapter.
- DashScope/Qwen: planned native adapter.

## Portability

- Keep the main runtime macOS/Linux-first.
- Keep release archives split into full, macOS, Linux, and lite variants.
- Preserve user secrets, skills, memories, MCP config, and profile data during updates.
- Keep release archives free of local sessions, SQLite state, OAuth tokens, and temp files.

## Product Direction

AgentKey should become a practical portable agent identity:

- one-time personal bootstrap
- encrypted provider vault
- explicit profile refresh
- offline-friendly skills and config
- predictable one-word terminal command
- simple diagnostics for non-expert users

## Open Questions

- How much plugin cache should be portable by default?
- Should AgentKey support a small local UI or hardware status screen?
- Which provider adapter should come first after OpenAI-compatible APIs?
- Should there be a hosted bootstrap helper, or should the project stay fully local?
