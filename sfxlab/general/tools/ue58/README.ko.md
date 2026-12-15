# General SFX · UE 5.8 변환 도구

World 데이터를 수정하고 Niagara System과 Level Sequence를 다시 생성할 때 사용한다. 이미 변환한 .uasset을 재생할 때는 이 도구가 필요 없다.

## 준비

- Windows 64비트, Unreal Engine 5.8.4, DirectX 12 지원 GPU, UE 5.8용 C++ 빌드 환경이 필요하다. Visual Studio 2022의 C++ 게임 개발 도구와 Windows SDK로 확인했다.
- General SFX의 `--export`로 만든 폴더 또는 전체 원본 패키지에서 실행한다. 각 효과 폴더와 `import_world.py`, `ue58/`의 상대 위치를 유지한다.
- 패키지의 코드와 스크립트를 검토한 뒤 PowerShell에서 아래 명령을 실행한다. 저장소의 템플릿을 직접 실행하면 내보낸 HLSL과 클립이 없으므로 먼저 내보낸다.

```powershell
Set-Location 'D:\SFX\run-123'
.\ue58\Build.ps1 -Ids meteor,smoke -BuildRoot 'D:\SFX\work'
```

ID를 생략하면 내보낸 World 전부를 변환한다. 별도 설치 경로는 `-Engine 'D:\UE_5.8'`처럼 지정한다. 경로가 길어지면 작업 디렉터리를 짧게 지정한다. 기본값은 내보낸 폴더의 `ue58/Builds`다.

## 결과

실행마다 별도 편집기 프로젝트가 생긴다. 빌드와 셰이더 캐시가 해당 작업 폴더에 생길 수 있다. 완료되면 출력된 `Content/GeneralSFX`를 프로젝트의 같은 경로에 복사한다. 에디터를 닫고 기존 경로와의 충돌을 먼저 확인한다. 각 ID마다 World와 Systems 폴더가 모두 필요하다. 폴더 이동은 에디터에서 한다. 생성 프로젝트의 Binaries, Intermediate, User 폴더는 게임에 필요 없다.

- `Systems/<id>/LS_<id>`를 열고 Camera Cuts 잠금을 켜면 4초 연출을 볼 수 있다. 최초 컴파일이 끝난 뒤 재생한다.
- 레벨 배치나 게임 호출에는 `NS_<id>`를 쓴다. 컴포넌트는 로컬 좌표를 사용한다. 크기를 바꿀 때는 X·Y·Z에 동일한 배율을 적용한다. 재사용하려면 Activate의 Reset을 켠다.
- User.TimeSeconds의 기본값 −1은 자동 재생이다. 0~4를 지정하면 해당 시점의 모션을 읽고 4초 수명은 그대로 유지한다. User.SoloLayer를 −1로 설정하면 전체, 0부터 지정하면 해당 레이어만 표시한다. User.Intensity와 User.Tint로 색과 발광을 조절한다. User.L0_… 등은 레이어별 불투명도다.
- 셰이더의 위치나 움직임 범위를 크게 바꾸면 `*_niagara.toml`에서 min_cm, max_cm 범위를 확인한다. 각 메시에 할당한 렌더러와 아틀라스 정보도 이 파일에 있다.
- Niagara에는 스프라이트, 빔, 평면과 메시를 전달한다. Light와 Flash는 Rust 무대 전용이다. 배경, 바닥, 동적 지형 충돌과 레벨은 제공하지 않는다. 두 효과를 함께 내보내고 둘 다 빌드하면 개별 시스템에 더해 `Mixes/LS_<기본 ID>_<추가 ID>`가 생긴다. 이 시퀀스는 `composition.csv`의 지연, 크기, 회전, 위치와 기본 효과의 연출 카메라를 사용한다.

빌드 실패 시 새 작업 폴더의 Build.log와 Generate.log를 확인한다. 변환기가 UE 5.8의 Niagara 에디터 API와 기본 모듈의 입력 이름을 사용하므로 다른 엔진 버전은 별도로 검증해야 한다.
