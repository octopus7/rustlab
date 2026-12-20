# Rust Lab

[English](README.md) · **한국어** · [日本語](README.ja.md)

Rust Lab은 Rust로 3D 이펙트와 애니메이션을 실험하는 저장소입니다.

## 스킬북

[심연의 구속 15단계 비교](skillbook/docs/abyssal-bind.ko.md)

## ClassicFX

[ClassicFX](classicfx/)는 텍스처를 입힌 리본 메시와 카메라를 향하는 파티클을 조합합니다. [Starwell 예제](classicfx/effects/starwell/)는 6초마다 반복됩니다. `effect.toml`을 수정하거나 `atlas.png`를 교체한 다음 뷰어를 다시 실행하면 변화를 확인할 수 있습니다.

```sh
cargo run --release --manifest-path classicfx/Cargo.toml
cargo run --release --manifest-path classicfx/Cargo.toml -- starwell --capture classicfx/captures --times 0,1.5,3
```

드래그로 카메라를 회전하고 휠로 확대하거나 축소합니다. **C**로 시점을 초기화하고 **Space**로 재생과 일시 정지를 전환합니다. **R**로 처음부터 다시 보거나 시간 막대를 드래그해 원하는 프레임을 확인할 수 있습니다.

## SFX Lab

[SFX Lab](sfxlab/README.ko.md)은 여러 작업을 동시에 검증할 수 있도록 실시간 쇼케이스와 오프라인 GPU 렌더러를 함께 제공합니다.

![5×4 촬영 모드 첫 페이지에 표시된 개발자 추천 이펙트 20종](sfxlab/docs/images/showcase.webp)

### 퍼시스턴스 모드로 작업한 한 시간

에이전트 16명이 한 시간 동안 병렬로 작업해 SFX Lab에 **이펙트 713종**을 추가했습니다. 판타지 RPG 이펙트 709종과 기존 불꽃의 변형 4종입니다. 처음 만든 불꽃 4종까지 합쳐 **총 717종**입니다. 이 기간에 에이전트 한 명은 나무 인형 두 개의 8초 결투 애니메이션인 [Spellstage](spellstage/)를 전담했습니다.

[병렬 제작 재현 방법](sfxlab/README.ko.md#병렬-제작-재현하기) · [Codex 설정](sfxlab/docs/codex-setup.ko.md)

### 병렬 작업의 병목을 줄인 방법

이펙트를 수정할 때마다 결과를 확인하는 과정이 병목이었습니다. 오프라인 렌더러를 사용하면 각 에이전트가 별도 폴더에서 작업하고, 공용 창이나 재빌드를 기다리지 않고 자신이 수정한 ID만 렌더링할 수 있습니다. 여러 시점과 카메라 각도를 한 번에 검사하고 실행마다 다른 폴더에 결과를 저장합니다.

같은 이미지 16장을 로컬에서 뽑았을 때 **네 번 나눠 실행하면 2.53초**, **한 번에 처리하면 0.58초**가 걸렸습니다. PNG 16장은 바이트 단위로 일치했습니다.

### 쇼케이스 열기

```sh
cargo run --release --manifest-path sfxlab/Cargo.toml -- --film
```

**S**로 개발자 추천과 전체 목록을 전환합니다. **← / →**로 페이지를 넘기고 **Esc**로 종료합니다.

[SFX Lab 사용법과 오프라인 작업 흐름](sfxlab/README.ko.md) · [이펙트 소스](sfxlab/effects/) · [Spellstage](spellstage/)
