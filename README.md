# Typehero

[웹에서 플레이하기](https://kveloper.github.io/typehero/) · 한국어와 영어로 즐기는 키보드 타자 전투 게임

PC 키보드와 WebGL 2를 지원하는 브라우저를 사용하세요. 화면을 한 번 클릭하면 게임에 키보드 초점이 맞춰지고 브라우저에서 소리를 재생할 수 있습니다.

## 개발 환경과 실행

[Godot 4.7.2 stable](https://godotengine.org/download/archive/4.7.2-stable/)의 Standard 에디터에서 [typehero/project.godot](typehero/project.godot)을 열고 **F5**를 누르세요. GDScript와 GL Compatibility 렌더러를 사용하며 별도 플러그인이 필요 없습니다. 시작 장면은 [main.tscn](typehero/main.tscn)입니다.

- 게임 코드와 테스트는 `typehero/`에, 게임에서 읽는 이미지·폰트·오디오는 `typehero/assets/`와 프로젝트 폴더에 있습니다. 에셋의 `*.import` 설정과 스크립트의 `*.uid` 파일도 함께 커밋합니다.
- [내보내기 설정](typehero/export_presets.cfg)에는 Web, Windows Desktop, macOS 프리셋이 있습니다. 자동 배포 대상은 Web입니다.

### 로컬 웹 빌드

Godot의 **Editor → Manage Export Templates**에서 에디터와 같은 버전의 공식 내보내기 템플릿을 설치하세요. 로컬 HTTP 서버와 Windows용 ZIP 생성에는 Python 3을 사용합니다. 아래 명령은 저장소 루트에서 실행합니다.

Windows PowerShell에서는 `Typehero.cmd`를 사용합니다. 이 스크립트는 환경 변수 `GODOT`에 지정한 실행 파일, 기본 설치 위치인 `%USERPROFILE%\Documents\Godot\Godot_v4.7.2-stable_win64.exe`, PATH의 `godot.exe`를 찾습니다.

~~~powershell
.\Typehero.cmd test
.\Typehero.cmd build-web
.\Typehero.cmd web
~~~

`godot`이 PATH에 등록된 Linux나 macOS에서는 다음 명령으로 같은 Web 프리셋을 빌드할 수 있습니다.

~~~sh
mkdir -p build/typehero
godot --headless --path typehero --import
godot --headless --path typehero --script tests.gd
godot --headless --path typehero --export-release Web
python3 -m http.server 8061 --bind 127.0.0.1 --directory build
~~~

[로컬 게임 열기](http://127.0.0.1:8061/typehero/)로 배포와 같은 경로에서 확인합니다. 서버는 **Ctrl+C**로 종료합니다. `index.html`을 파일로 직접 열면 WASM과 게임 데이터가 로드되지 않을 수 있습니다.

웹 파일은 `build/typehero/`에 생성됩니다. Windows 스크립트는 `Typehero-Web.zip`과 `.build/web-export.log`도 만듭니다. 이 파일들과 Godot 캐시는 Git에서 제외됩니다.

## GitHub Pages 배포

1. 첫 push 전에 [저장소의 Pages 설정](https://github.com/kveloper/typehero/settings/pages)에서 **Settings → Pages → Build and deployment → Source → GitHub Actions**를 선택합니다. 워크플로 템플릿을 추가할 필요가 없습니다.
2. 소스와 [deploy.yml](.github/workflows/deploy.yml)을 함께 커밋해 `main`에 push하면 자동으로 빌드합니다.
3. 수동 실행은 **Actions → Deploy Typehero to GitHub Pages → Run workflow**에서 브랜치 `main`을 선택합니다. 실행 기록에서 `build`와 `deploy`의 성공 여부와 배포 링크를 확인합니다.

GitHub 호스팅 Ubuntu 24.04 러너가 Godot 4.7.2와 같은 버전의 단일 스레드 Web 템플릿을 설치합니다. 에셋 가져오기, 게임 테스트, 릴리스 내보내기, 필수 파일 검사를 통과하면 `actions/upload-pages-artifact`가 `build/typehero/`의 내용만 업로드합니다. `actions/deploy-pages`가 이 아티팩트를 Pages에 배포합니다. 별도 PAT나 `gh-pages` 브랜치가 필요 없습니다.

동시에 한 번만 실행하며 진행 중인 배포는 취소하지 않습니다. 빌드나 테스트가 실패하면 배포 단계가 실행되지 않아 기존 버전이 유지됩니다.

### 포털 등록

| 게임 이름 | GitHub 저장소 | 웹 실행 URL |
| --- | --- | --- |
| Typehero | kveloper/typehero | https://kveloper.github.io/typehero/ |

독립 페이지와 iframe 모두 끝에 슬래시가 있는 위 주소를 사용합니다. iframe에서는 `allow="autoplay; fullscreen"`과 `allowfullscreen`을 지정하고, 게임을 클릭한 뒤 키보드를 사용하세요. 브라우저 정책에 따라 소리와 전체 화면은 사용자 조작이 필요합니다.

배포 루트의 `index.html`이 JavaScript, WASM, PCK, 아이콘과 오디오 워클릿을 상대 경로로 불러옵니다. 스타일은 HTML에 포함되며 게임 이미지와 소리는 PCK에 들어갑니다. 단일 스레드 빌드로 COOP·COEP 헤더나 서비스 워커가 필요 없습니다. WASM의 MIME 유형은 `application/wasm`입니다.

## 조작 방법

메인 메뉴 오른쪽 위에서 **한국어** 또는 **English**를 클릭하세요. 왼쪽 방향키는 한국어, 오른쪽 방향키는 영어를 선택합니다. 언어를 바꾸면 메뉴, 영웅과 보스 이름, 기술 설명, 전투 단어가 함께 바뀝니다. 마지막으로 선택한 언어는 자동 저장됩니다. 최고 점수는 언어별로 저장되며 초기화도 선택한 언어에만 적용됩니다.

**English mode** — Click **English** in the top right of the main menu or press the right arrow key. Choose **Start Game**, select a hero with the arrow keys, then press Enter to confirm and Enter again to fight. Type the words as shown and press Enter or Space to submit. Capitalization does not matter. KPM means keystrokes per minute. Press F1 for help or Esc to pause.

메인 메뉴에서 위아래 방향키와 Enter 또는 마우스로 항목을 선택합니다. 게임 시작을 선택한 뒤 좌우 방향키로 영웅을 고르고 Enter로 결정하세요. 보스 소개 화면에서 Enter를 누르면 전투가 시작됩니다. 화면에 보이는 순서대로 단어를 입력한 뒤 Enter 또는 스페이스로 제출합니다. 한국어 모드에서는 영문 자판도 두벌식으로 변환됩니다. 영어 모드에서는 영문 자판을 사용하며 대소문자를 구분하지 않습니다. F1은 도움말, Esc는 일시정지, F11은 전체 화면 전환입니다.

## 설정

메인 메뉴나 일시정지 화면에서 **설정**을 선택하세요. 배경음악과 효과음은 각 슬라이더를 끌거나 위아래 방향키로 항목을 고른 뒤 좌우 방향키로 5%씩 조절할 수 있습니다. 0%는 음소거입니다. 효과음을 조절하면 짧은 미리 듣기가 재생됩니다.

창 모드와 전체 화면은 설정에서 선택하거나 F11로 전환할 수 있습니다. 데스크톱 버전은 음량과 화면 설정을 기기에 저장합니다. 웹 버전은 음량과 최고 점수를 브라우저에 저장하며 전체 화면은 접속할 때마다 직접 켜야 합니다. 설정에서 Esc를 누르면 설정을 열었던 화면으로 돌아갑니다. 일시정지 화면에서는 **계속하기** 또는 Esc로 전투를 재개합니다. **메인 화면으로 돌아가기**를 선택하면 현재 전투가 종료됩니다.

**최고 기록 초기화**를 누르면 현재 기록을 확인하고 초기화하거나 취소할 수 있습니다. 진행 중인 전투 점수와 음량, 화면 설정은 그대로 유지됩니다.

## 전투

적이 기술을 쓰거나 오답으로 연속 정답이 끊길 때, 체력을 회복할 때 서로 다른 효과음이 재생됩니다. 최대 체력에서 초록 단어를 맞히면 일반 정답 효과음이 재생됩니다.

10초마다 등장하는 빨간 단어로 보스를 공격합니다. 회색 붕대 단어는 공격력이 없고 보라색 단어는 빠르게 떨어집니다. 초록색 단어는 체력을 1 회복합니다. 단어를 놓치면 체력이 1 감소합니다. 보스를 쓰러뜨리면 다음 스테이지에서 체력이 회복됩니다. 최종 보스는 체력이 10입니다.

게임 오버 화면이 뜨고 1초가 지나면 Enter나 스페이스를 새로 누르거나 **영웅 선택** 버튼을 클릭해 돌아갈 수 있습니다.

- 라이노는 체력 7, 다른 두 영웅은 체력 5로 시작합니다.
- 카린은 Ctrl을 누르면 5초간 낙하 속도를 절반으로 줄입니다. 재사용 대기시간은 발동 시점부터 20초입니다.
- 이그니스는 일반 생성 시 5% 확률로 주황색 불타는 단어를 받습니다. 입력하면 화면의 단어가 모두 사라지고, 함께 사라진 빨간 단어마다 공격합니다. 각 공격에 보스의 방어 확률이 적용됩니다.

점수는 현재 연속 정답 수 × 직접 입력한 단어의 글자 수입니다. 오답을 제출하거나 단어를 놓치면 연속 횟수가 초기화됩니다. 새 스테이지에서도 1회부터 시작합니다. 화염으로 함께 지운 단어는 점수와 연속 횟수에 포함되지 않습니다.

두 언어 모두 분당 목표 타수는 1~3스테이지 200타, 4~6스테이지 300타, 7~9스테이지 400타입니다. 영어 단어 565개는 각각 대응하는 한글 단어의 두벌식 타수와 알파벳 수가 같습니다. 예를 들어 한글 6타에 해당하는 자리에는 영어 6글자가 나옵니다. 제출 키는 제외합니다. 잘탄의 무거운 일격이 발동하면 5초 동안만 생성량이 1.3배가 됩니다. 최고 점수는 Godot의 사용자 데이터 폴더에 저장됩니다.

## 타자 통계

현재 타수는 최근 10초간 제출한 단어의 입력 타수(한국어는 두벌식, 영어는 알파벳 한 글자당 1타)를 분당 값으로 환산합니다. 평균 타수는 해당 스테이지의 전투 시간 전체를 기준으로 계산합니다. 두 수치 모두 오답을 포함하고 일시정지와 설정 화면에서 보낸 시간은 제외합니다.

정확도는 제출한 단어 중 정답의 비율입니다. 제출 전에는 대시로 표시합니다. 놓친 단어와 화염으로 함께 제거한 단어는 제출 수에 포함되지 않습니다. 최대 연속 입력은 해당 스테이지에서 끊김 없이 맞힌 단어 수 중 가장 큰 값입니다.

## 제작

2026년 정상혁 제작
