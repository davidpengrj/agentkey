# AgentKey Launch Kit

This file collects copy and checklists for sharing AgentKey without rewriting the pitch every time.

## One-Liner

AgentKey is a USB-ready personal AI coding agent for Mac and Linux.

## Short Pitch

AgentKey lets you carry your AI coding agent between machines. Plug in a USB drive, run `agent`, and your encrypted provider setup, skills, memories, MCP config, and terminal workflow come with you.

## Long Pitch

Most coding agents are powerful but not portable. Every new machine means reinstalling a CLI, entering API keys, reconfiguring providers, rebuilding skills, and syncing memory. AgentKey packages a portable agent identity and runtime for macOS and Linux so a developer can bootstrap once and use the same agent profile on another machine.

## Demo Checklist

Record a 30-60 second terminal demo:

1. Download the latest release archive.
2. Install to a USB drive.
3. Move to a clean Mac or Linux machine.
4. Run `./start`.
5. Configure provider, model, API key, and vault password.
6. Run `agent --cd ~/Downloads`.
7. Show `agent status`.
8. Show `agent sync` as the explicit profile refresh path.

## Show HN Draft

Title:

```text
Show HN: AgentKey - a USB-ready personal AI coding agent for Mac and Linux
```

Body:

```text
I built AgentKey, an alpha demo for carrying a personal AI coding agent on a USB drive.

The goal is simple: plug the drive into a Mac or Linux machine, run `agent`, and use the same encrypted provider setup, skills, memories, MCP config, and terminal workflow without reinstalling the agent stack from scratch.

It supports DeepSeek, OpenRouter, OpenAI, and custom OpenAI-compatible endpoints through a local gateway. The USB profile stores API credentials in an encrypted age vault and keeps sessions, SQLite state, OAuth tokens, and temp files out of release packages.

Repo: https://github.com/davidpengrj/agentkey
Release: https://github.com/davidpengrj/agentkey/releases/tag/v0.3.3

It is early and terminal-first. I am especially looking for feedback on the portability model, provider adapters, and security assumptions.
```

## V2EX Draft

Title:

```text
我做了一个可以装进 U 盘的 AI coding agent，插到新电脑就能跑
```

Body:

```text
最近做了一个小项目 AgentKey：把个人 AI coding agent 的运行环境、provider 配置、skills、memory、MCP 配置和加密 API vault 放到 U 盘里。

目标是第一次在主力电脑上配置好，以后插到新的 Mac/Linux 电脑上，打开终端输入 `agent` 就能继续用，不用每台机器重新装和重新配。

目前是 alpha demo，支持 DeepSeek、OpenRouter、OpenAI 和 OpenAI-compatible endpoint。API key 用 age vault 加密；release 包会检查并排除 sessions、SQLite state、OAuth token 和临时文件。

GitHub: https://github.com/davidpengrj/agentkey
Release: https://github.com/davidpengrj/agentkey/releases/tag/v0.3.3

想听听大家对这个方向的意见：这是一个有价值的 portable agent 形态吗？安全模型还有哪些明显问题？
```

## Product Hunt Draft

Tagline:

```text
A USB-ready personal AI coding agent for Mac and Linux
```

Description:

```text
AgentKey packages a portable AI coding agent identity onto a USB drive. Carry your encrypted provider setup, skills, memories, MCP config, and terminal workflow across Mac and Linux machines without reinstalling and reconfiguring everything each time.
```

## Reddit Draft

```text
I built an alpha demo called AgentKey: a portable AI coding agent environment that runs from a USB drive on macOS and Linux.

It is aimed at developers who switch machines often. The USB carries an encrypted API vault, provider config, skills, memories, MCP config, and a portable Codex-style home. The host machine needs Python 3 and network access.

Repo: https://github.com/davidpengrj/agentkey

I am looking for technical feedback, especially around security assumptions, provider adapter design, and whether the one-time bootstrap / explicit sync model makes sense.
```

## Share Checklist

- Add a repository social preview image in GitHub Settings.
- Pin the repository on the GitHub profile.
- Post the demo GIF or video with the link.
- Reply to every serious comment during the first 24 hours.
- Ship one small fix after the first feedback wave.
- Watch GitHub Insights > Traffic for referrers and popular content.
