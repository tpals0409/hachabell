# S2 context: subway

S2를 닫은 때(2026-12-15 18:03)의 subway 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/S1-context-subway.md`: build 스크립트(t10, t11, t14)의 쓰임과 캡처 방법. S2에 이 자리가 고친 파일이 없어 그대로 유효.
- `design-draft/wireframe/flow-subway.md` 17행, 23행: D72 뒤 맞출 자리. 대기 목록 `tickets/plan.md`의 2026-12-15 16:16 행.
- `docs/work-log.md` D72: 지하철에서도 타는 동안 위치 따라가기.

## 떠 있는 것

- 없음. `http://localhost:8765/`는 닫을 때 꺼져 있음. 켜는 명령은 `tickets/S1-context-subway.md` "떠 있는 것" 절.

## 확인하는 법

- `tickets/S1-context-subway.md` "확인하는 법" 절 그대로.
- D72 맞춤 확인: `grep -n '휴대폰 위치를 쓰지 않음\|휴대폰 위치로 정하지 않음' design-draft/wireframe/flow-subway.md`가 0줄.

## 해 보고 버린 것

- 없음.

## 미해결과 넘긴 것

- `flow-subway.md` 17행("이 흐름은 휴대폰 위치를 쓰지 않음")과 23행("현재 역과 탄 역을 휴대폰 위치로 정하지 않음")이 D72와 어긋남. 지하철 흐름에 위치 권한 창을 더할지도 함께. 티켓을 받으면 고침.
- "DMC첨단산업센터 하차 알림이 켜졌어요"를 되살릴지: D65 재합의, 사용자 답 대기(S1에서 넘김). `design-draft/wireframe/flow-transfer.md` 99행, `flow-live.md` 27행.
- `flow-live.md`의 화면 표 3행과 연결 표 8행이 `design-draft/wireframe/flow.md`에 아직 없음(`live-` 0건). 세션 `3647b2a5` 자리의 파일.
- S1 창의 F10 탔어요 건과 버스 riding의 "앱을 끄면" 글은 닫을 때 풀려 있음(`docs/scenarios.md` 94행, `design-draft/wireframe/riding/a.html` 0건).
