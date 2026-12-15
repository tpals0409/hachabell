# S0 context: orchestrator

S0을 닫은 때(2026-12-15 09:55)의 orchestrator 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/plan.md`: M1 행, S1 계획 줄과 후보 넷, 대기 목록.
- `docs/work-log.md` 결정 표: D1~D22, A1~A7. 플랫폼은 D11, 늦음의 기준은 D16, 범위는 D22.
- `docs/why.md`: 왜 표 63행. S1에서 먼저 확인할 가능성은 61, 26. 29는 인증키가 있어야 확인(S2).
- `docs/requirements.md` 사용자 요구 표: UR-1~UR-11. 통과 기준과 시스템 요구가 있는 행은 UR-2 하나.

## 떠 있는 것

- 없음. 웹 첫 조각의 로컬 서버는 꺼져 있음. 켜는 명령: `cd /Users/kimsemin/harness/도구/hachabell && python3 -m http.server 8765`, 주소 `http://localhost:8765/implementation/index.html`.

## 확인하는 법

- Janus 트리: `/Users/kimsemin/harness`에서 `cargo run -q --manifest-path 도구/janus/src-tauri/Cargo.toml --example dump -- "도구/hachabell"`. 화면 흐름은 끝을 `-- --flow "도구/hachabell"`, 디자인 시스템은 `-- --design-system "도구/hachabell"`. 출력은 프로젝트 안 `scratchpad/`로.
- 알림 시점 논리: `node implementation/alarm.test.js` 결과 `ok`.
- 공공데이터포털 로그인 상태: `aside exec`에 읽기만 하는 지시로 확인. 2026-12-15 결과는 로그인 안 됨.

## 해 보고 버린 것

- React Native: 다이나믹 아일랜드의 화면은 SwiftUI로만 그리고 어려운 부분이 전부 플랫폼 기능이라 버림(D11).
- 웹을 본체로 쓰기: 화면이 꺼진 동안의 위치와 알림이 막혀 버림. 웹 첫 조각은 흐름 확인용으로만 남김.
- `/tmp`에 임시 파일 쓰기: hook이 막음. 임시 파일은 프로젝트 안 `scratchpad/`.
- `규칙/design-rules.md` 1번의 UI-GuideBook 스크립트: 이 PC에 없음. ui-ref MCP의 `company`를 씀(A5).
- `도구/harness-tests/measure/tickets.py`: 이 PC에 없음. S0의 세 수는 `규칙/checkin-rules.md` 8-4의 세는 법으로 직접 셈.

## 미해결과 넘긴 것

- 사용자가 웹 첫 조각을 눌러 봤다는 글은 없음. "이대로 닫음"으로 닫음(D20). 흐름의 고침은 S1의 iPhone 판에서 받음.
- 공공데이터포털 인증키: 사용자가 Aside 브라우저에서 포털에 로그인하면 에이전트가 활용신청. 대상은 서울특별시_버스위치정보조회 서비스(`https://www.data.go.kr/data/15000332/openapi.do`, 자동승인). 제출 직전에 활용 목적 문구를 사용자에게 보임. 키 값은 대화에 붙이지 않고 `.env`에. 1Password CLI는 로그인 안 됨.
- Apple Developer Program 가입 여부와 무료 계정으로 본인 iPhone에서 되는 시험의 범위: 미확인. S1 시작 때 확인.
- 스토어에 하차벨과 같은 이름의 앱이 있는지: 미확인.
- S1-T4의 탑승 시험은 사용자가 직접 470번을 타야 함. 탄 정류장을 정하는 방법이 첫 조각에는 없음(노선의 첫 정류장에서 탄다는 가정, A4).
- UR-11의 잠금 화면은 명세 세션의 가정. 사용자 글은 다이나믹 아일랜드만 말함.
- 요구 후보(요구 표에 없음): 무음 모드와 집중 모드에서의 알림, 인증키를 앱 밖에 두기.
- 명세 문서의 웹 사실 가운데 2026-12-14에 적은 행은 Aside 답의 인용. 2026-12-15 행은 명세 세션이 직접 연 것.
- commit 없음. `도구/hachabell`과 하네스의 `규칙/folder-rules.md` 수정 모두 사용자가 시킬 때.
