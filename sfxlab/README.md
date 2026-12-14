# SFX Lab

Rust와 wgpu로 만든 3D 이펙트 쇼케이스다. 촛불, 황동 화로, 모닥불, 대형 화염을 같은 카메라에서 비교할 수 있다. [480×480 결과와 작업 시간](docs/results.md)과 [작업 기록](docs/work-log.md)을 함께 제공한다.

## 실행

Rust 1.95 이상과 wgpu가 사용할 수 있는 그래픽 어댑터가 필요하다. 아래 명령은 저장소의 `sfxlab` 폴더에서 실행한다.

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

쇼케이스 상단의 격자 버튼을 누르면 2×2 → 3×3 → 4×4 → 2×2 순서로 바뀐다. 아이콘의 사각형 수는 현재 페이지의 최대 카드 수다.

카드 오른쪽 위의 하트를 누르면 빨간색으로 채워지고 다시 누르면 해제된다. 상단 하트 버튼은 즐겨찾기만 표시하며 검색어와 크기 필터를 함께 쓸 수 있다. 즐겨찾기는 이펙트 폴더 아래 `.sfxlab-favorites/<ID>`에 빈 파일로 즉시 저장한다. 기본 경로는 `effects/.sfxlab-favorites/`이며 Git에서 제외된다. 다른 창에서 바꾼 하트는 F5로 다시 읽는다.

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

## 창 없이 렌더링

한 번 빌드한 실행 파일을 여러 작업에서 재사용하면 Cargo 빌드 잠금을 기다릴 필요가 없다. 새 효과나 셰이더 수정은 즉시 반영된다.

```powershell
cargo build --release --locked
$lab = '.\target\release\sfxlab.exe'
& $lab --capture captures --jobs 4 --time 2
& $lab --capture captures --yaw 90 --pitch 12 candle torch
& $lab --capture captures --yaw 30 --pitch 76 campfire
```

각 실행은 `captures/run-…/`을 새로 만들고 480×480 PNG와 `report.md`를 저장한다. ID를 생략하면 전체 목록을 처리한다. 같은 ID를 여러 번 입력하면 한 번만 처리한다. 이미지 시간은 초 단위이며 기본값은 2초다. 수평 회전은 `--yaw`, 내려다보는 각도는 `--pitch`(0–80°), 확대율은 `--zoom`(0.5–2배)으로 지정한다.

디스플레이 창이나 마우스 입력 없이 GPU에서 직접 렌더링한다. 기본 작업 스레드는 최대 4개다. 스레드별로 셰이더, 카메라 버퍼, 렌더 타깃과 픽셀 읽기 버퍼를 분리한다. 공용 노이즈 텍스처는 읽기 전용이며 GPU 명령 큐는 공유한다. 잘못된 메타데이터나 셰이더가 있으면 해당 ID의 오류를 `.txt`에 기록하고 나머지를 완료한 후 실패 코드로 종료한다.

## 여러 장을 한 번에 렌더링

같은 셰이더를 여러 조건에서 확인할 때는 한 번의 호출에 모은다. 실행마다 GPU를 한 번 초기화하고 이펙트마다 셰이더를 한 번 컴파일한다. 각 작업 스레드는 렌더 타깃과 픽셀 버퍼를 재사용한다. `--jobs`는 동시에 처리할 이펙트 수를 제한하며 한 이펙트의 프레임은 순서대로 처리한다.

```powershell
$lab = '.\target\release\sfxlab.exe'

# 이펙트 4개 × 시점 2개 × 수평 각도 2개로 16장 저장
& $lab --capture captures --times '1,2' --yaws '0,90' --jobs 4 --save-source candle torch campfire inferno

# 필요한 구도 두 개만 순서대로 저장
& $lab --capture captures --shot '2,0,12,1' --shot '1.4,144,18,1' --save-source campfire

# 0초부터 24fps 간격으로 PNG 48장 저장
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
