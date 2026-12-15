# S2 context: design

S2를 닫은 때(2026-12-15 18:03)의 design 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/S1-context-design.md`: 생성기, 확인하는 법, 해 보고 버린 것의 원본. S2에서 이 자리는 파일을 고치지 않아 그대로 유효.
- `scratchpad/t9/make_wireframes.py`: 버스 와이어프레임 생성기. 대기 목록 101행(뒤로 가기)은 `design-draft/wireframe/` HTML을 손으로 고치지 않고 이 파일을 고쳐 다시 만듦.
- `design-draft/wireframe/flow-subway.md` 17행, 23행: 대기 목록 103행의 "휴대폰 위치를 쓰지 않음" 고칠 자리.
- `tickets/plan.md` 대기 목록 101행, 103행: S2 도중 이 자리로 넘어온 일. 102행, 104행은 지하철 흐름의 미정 값이라 와이어프레임 전에 결정 필요.
- `design-draft/ab/ab.md`: A/B를 올리기 직전에 다시 읽고 한 행만 더함.

## 떠 있는 것

- 없음. S1 context의 로컬 서버(pid 7295, 포트 8765)는 2026-12-15 18:03에 떠 있지 않음. 다시 띄우기는 프로젝트 폴더에서 `python3 -m http.server 8765 --bind 127.0.0.1`.

## 확인하는 법

- Janus, Aside 캡처, 위젯 크기, SF Symbols 버전, 아이콘 목록: `tickets/S1-context-design.md` "확인하는 법" 절 그대로.
- 서버 확인: `lsof -iTCP:8765 -sTCP:LISTEN -n -P`.

## 해 보고 버린 것

- 없음. S2에서 이 자리는 시도한 방법이 없음. S1의 것은 `tickets/S1-context-design.md` "해 보고 버린 것" 절.

## 미해결과 넘긴 것

- S2에 맡은 티켓 없음. 받은 일은 S2를 열 때의 읽음 보고 1건뿐.
- 이 자리에 남은 S1 항목 2개(S2 첫 보고에서 셈): D62 뒤 타는 곳 근처 알림에 어느 즐겨찾기의 알림인지 보이는 글자 없음(결정 없음). `design-draft/design-system/components.css` 42행 `.foot .note` 규칙이 쓰는 곳 없이 남음.
- S1 context의 나머지 두 줄(실제 iPhone·API 남는 항목, 어긋남 후보 셋)은 `tickets/plan.md` 대기 목록의 2026-12-15 14:56 행으로 넘어가 이 자리에서 세지 않음.
- 와이어프레임의 뒤로 가기와 지하철 글자·배치 맞추기(`tickets/plan.md` 대기 목록 101행, 103행): 티켓과 파일 범위를 받지 않아 시작하지 않음.
