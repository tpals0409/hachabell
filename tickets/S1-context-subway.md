# S1 context: subway

S1을 닫은 때(2026-12-15 14:58)의 subway 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `scratchpad/t14/build.py`: `live-*`와 D65 뒤의 `subway-alert`, `transfer-alert`, `transfer-board`를 만드는 스크립트. 이 셋을 고칠 때 t10, t11 스크립트가 아니라 이 파일을 고침.
- `scratchpad/t10/build.py`: `# === screens` 앞부분(page, phone, icon, SVG, bell)을 t11, t14가 exec로 가져다 씀. 앞부분을 고치면 세 스크립트가 다 바뀜.
- `scratchpad/t11/build.py`: 환승 화면. 갈아타는 줄(D57)의 BAND_CSS와 `stepper(..., mark="end")`.
- `design-draft/wireframe/flow-live.md`: 알림 글 규칙 표와 `flow.md`에 더할 행.
- `tickets/S1-T14.md` "미확인 풀기" 절: 실제 iPhone으로 풀 항목.

## 떠 있는 것

- `http://localhost:8765/`: 프로젝트 폴더를 연 로컬 서버. 이 세션이 띄우지 않음(띄운 세션 미확인). 꺼져 있으면 프로젝트 폴더에서 `python3 -m http.server 8765`.

## 확인하는 법

- 빌드는 먼저 시험 폴더로: `OUT=$PWD/scratchpad/<폴더> python3 -I scratchpad/t1x/build.py "$PWD"` 뒤에 `design-draft/wireframe/<화면>/a.html`과 `diff -q`. 바뀐 화면만 옮기거나 `OUT` 없이 다시 실행. t11, t14는 프로젝트 폴더 인자가 없으면 IndexError.
- A/B 페이지는 `AB=1`일 때만 다시 씀. 고름이 끝난 비교 파일을 다시 쓰지 않으려면 `AB` 없이 실행.
- 캡처: `scratchpad/t14/shot.sh <출력 폴더> <이름=주소경로> ...`(Aside repl, 폭 1400에 3폰씩, 폰마다 잘라 `<이름>-<n>.png`). 묶어 보기: `uv run -q --with pillow python scratchpad/t14/sheet.py <출력.png> <위 자를 %> <png...>`. 이 PC의 python3에는 PIL이 없음.
- 폰 틀 밖 글: Aside에서 body를 복제해 `.phone, script, style`을 지운 innerText가 빈 글인지(S1-T14 미확인 풀기에서 14쪽 0자).
- Janus(최상위에서): `cargo run -q --manifest-path 도구/janus/src-tauri/Cargo.toml --example dump -- --flow "도구/hachabell"`. `--ab`, 인자 없는 dump(티켓 problems)도 같은 꼴. 옵션은 경로 앞.
- 지하철 API: `python3 -I scratchpad/t14/api/call.py "$PWD"`. `.env`의 키를 읽고 응답에 키가 없는지 assert. 결과 `scratchpad/t14/api/result.json`.
- 키 새는지: `.env`의 KEY 값들을 scratchpad 파일 글에서 찾는 파이썬 한 줄(값은 출력하지 않음).
- SF Symbols iOS 버전: `/System/Library/PrivateFrameworks/SFSymbols.framework/Versions/A/Resources/CoreGlyphs.bundle/Contents/Resources/name_availability.plist`의 symbols, year_to_release.

## 해 보고 버린 것

- 폰마다 `element.screenshot()`: 모든 폰이 첫 폰으로 찍힘. 쪽 전체를 찍고 상자대로 자름.
- 폭 460에 폰을 세로로 쌓아 한 장: 13폰 쪽에서 "Unable to capture screenshot". 폭 1400에 3폰씩.
- 다이나믹 아일랜드 접힌 모습 오른쪽의 "정류장 전" 단위: 52.33pt에 안 들어감. 숫자만, 환승 대기는 "분"만.
- 잠금 화면 Live Activity의 진행 막대: 숫자와 같은 정보. 두 안 모두에서 뺌.
- `notify-rules` 화면 폴더: 알림 화면과 겹쳐 만들지 않고 표를 `flow-live.md`에 둠.
- 1정류장 전 배너를 따로 보내는 안: D65로 Live Activity 알림으로 바꿈.
- t14 빌드의 `LIVE_LAYOUT` 환경 변수: live-lock A를 고른 뒤 `L = "v"`로 고정.

## 미해결과 넘긴 것

- "DMC첨단산업센터 하차 알림이 켜졌어요"를 되살릴지: D65 재합의, 사용자 답 대기. 되살리면 `scratchpad/t14/build.py`의 transfer-alert 둘째 폰 아래 줄을 그 글로(그 대신 "470 상암차고지 방면 다음 15분"이 빠짐).
- `flow-live.md`의 화면 표 3행과 연결 표 8행을 `flow.md`에 넣는 일: 세션 `3647b2a5`의 파일. 들어갔는지 이 세션은 확인하지 않음.
- `docs/scenarios.md` F10의 "환승 알림의 탔어요"는 D65 뒤 "Live Activity의 탔어요". 오케스트레이터에 보고만 함.
- 버스 `design-draft/wireframe/riding/a.html`에 "앱을 끄면 하차 알림이 오지 않아요"가 남아 있음(D63은 지하철·환승만). 세션 `3647b2a5`의 파일.
- 남는 항목(실제 iPhone, 실제 탑승, 사용자 결정): `tickets/plan.md` 대기 목록(D67).
