# S2 context: spec

S2을 닫은 때(2026-12-15 18:03)의 spec 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `docs/requirements.md` 5-1절(167행부터): API 다섯의 주소, 칸, 한도, 이용 조건. 중계 서버 스프린트의 출발점.
- `docs/requirements.md` SR-53(166행): D72의 지하철 위치 받기. 위치 권한이 없을 때의 지하철 흐름은 미정.
- `tickets/S2-T3.md` "사용자가 iPhone에서 할 조작" 절: iPhone 설치 뒤 그대로 다시 씀.
- `tickets/S2-T4.md` "남은 것" 절: 계정 화면이 있어야 풀리는 항목.
- `docs/why.md` 107~113: 이번정거장의 지하철 방식. 108과 112는 직접 열지 않은 인용.

## 떠 있는 것

- 없음.

## 확인하는 법

- API 다섯을 다시 부름: 프로젝트 폴더에서 `python3 -I scratchpad/s2t4/call.py`. 응답을 `scratchpad/s2t4/<번호>_<이름>_<http|https>.json`에 덮어씀. 기대 값은 http 다섯 모두 200과 정상 코드(headerCd "0", INFO-000), https 다섯 모두 실패.
- 키가 샜는지: `tickets/S1-context-spec.md` 21~22행의 grep을 네 키(`DATA_GO_KR_KEY`, `DATA_GO_KR_KEY_ENCODED`, `SEOUL_SUBWAY_KEY`, `SEOUL_OPENAPI_KEY`)에 돌려 0.
- Janus dump: 최상위에서 `cargo run -q --manifest-path 도구/janus/src-tauri/Cargo.toml --example dump -- "도구/hachabell" > 도구/hachabell/scratchpad/s2t4/janus.json`. S2를 닫은 때 기대 값은 problems 빈 배열, 노드 113, 요구 15.
- 5-1절 표를 고친 뒤: 표의 행마다 ` | `가 8개인지 셈. 칸 안에 ` | `를 넣으면 칸이 밀림.
- 470번 정류장 사이 거리: `implementation/ios/Hachabell/Route470.swift`의 좌표를 정규식으로 뽑아 이웃 정류장 거리를 셈. 가운데 값 502m, 가장 짧은 곳 105m.
- 데이터 쪽 글자: `scratchpad/s2t4/p1.js`처럼 주소 배열을 돌며 `document.body.innerText`를 찍음. 한 repl에 2~3쪽.
- 그림으로 된 글자(예: 이번정거장 흐름 그림): curl로 `scratchpad/thisstop/img/`에 받고 Read로 봄.

## 해 보고 버린 것

- https로 API 부르기: ws.bus.go.kr, swopenAPI.seoul.go.kr은 연결 시간 초과, openapi.seoul.go.kr:8088은 SSL 오류. http만 됨.
- 열린데이터광장 검색으로 SearchSTNBySubwayLineInfo 찾기: 서비스 이름으로는 0건. OA-15442 쪽에서 샘플 주소로 찾음.
- 공공데이터포털 FAQ와 열린데이터광장 FAQ의 글자 읽기: 답이 접혀 `innerText`에 없음. 펼치는 click을 하지 않아 Aside 인용으로 둠.
- Aside exec 인용만 있는 행의 종류를 사실로 두기: 미확인으로 두고 "Aside 조사 결과의 인용이고 직접 열지 않음"을 붙임(why 108, 112).

## 미해결과 넘긴 것

- S2-T3(하지 않음): D73으로 다음 스프린트에 넘김. 지금 앱은 같은 identifier로 다시 보내지 않아 C(왜 90)는 시험 대상(`NotificationReplaceTests`)을 iPhone에서 돌려야 들을 수 있음.
- S2-T4(미확인 제출): 계정 화면의 실제 한도, 열차 위치와 도착 정보가 1,000회를 함께 쓰는지. 오케스트레이터가 대기 목록으로 넘김.
- 오케스트레이터에게 보고했고 답이 없는 것: 휴대폰이 키 하나로 직접 부르면 하루 16번의 탑승에서 멈춰 SR-25(D44)와 D69가 맞지 않음. 갤러리 심사는 스토어 등록 앱만(Aside 인용).
- 오케스트레이터에게 보고했고 답이 없는 것: iOS 앱이 http를 부르려면 세 도메인의 App Transport Security 예외가 필요.
- 오케스트레이터에게 보고했고 답이 없는 것: OA-15442는 1~8호선과 9호선 2~3단계만 다룸. 다른 노선의 역 목록 자료가 없음. 역 차례 칸이 없어 FR_CODE 차례는 가정.
- `design-draft/wireframe/flow-subway.md` 17행, 23행이 D72와 어긋남. 디자인 자리가 고칠 일로 오케스트레이터에게 보고함.
- `tickets/S1-context-spec.md` "미해결과 넘긴 것"의 SR-43, SR-32 항목은 S2에서 손대지 않음.
