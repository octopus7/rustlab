# Codex setup for SFX Lab

**English** · [한국어](codex-setup.ko.md) · [日本語](codex-setup.ja.md)

[Back to the reproduction guide](../README.md#reproduce-the-parallel-workflow)

## Allow up to 16 subagents

Open `~/.codex/config.toml` on the machine running Codex. On Windows the default path is `%USERPROFILE%\.codex\config.toml`. Edit the existing `[agents]` section or add it once.

```toml
[agents]
max_concurrent_threads_per_session = 16
```

This setting caps concurrent subagents per session. The primary agent is separate. Replace the old `max_threads` key if present. Start a fresh session and explicitly request parallel workers. Ask the coordinator to report how many started and their assignments. If fewer are available, run the remaining assignments in waves.

[OpenAI subagent guide](https://learn.chatgpt.com/docs/agent-configuration/subagents) · [Configuration reference](https://learn.chatgpt.com/docs/config-file/config-reference)

## Enable Persistent mode

In the ChatGPT desktop app, enable **Settings → General → Persistent mode**. In a Codex chat, select a supported model such as GPT-6.3 Astra, click **∞** beside the reasoning slider and check that the picker says **Persistent**. On supported models, `/persistent` also enables this mode.

Codex can keep working through implementation, rendering and revision without another prompt at each stage. Specify a time budget and a stopping condition. Reasoning effort is fixed while this mode is active. Long runs with many workers can consume usage limits quickly. Start with two workers and one effect each.

[OpenAI guide to long-running work](https://learn.chatgpt.com/docs/long-running-work)
