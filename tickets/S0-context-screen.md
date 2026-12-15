# S0 context: screen

S0을 닫은 때(2026-12-15 09:55)의 screen 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `design-draft/design-system/tokens.css` 4~37행: 색, 둥글기, 간격, 글자의 한 원천. Swift의 Color, Font 상수로 옮길 값.
- `design-draft/design-system/components.css`: 목록 줄, 버튼, 남은 정류장, 하차 알림의 states. SwiftUI 뷰의 모양 기준.
- `design-draft/wireframe/flow.md` 화면 절과 연결 절: 화면 셋과 이동 셋. `design-draft/wireframe/riding/a.html`이 사용자가 고른 배치(D10).
- `implementation/alarm.js` 3~7행: 하차 알림의 때(남은 2, 1). Swift로 옮길 논리.
- `implementation/alarm.test.js`: 위 논리의 검사. Swift 판의 XCTest로 같은 단언을 옮김.
- `implementation/index.html` 52~54행(예시 노선과 5초), 65~120행(고르기, 이동, 도착, 알림 끄기 동작).
- `tickets/S0-T5.md` 기록 절의 SR 표: iPhone 판도 같은 통과 기준으로 맞춰 볼 표.

## 떠 있는 것

- 없음. 8765 포트 서버는 꺼짐(`lsof -iTCP:8765 -sTCP:LISTEN` 결과 없음).
- 웹 판을 다시 볼 때: `cd /Users/kimsemin/harness/도구/hachabell && python3 -m http.server 8765`. 프로젝트 폴더에서 띄워야 함. index.html이 `design-draft/design-system/`의 두 CSS를 상대 경로로 읽음.
- 백그라운드로 띄운 서버는 도구의 시간 제한(최대 2시간)에 걸려 꺼짐. 사용자가 누를 때 켜져 있는지 `curl -s -o /dev/null -w "%{http_code}" http://localhost:8765/implementation/index.html`로 먼저 확인.

## 확인하는 법

- 알림 때 검사: `node implementation/alarm.test.js` → `ok`. 틀린 논리 확인은 scratchpad에 alarm.js 사본을 만들고 `=== 2`를 `=== 3`으로 바꿔 같은 검사를 돌리면 AssertionError.
- Aside repl로 SR 확인한 꼴: 390x844, 노선 줄 → 6번째 정류장(구룡근린공원) → 알림 켜기. 현재 정류장 이동은 `page.waitForFunction`으로 is-now 줄 번호가 바뀔 때까지 기다림(5초 간격 4.87~5.04초).
- 뜬 하차 알림 수는 `#alert`의 hidden 속성에 MutationObserver를 걸어 `window.__shown`에 글을 쌓아 셈. 기준 값: 끝까지 가면 두 개, 알림 끄기 뒤면 0개.
- SR-9: 남은 3에서 알림 끄기 → 12초 기다림 → 알림 0번, 지난 정류장 줄 disabled `111100000000`.
- 긴 페이지 캡처: `page.setViewportSize`의 높이를 `document.documentElement.scrollHeight`로 두고 `page.screenshot()`.

## 해 보고 버린 것

- `page.screenshot({ fullPage: true })`: Aside 2.26.1207.418에서 첫 화면이 반복된 그림이 나옴. 높은 viewport로 바꿈.
- 클릭 뒤 `sleep(5000)`으로 시간 맞추기: Aside가 클릭 뒤 sleep을 건너뛰어 시각이 밀림. waitForFunction으로 바꿈.
- `.row` content-box: 패딩만큼 줄이 가로로 넘치고 높이 89px. components.css 4행 border-box로 고침.
- 와이어프레임의 화면 이름 박스("타고 가는 중"): 요소 표 3절에 없어 두 안에서 뺌.
- 와이어프레임 폴더 이름을 화면 이름 그대로(`타고 가는 중/`): 경로의 띄어쓰기 때문에 route, stop, riding으로 바꿈.
- `python3 -m http.server`를 `&`로 띄움: 셸이 끝나며 서버가 죽음. run_in_background로 띄움.

## 미해결과 넘긴 것

- 사용자가 웹 첫 조각을 눌러 본 답은 없음. 흐름의 고침은 S1의 iPhone 판에서 받음(D20).
- 도착 때 글자가 "내릴 정류장까지 0정류장". 용어집에 도착 때의 글이 없어 그대로 둠. iPhone 판에서 글이 필요하면 용어집에 먼저 추가.
- 도착 때 내릴 정류장 줄의 끝 표시가 "현재 정류장"만 보임(내릴 정류장 표시는 테두리로만). index.html의 renderRiding.
- tokens.css 밖의 px: 화면 최대 폭 480px, 줄 최소 높이 56px, 테두리 1·2·4px. iPhone 판에서 토큰으로 둘지 미정.
- Pretendard는 CDN에서 읽음. iPhone 판은 글꼴 파일을 앱에 넣을지 system 글꼴로 둘지 미정.
- 예시 노선 470번 12정류장은 Aside exec가 bus.go.kr과 네이버 지도에서 확인한 값. 실시간 API 연결은 하지 않음(인증키는 D18).
