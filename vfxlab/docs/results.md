# 3D 불꽃 네 가지

2026년 12월 14일, Windows에서 NVIDIA GeForce RTX 4060으로 렌더링했다. 모든 이미지는 **480×480 PNG**이며 애니메이션 시작 후 **2.0초**에 촬영했다. 카메라를 12° 아래로 기울이고 확대율은 1배로 고정했다.

## 같은 순간을 세 방향에서 보기

| 이펙트 | 정면 0° | 측면 90° | 후면 180° |
|---|---|---|---|
| **XS** 촛불 | ![촛불 정면](images/front/candle.png) | ![촛불 측면](images/side/candle.png) | ![촛불 후면](images/back/candle.png) |
| **S** 황동 화로 | ![화로 정면](images/front/torch.png) | ![화로 측면](images/side/torch.png) | ![화로 후면](images/back/torch.png) |
| **L** 모닥불 | ![모닥불 정면](images/front/campfire.png) | ![모닥불 측면](images/side/campfire.png) | ![모닥불 후면](images/back/campfire.png) |
| **XL** 대형 화염 | ![화염 정면](images/front/inferno.png) | ![화염 측면](images/side/inferno.png) | ![화염 후면](images/back/inferno.png) |

촛농이 흐른 자국과 심지의 휨, 화로의 통풍구, 겹친 장작, 숯 사이의 균열이 각도에 따라 달라진다. 셰이더는 카메라에서 시선을 따라 불꽃과 연기의 밀도를 누적하고, 불투명한 표면에 닿으면 그 뒤의 불꽃을 가린다.

### 위에서 본 모닥불

수평 회전 30°, 내려다보는 각도 76°에서 같은 장면을 다시 렌더링했다. 돌이 둘러싼 범위와 중심으로 기울어진 장작의 배치를 확인할 수 있다.

![위에서 내려다본 모닥불](images/overhead/campfire.png)

## 작업과 렌더링에 걸린 시간

공용 3D 렌더러 작업을 기록한 **21:58:39**부터 문서용 마지막 캡처를 저장한 **22:08:32**까지 **9분 53초**가 걸렸다. 시각은 한국 표준시다. 최초 프로젝트 생성, 이전 시안, 캡처 이후의 테스트와 문서 정리는 이 구간에서 제외했다. [별도 작업 기록](work-log.md)에 측정 범위와 분담을 적었다.

| 이펙트 ID | 정면 | 측면 | 후면 |
|---|---:|---:|---:|
| `candle` | 151.4 ms | 198.4 ms | 193.5 ms |
| `torch` | 125.5 ms | 138.1 ms | 135.7 ms |
| `campfire` | 125.5 ms | 138.5 ms | 144.3 ms |
| `inferno` | 123.3 ms | 174.9 ms | 153.8 ms |
| **GPU 초기화를 포함한 전체 경과 시간** | **697.2 ms** | **813.9 ms** | **811.8 ms** |

각 항목은 셰이더 준비부터 GPU 렌더링, 픽셀 읽기, PNG 저장까지의 경과 시간이다. 한 뷰에서 네 항목은 병렬로 진행하므로 합산하지 않는다. 측면과 후면, 위에서 본 모닥불은 별도 프로세스로 동시에 실행했다. 위에서 본 모닥불 하나는 104.4 ms, 초기화를 포함하면 816.8 ms가 걸렸다. 측정값은 해당 실행의 기록이며 실시간 FPS는 측정하지 않았다.

## 재현

`vfxlab` 폴더에서 다음 명령을 실행한다. ID를 지정하므로 다른 작업자가 새 이펙트를 추가해도 같은 네 장면만 처리한다.

```powershell
cargo build --release --locked
$lab = '.\target\release\vfxlab.exe'
foreach ($angle in 0, 90, 180) {
    & $lab --capture captures --jobs 4 --time 2 --yaw $angle --pitch 12 candle torch campfire inferno
}
& $lab --capture captures --time 2 --yaw 30 --pitch 76 campfire
```

화면을 열지 않고 각 실행 폴더의 `report.md`에서 각도, 시간, 결과를 확인할 수 있다. 전체 작업 절차와 조작은 [사용 안내](../README.md)에 있다.
