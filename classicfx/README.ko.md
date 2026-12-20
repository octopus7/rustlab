![ClassicFX의 판타지 이펙트 9종과 3×3 실시간 조절 화면](docs/images/showcase.webp)

# ClassicFX

[English](README.md) · **한국어** · [日本語](README.ja.md)

[Rust Lab](../README.ko.md) / **Starwell과 판타지 이펙트 9종** · Rust 2024 · wgpu · WGSL · egui

검을 휘두르는 각도, 번개의 갈래 수, 화염이 식는 속도를 바꾸면서 결과를 바로 볼 수 있는 실시간 이펙트 뷰어입니다. 3×3 비교 화면에서 27개 슬라이더를 조절하거나, 효과 하나를 열어 카메라를 돌리고 원하는 순간을 살펴볼 수 있습니다.

## 바로 실행하기

Rust 2024 에디션을 지원하는 Rust·Cargo와 wgpu 호환 GPU가 필요합니다. 같은 저장소의 [Skillbook](../skillbook/)에서 후처리와 GPU 캡처 코드를 가져오므로 두 폴더를 나란히 둡니다. 저장소 루트에서 PowerShell로 시작하세요.

```powershell
Set-Location classicfx
cargo build --release --locked
$fx = '.\target\release\classicfx.exe'
& $fx --list
& $fx --grid 3
```

창을 닫은 뒤 같은 PowerShell에서 아래 예시를 한 줄씩 실행할 수 있습니다. 인자 없이 실행하면 [Starwell](effects/starwell/effect.toml)이 열립니다. `--grid`는 2×2, `--grid 3`은 3×3입니다. `--set`은 단독 화면에서 해당 실행에만 적용됩니다. 마지막 명령은 파이어볼의 불꽃 카드를 120장으로 늘리고 연기 수명을 1.2초로 지정합니다.

```powershell
& $fx --grid
& $fx crescent-slash --paused --time 0.18 --floor
& $fx fireball --set body_cards=120 --set smoke_life=1.2 --yaw -35
```

## 화면 조작

| 조작 | 결과 |
| --- | --- |
| **2 × 2** · **3 × 3** | 각 칸에 효과와 슬라이더 3개를 표시합니다. |
| 비교 화면의 제목 · 오른쪽 위 격자 아이콘 | 제목을 누르면 해당 효과를 열고, 아이콘을 누르면 그 칸의 바닥 격자만 켜거나 끕니다. |
| 슬라이더 드래그 · 두 번 누르기 | 바로 값을 바꾸거나 한 항목의 기본값을 복원합니다. |
| **G** · **Esc** | G는 단독 화면과 비교 화면을 전환합니다. Esc는 비교 화면에서 나옵니다. |
| **← / →** · **H** · **Reset** | 단독 화면에서 효과를 바꾸고, 조절 패널을 열고 닫거나 현재 효과의 기본값을 복원합니다. |
| 드래그 · 휠 · **C** | 단독 화면의 카메라를 회전하고 확대하거나 초기 시점으로 되돌립니다. |
| **Space** · **R** · 시간 막대 | 일시 정지와 재생을 전환하고 처음으로 돌아갑니다. 단독 화면에서는 막대를 드래그해 원하는 순간을 찾습니다. |

한 효과의 조절값은 두 화면에서 공유되며 창을 닫을 때까지 유지됩니다. 다음 실행에도 쓸 값은 각 폴더의 `effect.toml`을 직접 수정해 저장하세요. 실행 파일을 옮겼다면 `--root`로 효과 폴더들이 들어 있는 디렉터리를 지정하세요.

## 화면 순서와 기본값

표는 3×3 화면의 왼쪽 위부터 가로로 읽습니다. 2×2는 왼쪽 위 네 칸을 사용합니다. 별도로 제공하는 Starwell은 6초 주기에 입자 180개가 기본입니다.

| 효과와 ID | 주기 | 눈여겨볼 변화 | 비교 화면 기본값 |
| --- | ---: | --- | --- |
| [초승달 참격](effects/crescent-slash/effect.toml) `crescent-slash` | 0.8초 | 한 곡면에서 움직이는 여러 궤적과 두 번의 타격 | `arc=144` `width=0.72` `sparks=128` |
| [연쇄 번개](effects/chain-lightning/effect.toml) `chain-lightning` | 4초 | 서로 다른 경로에 생기는 주 줄기와 곁가지 | `strands=4` `branches=3` `arc_width=1` |
| [타격 섬광](effects/impact-flash/effect.toml) `impact-flash` | 0.75초 | 섬광에서 퍼지는 금빛 불꽃의 각도와 거리 | `sparks=96` `spread_angle=100` `launch_speed=9` |
| [세계수의 축복](effects/healing-light/effect.toml) `healing-light` | 6초 | 바람에 휘날리는 잎의 수, 크기와 황금 잎 비율 | `leaves=30` `leaf_size=0.5` `gold_share=20` |
| [파이어볼](effects/fireball/effect.toml) `fireball` | 2.4초 | 중심 온도와 크기, 비행 후 남는 불길의 길이 | `core_heat=1` `radius=0.49` `trail_length=2.8` |
| [대지 강타](effects/ground-slam/effect.toml) `ground-slam` | 2.5초 | 충격파를 따라 갈라지는 땅과 튀는 암석 | `wave_speed=5` `cracks=10` `rock_height=0.9` |
| [회오리바람](effects/whirlwind/effect.toml) `whirlwind` | 5초 | 회전 속도와 깔때기 모양, 나선의 밀도 | `spin=288` `top_ratio=2.4` `spirals=3` |
| [얼음 가시](effects/ice-spikes/effect.toml) `ice-spikes` | 3초 | 한 줄의 결정이 차례로 솟는 간격과 시차 | `crystals=7` `spacing=0.42` `spawn_delay=0.06` |
| [독안개](effects/poison-mist/effect.toml) `poison-mist` | 5초 | 바닥을 타고 퍼지는 폭과 상승 높이, 바람에 밀리는 거리 | `spread_speed=0.45` `smoke_height=1.3` `wind_speed=0.45` |

길이는 m, 시간은 초, 각도는 도를 사용합니다. `spawn_delay=0.06`은 화면에서 60 ms로, 상대 온도 `core_heat=1`은 100%로 표시합니다. 세계수의 축복은 기존 폴더 ID `healing-light`를 유지합니다.

## 정지 화면과 15초 시연 영상

`--capture`는 창을 열지 않고 실행마다 `run-…/`에 PNG와 `frames.csv`를 만듭니다. 첫 명령은 파이어볼의 비행과 충돌, 냉각을, 두 번째는 비교 화면 한 장을 기록합니다.

```powershell
& $fx fireball --capture captures --times '0,0.21,0.55,0.84' --width 1920 --height 1080
& $fx --grid 3 --capture captures --width 2880 --height 1620 --time 0
```

`--demo`는 모든 칸의 조절값을 동시에 움직여 60fps 기준 15초 분량인 900장을 생성합니다. 짧은 타격과 비행은 살펴보기 쉽게 재생 시간을 조정합니다. 프레임별 효과 시각과 슬라이더 값은 CSV에서 확인할 수 있습니다. 아래 마지막 줄에서만 FFmpeg의 `libx264` 인코더가 필요합니다.

```powershell
$out = 'captures/demo-3x3'
& $fx --grid 3 --demo --capture $out --width 3840 --height 2160
if ($LASTEXITCODE -ne 0) { throw "ClassicFX capture failed" }
$run = Get-ChildItem -LiteralPath $out -Directory -Filter 'run-*' | Sort-Object Name -Descending | Select-Object -First 1
ffmpeg -n -framerate 60 -start_number 1 -i "$($run.FullName)/%04d.png" -frames:v 900 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "$($run.FullName)/ClassicFX-3x3.mp4"
```

4K 예시에서 PNG 900장은 약 5.6 GB를 차지했습니다. 빠르게 확인하려면 1920×1080으로 낮추세요. 완성 영상과 중간 시퀀스, CSV는 `captures/`에만 보관하고 커밋에서 제외합니다. 이 문서의 대표 이미지는 별도로 캡처한 손실 압축 WebP 한 장입니다.

## Unreal Engine 5.9 쇼케이스

[ClassicFXShowcase](ue59/ClassicFXShowcase.uproject)는 UE 5.9 전용 C++ 프로젝트입니다. Windows에서 UE 5.9용 C++ 빌드 도구를 설치한 뒤 위에서 사용한 `classicfx` 폴더의 PowerShell에서 실행하세요. 처음부터 생성할 때는 [쇼케이스 프리셋](ue59/Showcase.toml) 한 세트를 사용합니다.

```powershell
& $fx --bake-ue59 ue59/Bake --preset ue59/Showcase.toml
.\ue59\Tools\Build.ps1
.\ue59\Tools\Run.ps1 -Mode Import
.\ue59\Tools\Run.ps1 -Mode Preview -View Eye
.\ue59\Tools\Run.ps1 -Mode Preview -View Bird
.\ue59\Tools\Run.ps1 -Mode Record -View Eye
.\ue59\Tools\Run.ps1 -Mode Record -View Bird
```

베이크는 빈 폴더에 효과별 삼각형, UV, 발광색, 재질 파라미터와 아틀라스를 저장합니다. `Import`는 이를 압축한 클립 9개와 머티리얼, [쇼케이스 레벨](ue59/Tools/showcase.py)을 만듭니다. 생성된 프로젝트에서는 `/Game/ClassicFX/Maps/Showcase`를 열고 Play를 누르세요. 기존 베이크와 에셋이 있으면 `Preview`나 `Record`부터 실행할 수 있습니다.

**연습실 배치**에서는 UE 기본 체크무늬 바닥 위에 9개 액터를 서로 다른 깊이로 놓고 원근 카메라 한 대로 모두 보여 줍니다. [벽의 기준선과 눈금](ue59/Tools/room.py)을 따라 파이어볼의 열기, 대지 강타의 충격파, 회오리바람 주변에서 빛이 어떻게 굴절되는지 확인할 수 있습니다. `-Mode Preview -NoDistortion`으로 [국소 왜곡](ue59/Tools/Distortion.hlsl)을 끄고 같은 시점을 비교하세요.

[카메라 동선](ue59/Source/ClassicFXShowcase/ShowcaseDirector.cpp)은 두 가지입니다. `Eye`는 사람 눈높이에서 옆으로 이동하고, `Bird`는 연습실 위에서 완만한 호를 그리며 내려다봅니다. `Preview`에 `-StartFrame 150`을 더하면 두 번째 루프가 시작되는 구도를 확인할 수 있습니다. 카메라가 움직이는 동안에도 왜곡은 해당 효과의 월드 좌표를 따라갑니다.

`Record`는 한 시점당 5초 동안 2.5초 주기를 두 번 촬영합니다. 빠른 참격과 타격 섬광은 한 주기에 세 번, 나머지 일곱 효과는 한 번씩 재생됩니다. 각 영상은 UE 게임 뷰포트에서 1280×720, 60fps로 촬영한 300프레임을 FFmpeg로 인코딩해 `captures/ue59/`에 저장합니다. 뷰어의 15초 슬라이더 시연은 별도로 실행합니다.

효과 하나만 베이크하려면 `& $fx fireball --set body_cards=120 --bake-ue59 ue59/Bake/Single`처럼 ID와 새 경로를 지정하고 `.\ue59\Tools\Run.ps1 -Mode Import -BakeRoot ue59/Bake/Single`을 실행하세요. 같은 이름의 생성 에셋을 갱신하므로 편집한 에셋은 먼저 보관하세요. 클립 재생에는 이 프로젝트의 C++ 모듈과 Procedural Mesh Component가 필요합니다. 빌보드의 방향과 반투명 정렬은 베이크 시점의 카메라를 기준으로 고정됩니다.

## 구현과 검증

[설정과 범위](src/effect.rs), [효과별 메시 생성](src/effects/), [마스크와 색상 처리](src/scene.wgsl), [비교 화면](src/player/grid.rs), [동시 조절 곡선](src/player/grid/demo.rs)을 따로 관리합니다. 새 효과는 `effects/<id>/`의 설정과 아틀라스, Rust 모듈을 만들고 [목록](src/effects/mod.rs)에 등록합니다. [신규 5종 제작 계획](docs/fantasy-effects-plan.ko.md)과 [파이어볼 플립북 설계](docs/fireball-flipbooks.ko.md)에서 세부 구성을 확인할 수 있습니다. 마지막 검사는 실제 GPU에서 창 없이 뷰어를 조작합니다.

```powershell
cargo fmt --check
cargo clippy --release --locked --all-targets --no-deps -- -D warnings
cargo test --release --locked -- --include-ignored
```

## 처음부터 재현하는 프롬프트

새 프로젝트에서 아래 프롬프트를 복사해 뷰어의 동작과 화면 구성을 재현할 수 있습니다. 기존 픽셀 모양까지 맞추려면 `effects/`의 원본 아틀라스와 설정 파일도 함께 제공하세요.

```text
Rust 2024로 classicfx라는 독립 실행형 3D 이펙트 뷰어를 처음부터 만들어 줘. eframe과 egui로 영어
UI를 만들고 wgpu와 WGSL로 텍스처 메시, 리본, 빌보드 파티클을 렌더링해.
Rust Lab 안에서는 이웃한 skillbook의 HDR, 블룸, 화면 캡처 기능을 재사용하고 빈 프로젝트라면 같은
기능을 직접 구현해.
효과마다 effects/<id>/effect.toml과 흑백 마스크를 2×2로 배치한 atlas.png를 만들고 고정 시드와 절대
시각으로 장면을 계산해.
멈춘 상태에서 값을 바꾸거나 시간을 되감아도 즉시 같은 결과가 나와야 해.

기본 화면은 6초 주기 입자 180개의 Starwell로 해.
3×3의 첫 줄에는 고정 곡면의 UV를 이동해 0.07초씩 0.18초 간격으로 두 번 베는 초승달 참격, 주 줄기
4개에 최대 3단계 분기가 있는 연쇄 번개, 금색 불꽃과 링이 퍼지는 타격 섬광을 배치해.
둘째 줄에는 금빛 잎맥이 있는 세계수 잎 30장, 입체 파이어볼, 균열과 암석이 파면을 따라 솟는 대지
강타를 넣어.
셋째 줄에는 나선형 회오리바람, 시간차를 두고 솟는 육각 얼음 가시, 바람에 밀리는 독안개와 기포를
넣어.
파이어볼은 화염 카드 96장을 구 안팎에 분산하고 두 종류의 16프레임 불꽃을 재생해.
지난 궤적에는 32프레임 연기를 남겨 수명에 따라 주황빛에서 숯빛으로 식고 사라지게 만들어.

아래 순서대로 각 효과의 폴더 ID와 반복 주기, 세 슬라이더의 기본값을 정해.
crescent-slash  0.8s  arc=144 width=0.72 sparks=128
chain-lightning  4s  strands=4 branches=3 arc_width=1
impact-flash  0.75s  sparks=96 spread_angle=100 launch_speed=9
healing-light  6s  leaves=30 leaf_size=0.5 gold_share=20
fireball  2.4s  core_heat=1 radius=0.49 trail_length=2.8
ground-slam  2.5s  wave_speed=5 cracks=10 rock_height=0.9
whirlwind  5s  spin=288 top_ratio=2.4 spirals=3
ice-spikes  3s  crystals=7 spacing=0.42 spawn_delay=0.06
poison-mist  5s  spread_speed=0.45 smoke_height=1.3 wind_speed=0.45

배경은 검게 하고 각 칸 왼쪽 위에는 이름, 오른쪽 위에는 가로 두 줄과 원근이 있는 세로 두 줄의 바닥
격자 버튼을 넣어.
아래에는 효과별 색을 쓴 실시간 슬라이더 3개와 현재 값을 표시해.
제목으로 단독 화면을 열고 카메라 회전, 확대, 정지, 시간 탐색과 초기화를 지원해.
2×2는 왼쪽 위 네 효과를 사용하고 화면을 전환해도 설정을 유지해.

--list, --set, --grid 3, --capture, --times와 --demo를 지원해.
3×3 시연에서는 첫 프레임에 각 효과의 대표 순간을 보여 주고 27개 슬라이더를 처음부터 함께 움직여.
3840×2160, 60fps, 15초 동안 실제 GPU로 900장을 렌더링하고 프레임별 설정을 CSV로 저장한 뒤 H.264
영상으로 검증해.
반복 경계와 역탐색, 조절 범위와 칸별 독립성을 테스트해.
영문·한글·일문 README를 만들고 한 장의 손실 압축 WebP를 공유해.
영상과 제작 시퀀스는 로컬에만 두고 커밋하지 마.

Unreal Engine 5.9 전용 C++ 쇼케이스 프로젝트도 만들어.
--bake-ue59로 효과별 삼각형, UV, 발광색, 재질 파라미터와 아틀라스를 내보내고, UE에서 압축한 클립과
머티리얼로 변환해.
대표 프리셋은 한 세트만 남겨.
UE 레벨은 격투 게임의 연습실처럼 꾸며.
엔진 기본 체크무늬 바닥 한 장과 기준선, 눈금이 있는 뒤쪽 벽과 양쪽 벽을 만들어.
월드 좌표에 Procedural Mesh 액터 9개를 앞뒤로 배치하고 하나의 연속된 공간에서 모두 보여 줘.
뷰어의 카드와 슬라이더는 UE 화면에서 빼 줘.
파이어볼의 열기, 대지 강타의 충격파, 회오리바람에만 위치와 재생 시간에 맞춰 국소적인 화면 굴절을
적용해.
벽과 바닥의 선을 기준으로 왜곡을 켠 화면과 끈 화면을 비교해.
카메라는 사람 눈높이에서 옆으로 이동하는 Eye와 위에서 부드럽게 선회하며 내려다보는 Bird 동선으로
연출해.
카메라 위치와 방향을 매 프레임 왜곡 머티리얼에 전달해.
UE 게임 뷰포트에서 각 동선을 따로 5초씩 촬영해.
2.5초 주기마다 참격과 타격 섬광은 세 번씩, 나머지는 한 번씩 반복해.
두 번째 주기에도 카메라는 끊김 없이 계속 움직여야 해.
각 영상을 1280×720, 60fps, 총 300프레임의 H.264로 내보내고 두 루프와 구도를 검증해.
영상과 중간 프레임은 커밋하지 마.
```
