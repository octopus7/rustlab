# VFX Lab용 Codex 설정

[English](codex-setup.md) · **한국어** · [日本語](codex-setup.ja.md)

[재현 절차로 돌아가기](../README.ko.md#병렬-제작-재현하기)

## 하위 에이전트 동시 실행 상한을 16개로 설정하기

Codex를 실행하는 컴퓨터에서 `~/.codex/config.toml`을 연다. Windows 기본 경로는 `%USERPROFILE%\.codex\config.toml`이다. 이미 `[agents]` 구역이 있으면 그 안의 값을 수정하고, 없을 때만 구역을 추가한다.

```toml
[agents]
max_concurrent_threads_per_session = 16
```

세션 하나에서 동시에 열 수 있는 하위 에이전트 수의 상한이다. 주 에이전트는 별도다. 이전 키인 `max_threads`가 있으면 위 키로 교체한다. 새 세션에서 병렬 작업을 명시적으로 지시하고 실제 시작한 인원과 담당 작업을 보고하게 한다. 자리가 부족하면 남은 작업은 다음 묶음으로 돌린다.

[OpenAI 하위 에이전트 안내](https://learn.chatgpt.com/docs/agent-configuration/subagents) · [공식 설정 레퍼런스](https://learn.chatgpt.com/docs/config-file/config-reference)

## 퍼시스턴스 모드 켜기

ChatGPT 데스크톱 앱의 **Settings → General → Persistent mode**를 켠다. Codex 대화에서 GPT-6.3 Astra 등 지원 모델을 선택하고 추론 슬라이더 옆 **∞**를 눌러 **Persistent** 표시를 확인한다. 지원 모델에서는 `/persistent` 명령으로도 켤 수 있다.

이 모드에서는 단계마다 다시 지시하지 않아도 구현, 렌더링, 수정 작업을 이어갈 수 있다. 작업 시간과 종료 조건을 명시한다. 모드가 켜져 있는 동안 추론 강도는 고정된다. 여러 에이전트를 오래 실행하면 사용량 한도에 빨리 도달할 수 있으므로 처음에는 두 에이전트에게 한 종씩 맡겨 본다.

[OpenAI 장시간 작업 공식 안내](https://learn.chatgpt.com/docs/long-running-work)
