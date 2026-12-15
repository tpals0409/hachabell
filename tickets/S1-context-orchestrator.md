# S1 context: orchestrator

S1을 닫은 때(2026-12-15 14:58)의 orchestrator 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/plan.md`: M1 행, S2 계획 줄과 후보 셋, 대기 목록의 2026-12-15 행.
- `docs/work-log.md` 결정 표: D23~D67, A8~A20. 알림을 쌓지 않음은 D59, 알림 꼴과 위젯은 D65, 닫는 결정은 D67.
- `design-draft/ab/ab.md`: A/B 고름 전부. 대기 행 없음.
- `design-draft/wireframe/flow.md`: 화면 24, 연결 39. 지하철, 환승, Live Activity는 `flow-subway.md`, `flow-transfer.md`, `flow-live.md`.
- `docs/requirements.md` 5절 머리글: S1 통과 기준은 SR-1~SR-22와 SR-40. SR-23은 뺌(A20).

## 떠 있는 것

- 로컬 서버: 프로젝트 폴더에서 `python3 -m http.server 8765 --bind 127.0.0.1`. 오케스트레이터 세션의 백그라운드 작업이라 세션이 닫히면 꺼짐. 주소 `http://localhost:8765/design-draft/wireframe/<화면>/a.html`.
- paseo 세션 다섯: 자리 표(`docs/work-log.md` 7행 아래)의 `S1부터` 행. 모두 쉬는 중.

## 확인하는 법

- Janus: `/Users/kimsemin/harness`에서 `cargo run -q --manifest-path 도구/janus/src-tauri/Cargo.toml --example dump -- "도구/hachabell"`. 끝을 `-- --flow`, `-- --ab`, `-- --design-system`으로 바꾸면 화면 흐름, A/B, 디자인 시스템. 닫을 때 값은 problems 0, 왜 노드 106, 요구 15.
- A/B 고름: 사용자는 Janus에서 고름. `design-draft/ab/ab.md` 상태 칸이 "고름(A)"나 "고름(B)"로 바뀜. 기다린다고 말하기 전에 이 칸을 읽음.
- 사용자 확인 줄: `grep -nE '^- [0-9]{4}-[0-9]{2}-[0-9]{2}( [0-9]{2}:[0-9]{2})? 사용자 확인\. 사용자 글 "' tickets/S1-T*.md`.
- 세션 보고의 "확인 완료"는 캡처나 파일을 직접 연 것만 사용자 보고에 "확인 완료"로 옮김.

## 해 보고 버린 것

- `ab.md` 올린 세션 칸에 paseo에 없는 ID를 적기: Janus 고름 알림이 닿지 않아 다음 비교가 안 뜸. 실제 세션 ID 앞 8자를 적음(A13).
- A/B 여러 축을 한꺼번에 올리기: 한 번에 한 축(D31).
- 하위 세션에 준 `rg`의 제외 glob `'!subway/**'`: 맞지 않음. `'!**/subway/**'`.
- `도구/harness-tests/measure/tickets.py`: 이 PC에 없음. 세 수는 `규칙/checkin-rules.md` 8-4의 세는 법으로 직접 셈.
- 설명 글, 묻는 문장, 안내 문장: 사용자가 세 번 지움(D40, D62, D63). 새 화면에 넣지 않음.

## 미해결과 넘긴 것

- 사용자는 iPhone 앱과 와이어프레임을 직접 눌러 봤다는 글을 쓰지 않음. 미확인 제출 9개는 "추천대로"로 받음(D67).
- 470번 실제 탑승 시험: S1-T4 하지 않음. Apple ID 서명과 iPhone 설치가 먼저. 앱은 탑승 기록을 남기지 않음(`tickets/S1-T4.md` 기록).
- 실제 iPhone 확인 뒤 한 번에 고칠 것: SR-6, SR-7, SR-16, 요소 표 2행, A10(D65(7), 대기 목록).
- 앱은 와이어프레임보다 뒤에 있음. 앱에 든 것은 S1-T2, T3, T12와 A19, D63까지. 즐겨찾기, 검색, 지하철, 환승, Live Activity, 위젯은 앱에 없음.
- 확정하지 않은 글자: 환승 대기 카드의 "다음 13분". "DMC첨단산업센터 하차 알림이 켜졌어요"는 화면에서 빠진 채로 둠(오케스트레이터 판단, 사용자 답 없음).
- 답을 받지 못한 결정: 탑승 시험 기록 방법, 타는 곳 근처에서 먼저 묻기의 "항상" 권한, F9와 F20을 합칠지, 대기 목록의 "사용자가 정할 값" 행.
- 사용자가 직접 지울지 정할 것: 빈 폴더 `design-draft/subway/transfer`, `design-draft/subway`. Aside 세션 폴더의 키 사본은 닫을 때 그 폴더가 없어 확인하지 못함.
- `human/` 현황판은 S1-T8 뒤로 맞추지 않음.
- commit 없음. push와 배포도 없음. 저장소 전체가 untracked.
