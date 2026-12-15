# General SFX

전투 스킬북의 목각인형에서 16종의 상태 변화를 재생한다. 표면 재질과 입자, 리본, 메시를 따로 확인하고 다른 상태의 이미터를 추가할 수 있다. 실행 파일은 영어로 표시한다.

![탄화된 목각인형에 발화 이미터를 추가한 화면](workspace.png)

## 실행

저장소 루트에서 다음 명령으로 실행한다. 기존 `sfxlab.exe`의 717종 목록과 기본 실행 명령은 유지된다.

```powershell
cargo build --locked --release --manifest-path sfxlab/Cargo.toml --bin generalsfx
$lab = '.\sfxlab\target\release\generalsfx.exe'
& $lab
```

배포본에서는 압축을 풀고 `generalsfx.exe`를 실행한다. 실행 파일 바로 옆에 `general/effects/` 폴더를 둔다. 기본 상태는 빙결이다.

| 조작 | 동작 |
| --- | --- |
| 왼쪽 목록 클릭, ← 또는 → | 기본 상태 선택 |
| 왼쪽 목록에서 다른 상태 우클릭 | 해당 상태의 이미터 추가. 같은 항목을 다시 우클릭하면 제거 |
| 오른쪽 레이어 클릭 또는 우클릭 | 표시 전환 또는 해당 레이어만 재생. Show all로 복귀 |
| 오른쪽 레이어에 마우스 올리기 | 부착 지점, 렌더 방식, 방출 시간 확인 |
| Space, 재생 버튼, 배속 버튼 | 재생·정지, 0.25~2배속 전환 |
| 하단 곡선 드래그 | 4초 구간의 원하는 시점으로 이동 |
| Intensity 슬라이더 | 강도 고정. Auto 또는 슬라이더 더블클릭으로 곡선 복귀 |
| 장면 드래그, 휠, R | 카메라 회전, 확대·축소, 초기화 |
| 1 또는 2 | 대상 한 명 또는 두 인형을 함께 표시 |
| F5, Esc | 현재 파일 다시 읽기, 창 닫기 |

기본 상태가 인형의 표면 재질과 자세를 결정한다. 추가한 상태는 자기 플립북과 메시, 방출 시간, 강도 곡선을 사용한다. `--solo` 번호는 기본 상태의 첫 이미터부터 1로 시작하며 뒤에 추가한 이미터가 이어진다. 일반 재생에서는 두 묶음이 각자의 곡선을 따른다. 강도를 고정하면 두 묶음에 함께 적용된다. 빙결과 석화는 설정한 구간에 대상 자세만 고정해 안개와 파편이 계속 움직인다.

## 첫 조합 세 가지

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

작업자마다 `general/effects/<id>/` 한 곳을 맡는다. 수정할 파일은 `effect.toml`, `material.wgsl`, `surface.png`, `sprite.png`와 필요한 경우 `mesh.obj`다. PNG와 OBJ는 원본 에셋으로 직접 사용할 수 있다. 생성 코드를 수정했다면 해당 폴더에서 `node bake.mjs`로 다시 만든다. 생성은 Node.js 22.18에서 확인했다. 재생과 캡처에는 Node.js가 필요 없다. [파일 형식과 부품 제작법](AUTHORING.md)

```powershell
& $lab --list
& $lab freezing --check
& $lab freezing --capture sfxlab/captures/look --time 0.2,1.2,2.1,3.3
& $lab freezing --capture sfxlab/captures/look --time 2.1 --material-only
& $lab freezing --capture sfxlab/captures/look --time 2.1 --solo 4
& $lab char --overlay burn --ui-preview sfxlab/captures/ui --width 1360 --height 860
```

`--check`는 GPU 없이 해당 ID의 TOML, 두 텍스처, 필요한 메시와 WGSL을 검사한다. ID를 생략한 `--check`는 전체 검사용이다. 지정한 ID의 검사와 단독 캡처는 다른 폴더의 미완성 파일을 읽지 않는다. 실행 파일이 이미 있으면 각자 Cargo를 호출할 필요가 없다.

### 긴 촬영 도중 미리보기

한 터미널에서 작업자가 공유할 큐를 연다. 서버는 Ctrl+C로 종료한다.

```powershell
.\sfxlab\target\release\generalsfx.exe --serve sfxlab/captures/queue
```

다른 터미널에서는 각자 필요한 작업만 제출한다. 이 명령은 해당 시점의 입력 파일을 복사하고 결과를 저장할 디렉터리를 출력한 뒤 돌아온다.

```powershell
& $lab melt --queue sfxlab/captures/queue --time 0 --frames 180 --fps 45
& $lab freezing --queue sfxlab/captures/queue --time 2.1
```

- 한 장짜리 요청은 미리보기다. 같은 기본 ID로 아직 시작하지 않은 미리보기가 여러 개면 최신본만 남긴다. 모든 수정본을 남기려면 `--capture`로 따로 실행한다.
- 서버는 긴 촬영을 최대 두 건까지 메모리에 유지한다. 한 건을 세 프레임씩 처리한 뒤 미리보기 기회를 주고 다음 촬영으로 넘어간다. GPU 용량과 처리 중인 프레임에 따라 대기가 생길 수 있다. 메모리와 장치 초기화 비용을 줄이기 위해 서버에서 GPU를 공유한다.
- 결과 경로는 `<큐>/<id>/run-…/`이다. 입력은 `source/`, 결과는 `0001.png`부터, 시간 기록은 `frames.csv`에 있다. 요청 상태는 `pending.toml`, `running.toml`, `done.toml`, `superseded.toml`, `failed.toml` 중 하나다. 실패 원인은 `error.txt`에서 확인한다.
- 같은 큐에 서버를 두 번 띄울 필요가 없다. 미리 제출한 요청만 처리하고 종료하려면 서버 실행에 `--drain`을 추가한다. 서버 재시작 시 중단된 요청은 실패로 표시한다. 필요한 것만 다시 제출한다.

## 에셋 내보내기

```powershell
& $lab freezing --export sfxlab/captures/handoff
& $lab --export sfxlab/captures/handoff
```

첫 명령은 빙결 하나를, 두 번째 명령은 전체를 새 실행 폴더에 저장한다. 텍스처와 설정에는 ID 접두어가 붙는다. OBJ는 Z축이 위로 향하도록 변환하고, 단위는 센티미터로 맞춘다. 이미터별 속성, 방출 범위, 플립북 프레임과 생명 주기별 곡선은 CSV로 제공한다. [원본 좌표와 변환 규칙](HANDOFF.md)

이 자료로 언리얼에서 머티리얼과 나이아가라 시스템을 구성할 수 있다. 자동으로 `.uasset`을 만드는 기능은 포함하지 않는다. 대표 장면은 Rust 렌더러의 결과다.
