# VFX Lab

[English](README.md) · **한국어** · [日本語](README.ja.md)

[Rust Lab](../README.ko.md) / **이펙트 717종** · **개발자 추천 138종** · Rust, wgpu, WGSL

[General VFX](general/README.ko.md)에서 비행·기상·폭발·지형 효과 20종과 스킬북 목각인형의 상태 변화 16종을 확인할 수 있다. `cargo run --release --bin generalvfx`로 실행한다. Space로 멈춘 뒤 O를 누르면 3D 장면을 돌려 볼 수 있다. 같은 목록의 두 번째 항목을 우클릭하면 두 효과가 겹쳐진다. E로 원본을 내보내고 [UE 5.8 변환 도구](general/tools/ue58/README.ko.md)로 나이아가라와 카메라 시퀀스를 생성할 수 있다.

![5×4 촬영 모드 첫 페이지에 표시된 개발자 추천 이펙트 20종](docs/images/showcase.webp)

## 오프라인 렌더러로 병렬 작업하기

퍼시스턴스 모드에서 한 시간 동안 기존 불꽃 4종에 **이펙트 713종**을 추가했다. 여러 작업자가 공용 쇼케이스 창을 차례로 쓰느라 기다리지 않도록 각자 셰이더를 고치고 여러 구도를 바로 검증할 수 있게 했다.

실행 파일을 한 번 빌드한 뒤 직접 실행하면 Cargo의 빌드 잠금을 기다릴 필요가 없다. 이펙트마다 폴더를 따로 쓰고, 렌더러는 실행할 때마다 수정한 파일을 읽어 새 폴더에 결과를 저장한다.

### 16장 일괄 렌더링 체험

```powershell
cd vfxlab
cargo build --release --locked
$lab = '.\target\release\vfxlab.exe'
& $lab --capture captures --times '1,2' --yaws '0,90' --jobs 4 --save-source candle torch campfire inferno
```

이펙트 4종에 시점 2개와 각도 2개를 조합하면 PNG 16장이 나온다. 로컬에서 비교했을 때 네 번 나눠 실행하면 2.53초, 한 번에 처리하면 0.58초가 걸렸다. PNG는 바이트 단위로 일치했다.

[불꽃 4종 비교](docs/results.md) · [작업 기록](docs/work-log.md)

## 병렬 제작 재현하기

[하위 에이전트 수 설정과 퍼시스턴스 모드 켜기](docs/codex-setup.ko.md)를 먼저 확인한다. 실제 작업에서는 하위 에이전트 16개 중 15개가 이펙트를, 1개가 Spellstage를 담당했다. 한 시간에 713종을 추가한 것은 이 작업의 실적이다. GPU 성능, 난이도, 사용량 여유에 따라 결과가 달라진다.

### 두 종으로 먼저 시험하기

위 예제처럼 한 번만 빌드한다. 기존 목록을 건드리지 않도록 `vfxlab`에서 `captures/` 아래의 새 폴더를 사용한다. 아래는 주 에이전트에 전달할 지시문 예시다.

> 하위 에이전트 2개를 병렬로 실행해. 한 명은 푸른 불티가 나선으로 도는 `blue-spiral`, 다른 한 명은 서리 고리가 솟아오르는 `frost-ring`을 맡아. 수정 전에 실제 배정 결과를 알려줘.
>
> 작업 위치는 `vfxlab`이야. 아래 명령에서 각자 맡은 ID로 바꿔 이미 빌드한 실행 파일을 사용해. 각자 `captures/trial/effects/` 아래 자기 폴더의 TOML과 WGSL만 수정하고 공용 파일은 유지해. ID가 이미 있으면 그 작업을 멈추고 알려줘.
>
> 시점 2개와 각도 2개를 조합해 각 이펙트를 오프라인으로 렌더링해. PNG 4장을 직접 비교해서 화면 잘림, 시간에 따른 움직임, 각도에 따른 입체감을 확인해. 문제가 있으면 고쳐서 다시 렌더링해. 두 종 모두 통과하거나 10분이 지나면 종료하고 ID, 보고서 경로, 남은 문제를 정리해. 커밋은 하지 마.

```powershell
$lab = '.\target\release\vfxlab.exe'
$id = 'blue-spiral'
& $lab --root captures/trial/effects --new $id
& $lab --root captures/trial/effects --capture captures/trial/renders --jobs 1 --times '1,2' --yaws '0,90' --save-source $id
```

각자 담당 ID로 예제를 한 번 실행한다. 초기 파일을 수정한 뒤에는 캡처 명령만 반복한다. 성공하면 실행별로 `captures/trial/renders/run-…/` 아래에 이펙트당 PNG 4장과 보고서가 생긴다.

### 한 시간으로 확장하는 지시문 예시

> 실작업 시간 60분 동안 하위 에이전트를 최대 16개 사용해. 15개에는 서로 다른 이펙트 테마와 고유한 ID 접두어를 배정하고, 1개에는 별도 Spellstage 시퀀스를 맡겨. 앞의 폴더 분리와 시각 검증 기준을 유지해. 한 묶음을 검토한 뒤 다음 묶음으로 넘어가. 55분부터 신규 제작을 멈추고 남은 시간에 전체 결과를 검증해. 중복을 뺀 추가 수량, 실패 목록, 경과 시간을 보고해.

작업자들이 마친 뒤 아래 명령으로 새 목록 전체를 검사한다. `--jobs 4`는 렌더러 프로세스 하나의 작업자 수다. 여러 프로세스가 GPU를 공유하므로 GPU가 포화되면 주 에이전트가 캡처를 한 번에 처리하고 나머지는 제작을 이어간다.

```powershell
.\target\release\vfxlab.exe --root captures/trial/effects --capture captures/trial/renders --jobs 4 --times '1,2' --yaws '0,90'
```

## 실행

Rust 1.95 이상과 wgpu가 사용할 수 있는 그래픽 어댑터가 필요하다. 아래 명령은 저장소의 `vfxlab` 폴더에서 실행한다.

```powershell
cargo run --release
cargo run --release -- --list
cargo run --release -- campfire
cargo run --release -- --effect torch --yaw 75 --pitch 25 --zoom 1.2
```

### 5×4 촬영 모드

`cargo run --release -- --film`으로 전체 화면에서 추천 카드를 먼저 본다. S로 추천과 전체 목록을 전환하고 좌우 방향키로 페이지를 넘긴다. Space로 일시 정지하고 Esc로 종료한다. 카드에는 이름과 추천 별만 표시한다.

창 없이 영상을 만들려면 FFmpeg의 libx264 인코더를 사용할 수 있는 환경에서 다음 명령을 실행한다. 출력 파일이 이미 있으면 새 이름을 지정한다.

```powershell
cargo run --release -- --video captures/showcase.mp4
```

1920×1080, 30fps 무음 MP4로 저장한다. 추천은 페이지당 30프레임, 이어서 추천을 포함한 전체 목록은 페이지당 15프레임을 보여준다.

### 일반 쇼케이스

Ctrl+F로 검색창에 이동해 ID, 제목, 설명을 검색할 수 있다. `fire #L`처럼 단어와 크기를 함께 지정할 수 있다. 쇼케이스 상단의 격자 버튼을 누르면 2×2 → 3×3 → 4×4 → 2×2 순서로 바뀐다. 아이콘의 사각형 수는 현재 페이지의 최대 카드 수다.

카드 오른쪽 위의 하트를 누르면 빨간색으로 채워지고 다시 누르면 해제된다. 상단 하트 버튼은 즐겨찾기만 표시하며 검색어와 크기 필터를 함께 쓸 수 있다. 즐겨찾기는 이펙트 폴더 아래 `.vfxlab-favorites/<ID>`에 빈 파일로 즉시 저장한다. 기본 경로는 `effects/.vfxlab-favorites/`이며 Git에서 제외된다. 다른 창에서 바꾼 하트는 F5로 다시 읽는다.

금색 별은 개발자 추천 표시다. 상단 별 버튼으로 추천만 모아 볼 수 있다. 하트와 별을 함께 켜면 두 조건을 모두 만족하는 카드가 표시된다. 추천 목록은 [src/recommended.txt](src/recommended.txt)에 ID를 한 줄에 하나씩 기록해 Git으로 관리한다. 변경 후 다시 빌드하면 실행 파일에 반영된다. 개인 하트를 바꿔도 추천 목록은 유지된다.

| 조작 | 동작 |
|---|---|
| 카드 클릭 또는 숫자 1–4 | 해당 이펙트 열기. 숫자 단축키는 첫 네 카드에 적용 |
| ← / → | 메뉴에서 페이지 이동, 상세 화면에서 이전·다음 이펙트 |
| 드래그 / 휠 | 상세 화면에서 카메라 회전 / 확대·축소 |
| Space / R | 재생·정지 / 시간을 0초로 초기화 |
| O / C | 자동 회전 전환 / 시작 카메라로 복귀 |
| H / Esc | 상세 화면 UI 숨김·표시 / 메뉴 복귀 |
| F5 | 목록과 셰이더를 디스크에서 다시 읽기 |

불꽃을 멈추고 `O`를 누르면 시간은 그대로 유지되고 카메라만 회전한다.

### 카드 용량

흰 파일 아이콘은 이펙트의 WGSL과 TOML에 공용 셰이더 3개를 더한 용량을 표시한다(1KB = 1,000B). 버텍스 셰이더는 화면을 덮는 삼각형 하나를 그리고 프래그먼트 셰이더는 픽셀마다 시선 방향을 따라 이펙트를 계산한다. 별도 메시나 텍스처 파일은 필요 없다. 카드 위에 마우스를 올리면 정확한 바이트 수를 볼 수 있다. 여러 종을 묶을 때는 공용분을 한 번만 더한다. 실행에는 호환 렌더러가 필요하며 렌더러와 공용 노이즈 텍스처 256KiB 등 GPU 메모리는 표시 용량에서 제외한다.

## 프로젝트 파일 구성

| 경로 | 역할 |
|---|---|
| [effects/candle/effect.toml](effects/candle/effect.toml) | 카드 제목, 크기, 설명. 폴더 이름이 ID다. |
| [effects/candle/effect.wgsl](effects/candle/effect.wgsl) | 카메라 위치, 시선 방향, 시간으로 색상을 계산하는 이펙트 함수 |
| [src/common.wgsl](src/common.wgsl) · [src/light.wgsl](src/light.wgsl) | 공용 노이즈, 광선 교차 판정, 발광 표현 함수 |
| [src/screen.wgsl](src/screen.wgsl) | 화면을 덮는 삼각형, 픽셀별 시선 계산, 셰이더 진입점 |
| [src/render.rs](src/render.rs) | 셰이더 결합, GPU 자원 생성, 그리기와 픽셀 읽기 |
| [src/main.rs](src/main.rs) · [src/catalog.rs](src/catalog.rs) · [src/starter.wgsl](src/starter.wgsl) | 실행 옵션, 이펙트 검색, `--new`용 템플릿 |
| [src/batch.rs](src/batch.rs) · [src/shots.rs](src/shots.rs) | 병렬 캡처, 구도와 시점 순서, 결과 보고서 |
| [src/showcase.rs](src/showcase.rs) · [src/ui.rs](src/ui.rs) · [src/recommended.txt](src/recommended.txt) | 탐색과 카드 표시, 빌드에 포함되는 추천 목록 |
| [src/showcase/film.rs](src/showcase/film.rs) | 5×4 촬영 모드와 MP4 출력 |
| `captures/` · `effects/.vfxlab-favorites/` · `target/` | 로컬 캡처, 개인 하트, 빌드 결과. 모두 Git에서 제외한다. |

### 이펙트 하나를 옮길 때

호환되는 VFX Lab으로 Candle을 옮기려면 `effects/candle/`의 두 파일을 폴더째 복사한다. `--save-source`도 이 두 파일을 저장한다. 공용 셰이더 3개는 받는 쪽 실행 파일에 이미 들어 있다.

다른 렌더러에 이식할 때는 `effect.wgsl` → `common.wgsl` → `light.wgsl` → `screen.wgsl` 순서로 결합한다. `vs_main`의 정점 3개는 화면을 덮는 삼각형을 만든다. `fs_main`은 픽셀마다 시선을 계산해 `effect`를 호출한다. 렌더러는 그룹 0의 바인딩 0~2에 프레임 유니폼 버퍼, 64³ R8 노이즈 텍스처, 샘플러를 순서대로 제공해야 한다. 노이즈 생성 시드와 버퍼 배치는 `render.rs`에 있다. 카드에 표시한 다섯 파일은 소스 데이터이며 실행하려면 렌더러가 필요하다.

## 창 없이 렌더링

```powershell
cargo build --release --locked
$lab = '.\target\release\vfxlab.exe'
& $lab --capture captures --jobs 4 --time 2
& $lab --capture captures --yaw 90 --pitch 12 candle torch
& $lab --capture captures --yaw 30 --pitch 76 campfire
```

각 실행은 `captures/run-…/`을 새로 만들고 480×480 PNG와 `report.md`를 저장한다. ID를 생략하면 전체 목록을 처리한다. 같은 ID를 여러 번 입력하면 한 번만 처리한다. 이미지 시간은 초 단위이며 기본값은 2초다. 수평 회전은 `--yaw`, 내려다보는 각도는 `--pitch`(0–80°), 확대율은 `--zoom`(0.5–2배)으로 지정한다.

디스플레이 창이나 마우스 입력 없이 GPU에서 직접 렌더링한다. 기본 작업 스레드는 최대 4개다. 스레드별로 셰이더, 카메라 버퍼, 렌더 타깃과 픽셀 읽기 버퍼를 분리한다. 공용 노이즈 텍스처는 읽기 전용이며 GPU 명령 큐는 공유한다. 잘못된 메타데이터나 셰이더가 있으면 해당 ID의 오류를 `.txt`에 기록하고 나머지를 완료한 후 실패 코드로 종료한다.

## 여러 장을 한 번에 렌더링

같은 셰이더를 여러 조건에서 확인할 때는 한 번의 호출에 모은다. 실행마다 GPU를 한 번 초기화하고 이펙트마다 셰이더를 한 번 컴파일한다. 각 작업 스레드는 렌더 타깃과 픽셀 버퍼를 재사용한다. `--jobs`는 동시에 처리할 이펙트 수를 제한하며 한 이펙트의 프레임은 순서대로 처리한다.

```powershell
$lab = '.\target\release\vfxlab.exe'

& $lab --capture captures --shot '2,0,12,1' --shot '1.4,144,18,1' --save-source campfire

& $lab --capture captures --time 0 --frames 48 --fps 24 torch
```

- `--times`는 `--time`의 별칭이다. 각 `--yaws` 값에 대해 시간 목록을 입력 순서대로 순회한다. 수평 각도를 하나만 쓸 때는 기존 `--yaw`도 가능하다.
- `--shot`은 `초,수평각,내려다보는각,확대율` 순서다. 뒤 두 항목은 생략하면 `--pitch`와 `--zoom`을 따른다. 여러 번 지정할 수 있으며 `--time`, `--yaw`, `--yaws`, `--frames`와 함께 쓰지 않는다.
- `--frames N`의 시작 시점은 하나의 `--time` 값(기본 2초)이며 기본 프레임률은 30fps다. 수평 각도를 여러 개 주면 각도마다 N장을 만든다.
- 조건이 하나면 기존 `run-…/<ID>.png` 경로를 유지한다. 두 개 이상이면 `run-…/<ID>/0001.png`부터 저장한다. `report.md`에 번호별 시간과 카메라 설정을 기록한다.
- `--save-source`로 해당 묶음에 사용한 두 원본 파일을 `run-…/sources/<ID>/`에 보관한다. 이후 `--root`에 그 실행의 `sources` 폴더를 지정하면 저장 당시 이펙트 파일을 다시 사용할 수 있다.

## 여러 이펙트 동시 작업

1. 각 작업에 서로 다른 ID를 할당한다. ID는 영문 소문자나 숫자로 시작하며 이후에 `-`와 `_`도 쓸 수 있다.
2. 각 작업에서 `& $lab --new blue-flame`처럼 폴더를 생성한다. 같은 ID를 동시에 요청해도 기존 폴더를 덮어쓰지 않는다.
3. 해당 작업의 `effects/blue-flame/effect.toml`과 `effect.wgsl`만 수정한다. 공용 등록 파일은 없다. 제목, 크기, 설명은 TOML에 적는다. 정렬 순서는 XS, S, M, L, XL, 기타 크기이며 같은 크기끼리는 ID순이다.
4. `& $lab --capture captures blue-flame`으로 자기 작업만 검사한다. 분리된 임시 목록은 `--root 경로`를 사용한다. 작업이 끝나면 전체 렌더링으로 합쳐 확인한다.

셰이더는 `fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f`를 정의한다. `ro`는 월드 공간 카메라 위치, `rd`는 정규화된 시선 방향이다. Y축이 위이고 바닥은 y=0이다. 기본 카메라는 (0, 0.30, 0)을 바라보며 수평 회전 0°에서 +Z 쪽, 90°에서 +X 쪽에 있다. 셰이더는 배경을 포함한 화면 RGB를 반환한다. [공용 WGSL](src/common.wgsl)에 3D 노이즈와 광선·상자 교차 함수가 있다. 각 이펙트는 개별 셰이더 모듈이므로 서로 같은 함수 이름을 사용할 수 있다.

빌드 산출물과 일상 캡처는 Git에서 제외한다. 별도 경로로 캡처해도 새 실행 폴더 안에만 `.gitignore`를 생성한다. 문서에 쓸 PNG만 골라 `docs/images/`로 복사한다.

## 검사

```powershell
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
cargo test --locked -- --include-ignored
```

마지막 명령은 GPU가 필요한 오프라인 렌더링과 쇼케이스 입력 테스트까지 포함한다.
