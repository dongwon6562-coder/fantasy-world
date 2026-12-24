# Fantasy World

Godot 4.8로 만드는 모바일 3D 판타지 게임.

- `game/`: Godot 프로젝트. Godot에서 이 폴더를 연다.
- `art/`: 장면을 만드는 스크립트와 에셋 출처(`art/CREDITS.md`).
- `tools/`: iOS 빌드와 TestFlight 업로드 스크립트.
- `.github/workflows/ios.yml`: PR마다 클라우드 Mac에서 iOS 빌드를 확인하고, `main`에 합쳐지면 TestFlight에 올린다.

시작 장면은 `game/alley/alley.tscn`(노을 진 골목)이다. 화면 왼쪽 절반을 끌면 걷고, 오른쪽 절반을 끌면 둘러본다.
컴퓨터에서는 WASD와 마우스 끌기로 움직인다.

## TestFlight 업로드에 필요한 GitHub Secrets

| 이름 | 내용 |
| --- | --- |
| `ASC_KEY_ID` | App Store Connect API 팀 키의 키 ID |
| `ASC_ISSUER_ID` | 같은 화면의 Issuer ID |
| `ASC_PRIVATE_KEY` | 내려받은 `.p8` 파일의 내용 전체 |

팀 키의 권한은 **관리(Admin)** 여야 한다. 클라우드에서 배포용 서명을 하려면 필요하다.
비밀 키, 인증서, 유료 에셋은 이 저장소에 올리지 않는다.
