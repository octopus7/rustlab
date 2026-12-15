# General SFX

General SFX는 게임 이펙트 부품 36종을 재생하고 조합하는 3D 뷰어다. **World**에서 하늘·비행·폭발·지형 효과 20종을 볼 수 있다. **States**에서는 전투 스킬북의 목각인형에 상태 변화 16종을 적용한다. 화면과 조작 문구는 영어다.

![World 탭에서 유성 본체와 충격파, 화염, 연기, 파편 레이어를 재생하는 모습](world.jpg)

## 실행

저장소 루트에서 다음 명령으로 실행한다. 기존 `sfxlab.exe`의 717종 목록과 기본 실행 명령은 유지된다.

```powershell
cargo build --locked --release --manifest-path sfxlab/Cargo.toml --bin generalsfx
$lab = '.\sfxlab\target\release\generalsfx.exe'
& $lab
```

배포본에서는 압축을 풀고 `generalsfx.exe`를 실행한다. 실행 파일 바로 옆에 `general/effects/` 폴더를 둔다. 기본 장면은 유성 진입이다. Space로 정지하고 O를 누르면 시간이 멈춘 채 카메라만 회전한다. 카메라를 고정하고 움직임을 보려면 O를 끈 뒤 P를 누르고 재생한다.

| 조작 | 동작 |
| --- | --- |
| W 또는 S | World 또는 States 목록으로 이동 |
| 목록 클릭, 방향키, Home 또는 End | 항목 선택, 이전·다음, 처음·끝으로 이동 |
| 왼쪽 목록에서 다른 항목 우클릭 | 같은 목록의 효과 추가. 같은 항목을 다시 우클릭하면 제거 |
| 오른쪽 레이어 클릭 또는 우클릭 | 표시 전환 또는 해당 레이어만 재생. Show all로 복귀 |
| 오른쪽 레이어에 마우스 올리기 | World에서는 렌더 방식과 트랙 수, States에서는 부착 지점과 방출 시간 확인 |
| Space, 재생 버튼, 배속 버튼 | 재생·정지, 0.25~2배속 전환 |
| 하단 곡선 드래그 | 4초 구간의 원하는 시점으로 이동 |
| Intensity 슬라이더 | 강도 고정. 슬라이더 더블클릭으로 원본 곡선 복귀 |
| 장면 드래그, 휠, R 또는 더블클릭 | 카메라 회전, 확대·축소, 초기화 |
| O, P | 자동 회전 전환, 현재 World 카메라 위치와 구도 고정 전환 |
| World에서 1~5 | 연출 카메라, 넓은 시야, 위에서 내려다보기, 지면 시점, 하늘 보기 |
| States에서 1 또는 2 | 대상 한 명 또는 두 인형을 함께 표시 |
| E 또는 Export | 현재 선택 또는 현재 탭의 효과 전체를 원본 파일로 내보내기 |
| F5, Esc | 현재 파일 다시 읽기, 내보내기 창 또는 뷰어 닫기 |

## World 20종

| 분류 | ID와 동작 |
| --- | --- |
| 하늘 | `storm` 먹구름 집결, `cloudflash` 구름 내부 방전, `lightning` 지면 낙뢰, `cloudbreak` 유성의 구름층 관통 |
| 비행 | `meteor` 유성 진입, `flyer` 급강하와 저공 비행, `flametail` 굽이치는 화염 꼬리, `contrail` 소용돌이 비행운, `mach` 응결 원뿔, `breakup` 공중 분열 |
| 충격 | `fireball` 연쇄 화염 폭발, `shockwave` 지면 충격파, `ejecta` 충돌 파편, `smoke` 연막 확산, `implosion` 잔해 흡입과 붕괴 |
| 지형 | `rupture` 지면 균열, `uplift` 지각 융기, `magma` 바닥 용융, `eruption` 용암 분출, `lavaflow` 지형을 따라 흐르는 용암 |

17개는 OBJ 메시를 포함한다. `storm`, `cloudflash`, `smoke`는 서로 다른 깊이에 배치한 카메라 대면 스프라이트와 광원 등의 레이어로 구성한다. 메시는 3D로 회전하며 깊이와 그림자를 계산한다. 높은 곳을 바라보는 장면도 캐릭터 없이 재생할 수 있다. 각 효과는 4초 분량이다. 재생 끝에 처음으로 돌아가며 폭발과 지형 변화는 한 번의 사건으로 연출된다.

첫 효과의 카메라와 두 번째 효과의 독립된 모션을 함께 사용한다. 두 번째 효과가 화면 밖에 있으면 Wide로 전환하고 오른쪽 아래의 위치와 크기를 조절한다. 숫자를 좌우로 드래그하고 Shift로 미세 조정한다. 더블클릭하면 해당 값이 초기화된다. **Copy mix**는 두 ID와 배치값 6개를 PowerShell 명령으로 복사한다. 배포본의 실행 파일이 있는 폴더에서 사용할 수 있다.

| 값 | 의미 |
| --- | --- |
| Delay | 초 단위 시작 시간. 양수만큼 늦게 시작하며 음수는 앞부분을 건너뛴다. 4초 구간 바깥은 보이지 않는다. |
| Size, Yaw | 부품 원점을 기준으로 한 균일 배율과 Y축 회전각 |
| X, Y, Z | 미터 단위의 이동 거리. Y가 위쪽이고 Z가 깊이 방향이다. |

```powershell
& $lab meteor --view sky --time 1.7 --paused
& $lab lightning --overlay shockwave --delay 1.5 --scale 0.61
& $lab uplift --overlay eruption --view wide --delay 0.84 --scale 0.83 --offset "0,0,-1"
& $lab magma --overlay eruption --delay 0.91 --scale 0.36 --heading 40 --offset "-0.55,0.06,0.74" --view wide --time 2.24 --paused
```

## States 16종

![탄화된 목각인형에 발화 이미터를 추가한 모습](workspace.png)

기본 상태가 인형의 표면 재질과 자세를 결정한다. 추가한 상태는 자기 플립북과 메시, 방출 시간, 강도 곡선을 사용한다. 빙결과 석화는 설정한 구간에 대상 자세만 고정해 안개와 파편이 계속 움직인다.

```powershell
& $lab char --overlay burn
& $lab wetness --overlay electrify
& $lab petrify --overlay fracture --time 1.85 --paused
```

| 분류 | 독립적으로 수정할 수 있는 ID |
| --- | --- |
| 수분·냉기·전기 | `wetness` 젖음, `freezing` 빙결, `evaporation` 증발, `electrify` 감전 |
| 열 변화 | `burn` 발화, `char` 탄화, `heat` 적열, `melt` 용융 |
| 고체·분해 | `petrify` 석화, `fracture` 균열과 파쇄, `crystal` 결정 성장, `sand` 모래화 |
| 침식·회복 | `corrosion` 부식, `overgrowth` 덩굴 속박, `dissolve` 소멸, `restore` 재생과 복원 |

## 독립 제작과 검증

작업자마다 `general/effects/<id>/` 한 곳을 맡는다. `effect.toml`, `material.wgsl`, `surface.png`, `sprite.png`와 필요한 경우 `mesh.obj`를 사용한다. World는 위치·크기·회전·색·시간 및 카메라 데이터를 `motion.bin`에서 읽는다. 생성 코드를 수정했다면 해당 폴더에서 `node bake.mjs`로 다시 만든다. 생성은 Node.js 22.18에서 확인했다. 재생과 캡처에는 Node.js가 필요 없다. [World 제작법](DYNAMICS.md)과 [States 제작법](AUTHORING.md)을 참고한다.

```powershell
& $lab --list
& $lab --check
& $lab meteor --capture sfxlab/captures/look --time 0.4,1.7,2.8 --view sky
& $lab flyer --capture sfxlab/captures/orbit --time 1.7 --turntable --frames 240 --width 1280 --height 720
& $lab freezing --check
& $lab freezing --capture sfxlab/captures/look --time 0.2,1.2,2.1,3.3
& $lab freezing --capture sfxlab/captures/look --time 2.1 --material-only
& $lab freezing --capture sfxlab/captures/look --time 2.1 --solo 4
& $lab char --overlay burn --ui-preview sfxlab/captures/ui --width 1360 --height 860
```

`--check`는 GPU 없이 해당 ID의 TOML, 두 텍스처, 필요한 메시와 WGSL을 검사한다. ID를 생략한 `--check`는 전체 검사용이다. 지정한 ID의 검사와 단독 캡처는 다른 폴더의 미완성 파일을 읽지 않는다. 실행 파일이 이미 있으면 각자 Cargo를 호출할 필요가 없다.

`--solo 4`는 한 레이어만, `--layers 1,3,4`는 여러 레이어만 표시한다. 양쪽 목록 모두 기본 효과의 첫 레이어가 1번이며 추가한 효과의 레이어가 뒤에 이어진다. 원본 강도 곡선은 각각 재생된다. `--intensity`는 두 효과의 강도를 함께 고정한다. World 카메라는 `--view director|wide|overhead|low|sky`로 바꿀 수 있다. 기본값 `--yaw -40 --pitch 10 --zoom 1.06`이 원본 구도다.

### 투명 PNG와 플립북

```powershell
& $lab smoke --capture sfxlab/captures/cutout --transparent --fixed-shot 1.7 --time 0 --frames 120 --fps 30
& $lab fireball --capture sfxlab/captures/atlas --flipbook 8 --fixed-shot 1.7 --zoom 0.85
& $lab lightning --capture sfxlab/captures/atlas --flipbook 8 --layers 3,4,5,6,7 --time 0.58 --duration 2.48 --fixed-shot 1.7
```

World에서 `--fixed-shot`은 지정한 순간의 카메라를 유지한다. `--turntable`은 지정한 순간의 이펙트를 정지시키고 카메라를 한 바퀴 회전시킨다. `--transparent`는 배경과 지면의 빛을 제외한다. `--flipbook N`은 한 시점부터 4초 또는 `--duration` 구간을 N×N장으로 나눈다. 마지막 시점은 중복 저장하지 않는다. 타일 기본값은 512×512, 시트 상한은 8192×8192다.

투명 출력은 선택한 시점에서 본 2D 합성 결과다. RGB는 sRGB, 알파는 스트레이트 방식이다. HDR 발광은 알파 합성용으로 근사한다. 플립북은 왼쪽 위부터 가로로 읽는다. 타일 바깥 두 픽셀을 비우고 경계는 부드럽게 처리한다. `flipbook.toml`에 재생 길이와 프레임 속도가 기록된다.

### 긴 촬영 도중 미리보기

한 터미널에서 작업자가 공유할 큐를 연다. 서버는 Ctrl+C로 종료한다.

```powershell
.\sfxlab\target\release\generalsfx.exe --serve sfxlab/captures/queue
```

다른 터미널에서는 각자 필요한 작업만 제출한다. 이 명령은 해당 시점의 입력 파일을 복사하고 결과를 저장할 디렉터리를 출력한 뒤 돌아온다.

```powershell
& $lab meteor --queue sfxlab/captures/queue --time 0 --frames 240 --fps 60
& $lab smoke --queue sfxlab/captures/queue --flipbook 8 --fixed-shot 1.7
& $lab freezing --queue sfxlab/captures/queue --time 2.1
```

- 한 장짜리 요청은 미리보기다. 같은 기본 ID로 아직 시작하지 않은 미리보기가 여러 개면 최신본만 남긴다. 모든 수정본을 남기려면 `--capture`로 따로 실행한다.
- 서버는 긴 촬영을 최대 두 건까지 메모리에 유지한다. 한 건을 세 프레임씩 처리한 뒤 미리보기 기회를 주고 다음 촬영으로 넘어간다. GPU 용량과 처리 중인 프레임에 따라 대기가 생길 수 있다. 메모리와 장치 초기화 비용을 줄이기 위해 서버에서 GPU를 공유한다.
- 결과 경로는 `<큐>/<id>/run-…/`이다. 입력은 `source/`, 결과는 `0001.png`부터, 시간 기록은 `frames.csv`에 있다. 요청 상태는 `pending.toml`, `running.toml`, `done.toml`, `superseded.toml`, `failed.toml` 중 하나다. 실패 원인은 `error.txt`에서 확인한다.
- 같은 큐에 서버를 두 번 띄울 필요가 없다. 미리 제출한 요청만 처리하고 종료하려면 서버 실행에 `--drain`을 추가한다. 서버 재시작 시 중단된 요청은 실패로 표시한다. 필요한 것만 다시 제출한다.
- Windows에서 렌더링과 뷰어 재빌드를 병행하려면 실행 파일을 같은 폴더 안에 다른 이름으로 복사한 뒤 복사본을 서버로 실행한다. 이때도 에셋은 각 요청별로 복사된다.

## 에셋 내보내기

오른쪽 위 **Export**를 누른 뒤 **Export selection**으로 현재 선택한 효과를 저장한다. 두 효과를 조합한 상태에서는 양쪽의 원본을 저장한다. **All World** 또는 **All States**를 누르면 해당 탭의 전체 목록이 대상이다. 내보내기 중에도 다른 효과를 볼 수 있다. 완료 후 **Open folder**로 결과를 열거나 **Copy path**로 경로를 복사한다. 기본 위치는 `sfxlab/captures/exports/run-…/`이고 휴대용 배포본에서는 실행 파일 옆의 `captures/exports/`다. 원본 폴더의 모든 레이어가 포함되며 일시적인 가시성, 카메라 조작과 강도 조절은 저장하지 않는다.

명령행에서는 저장 위치를 직접 정할 수 있다.

```powershell
& $lab meteor --export sfxlab/captures/handoff
& $lab magma --overlay eruption --scale 0.36 --delay 0.91 --export sfxlab/captures/handoff
& $lab freezing --export sfxlab/captures/handoff
& $lab --export sfxlab/captures/handoff
```

ID를 생략하면 36종 전체를 내보낸다. 실행할 때마다 새 폴더를 만든다.

- **World**는 각 메시를 Z축이 위인 센티미터 OBJ로 분리한다. UE 5.8 Interchange의 Y축 반전을 고려했다. 레이어·트랙·키·카메라·강도 곡선은 각각 CSV에 저장한다. 두 효과를 함께 내보내면 루트에 배치값을 기록한 `composition.csv`가 생긴다.
- **Unreal Editor**에서 Python Editor Script Plugin을 켜고 출력 로그에 `py "D:/경로/import_world.py" meteor smoke`처럼 입력한다. 지정한 World 부품의 텍스처·메시·SubUV 머티리얼을 `/Game/GeneralSFX/World`에 저장한다. ID를 생략하면 내보낸 World 전체가 대상이다. 기존 에셋은 건너뛴다.
- **UE 5.8 자동 변환**을 쓰려면 내보낸 폴더에서 PowerShell로 `.\ue58\Build.ps1`을 실행한다. 별도 편집기 프로젝트에 Niagara System, 모듈, 머티리얼, 4초짜리 카메라 시퀀스를 생성한다. 두 효과를 함께 변환하면 `composition.csv`의 지연과 배치를 적용한 조합 시퀀스도 생긴다. [환경과 사용법](tools/ue58/README.ko.md)을 확인한다.
- **직접 구성**할 때는 `*_motion.png`와 `ReadMotion.hlsl`로 GPU에서 트랙을 읽는다. 이 PNG는 바이트 단위 데이터다. 해상도, 색 공간, 압축 방식을 유지한다. [핀 구성과 좌표 변환 안내](WORLD-HANDOFF.md)를 참고한다.
- **States**는 이미터 속성, 방출 범위, 플립북 프레임과 생명 주기별 곡선 및 해당 메시를 별도로 제공한다. [인형 좌표와 소켓 대응](HANDOFF.md)을 참고한다.
