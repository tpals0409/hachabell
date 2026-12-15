# S1 context: spec

S1을 닫은 때(2026-12-15 14:58)의 spec 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `docs/requirements.md` 5절 머리글: S1 기준은 SR-1~SR-22와 SR-40. SR-43은 "넣기로 함" 꼴이라 진동 확인 전에는 SR-7 배너가 앱의 동작.
- `tickets/S1-T13.md` "고칠 S1 행(고치지 않음)" 절: SR-43 확정 때 한 번에 고칠 행 목록.
- `docs/why.md` 84~106: Apple 문서, 버스 API, 배민 근거. 미확인은 86, 88, 90, 97, 104.
- `reference/delivery-app-notifications.md`: "직접 열어 봄"과 "조사 세션 보고"가 섞여 있음. 대조 칸을 보고 씀.
- 티켓 셋(`tickets/S1-T1.md`, `S1-T6.md`, `S1-T13.md`)의 "미확인 풀기" 절: 남은 항목과 못 맞춘 까닭.

## 떠 있는 것

- 없음.

## 확인하는 법

- Janus dump는 `tickets/S0-context-spec.md` "확인하는 법" 그대로. S1을 닫은 때 기대 값은 problems 빈 배열, 노드 106, 요구 15.
- 서울 버스 두 정류장 후보 노선: `python3 scratchpad/s1t13/bus.py <탄 arsId> <내릴 arsId>`. 응답을 `scratchpad/s1t13/bus/`에 덮어씀. 다른 곳에 두려면 `bus2.py`처럼 OUT만 바꾼 사본을 씀. 12007→01009는 270, 470, 급행470과 호출 6번이 기준 값.
- ws.bus.go.kr에는 `.env`의 `DATA_GO_KR_KEY_ENCODED`를 씀. 저장한 주소의 키는 `<KEY>`로 바꿈.
- 키가 샜는지 확인: `grep -rlF "$(sed -n 's/^DATA_GO_KR_KEY_ENCODED=//p' .env)" scratchpad/<폴더> | wc -l`이 0. 인코딩 안 된 키(`DATA_GO_KR_KEY`)도 같은 식으로 봄.
- Apple 문서 열기: `scratchpad/s1t13/a1.js`처럼 주소 배열을 돌며 `t.evaluate(()=>document.querySelector('main')?.innerText)`를 찍음. 한 repl에 4쪽까지면 118초 안에 끝남. 셋을 백그라운드로 함께 돌릴 수 있음.
- 공공데이터포털 API가 있는지: 없는 주소는 400 코드 12 "NO_OPENAPI_SERVICE_ERROR", 있는데 키가 미등록이면 403 코드 30. 주소는 데이터 쪽의 "Base URL" 글로 찾음.
- 왜 표에 행을 더할 때는 `cat >>`로 붙임. 표 끝에 빈 줄이 끼면 Janus가 그 뒤 행을 못 읽어 "왜 표에 없는 노드"를 냄.

## 해 보고 버린 것

- Aside `t.screenshot({path})`를 프로젝트 폴더에 저장: "escapes the session directory"로 막힘. 그림은 `data-lazy-src` 주소를 얻어 curl로 `scratchpad/close/img/`에 받고 Read로 봄.
- 네이버 블로그 그림 주소를 처음 열린 쪽에서 모으기: 지연 로딩이라 2장만 잡힘. 30번 스크롤한 뒤 `.se-component`에서 글 옆 그림을 찾음.
- TAGO 지하철정보 주소 `SubwayInfoService`: 코드 12. 맞는 Base URL은 `SubwayInfo`.
- 2정류장 전 알림을 AlertConfiguration으로 정해 중간 보고에 씀: 오케스트레이터가 "확정으로 적지 않기"로 되돌림. 사용자 결정 전 값은 "후보, 사용자 결정 대기"로 적음.
- 티켓 왜 칸에 번호 둘("98, 100"): 오케스트레이터가 앞 티켓 꼴인 번호 하나로 고치게 함.
- 다른 세션 티켓의 Janus problems(S1-T12, T14, T15 왜 칸): 고치지 않고 오케스트레이터에게 넘김. 그 세션이 고침.

## 미해결과 넘긴 것

- SR-43(1정류장 전 Live Activity 알림)은 실제 iPhone 진동(why 86) 확인 뒤 확정. 그때 SR-6, SR-7, SR-16, `docs/element-table.md` 42행과 85행, 작업 기록 A10을 한 번에 고침(D65(7)).
- `docs/requirements.md` SR-32의 "환승 알림에 탔어요"와 `docs/glossary.md` 탔어요 행의 "환승 알림 버튼": F10, S25는 "Live Activity의 탔어요"로 바꿨으나 이 둘은 꼴이 달라 그대로. 오케스트레이터에게 보고했고 답 없음.
- TAGO 지하철정보 활용신청(why 105): 사용자가 공공데이터포털에서 신청해야 F23 호출을 시험할 수 있음.
- 서울교통공사 환승역 소요시간 자료(why 106): 내려받아 열지 않음.
- 남은 실제 iPhone, 실제 탑승 항목: 티켓 셋의 "미확인 풀기" 절. D67(1)로 `tickets/plan.md` 대기 목록에 넘김.
