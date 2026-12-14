# SFX Lab 用の Codex 設定

[English](codex-setup.md) · [한국어](codex-setup.ko.md) · **日本語**

[再現手順に戻る](../README.ja.md#並行制作を再現する)

## サブエージェントの同時実行上限を 16 に設定する

Codex を実行するマシンで `~/.codex/config.toml` を開きます。Windows の既定の場所は `%USERPROFILE%\.codex\config.toml` です。`[agents]` セクションがあればその中を編集し、なければ追加します。

```toml
[agents]
max_concurrent_threads_per_session = 16
```

この値は 1 セッションで同時に開けるサブエージェント数の上限です。メインエージェントは別枠です。旧キーの `max_threads` があれば置き換えます。新しいセッションで並行作業を明示的に依頼し、実際に起動した数と担当を報告してもらいます。空きが少なければ残りは次の組で処理します。

[OpenAI のサブエージェントガイド](https://learn.chatgpt.com/docs/agent-configuration/subagents) · [公式設定リファレンス](https://learn.chatgpt.com/docs/config-file/config-reference)

## Persistent モードを有効にする

ChatGPT デスクトップアプリで **Settings → General → Persistent mode** をオンにします。Codex のチャットで GPT-6.3 Astra などの対応モデルを選び、推論スライダー横の **∞** を押して **Persistent** と表示されることを確認します。対応モデルでは `/persistent` でも有効にできます。

実装、描画、修正の各段階で改めて指示を送らずに作業を続けられます。時間の上限と終了条件を指定してください。このモードでは推論の強度が固定されます。多数のエージェントで長時間作業すると利用上限に早く達する場合があるため、まずは 2 つのエージェントに 1 種類ずつ依頼するのがおすすめです。

[OpenAI の長時間タスクガイド](https://learn.chatgpt.com/docs/long-running-work)
