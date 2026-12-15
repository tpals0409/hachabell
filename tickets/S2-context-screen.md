# S2 context: screen

S2를 닫은 때(2026-12-15 18:03)의 screen 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/S2-T6.md` 기록 절: 지하철 흐름의 코드 자리, 역 차례 가정, 갈래 노선의 한계, D72 반영, Apple 문서 대조.
- `tickets/S2-T5.md` 기록 절: 버스 API 방면 나누기 규칙과 기준 값.
- `tickets/S2-T1.md`, `tickets/S2-T2.md`: 기기 설치와 탑승의 사용자 단계(다음 스프린트로 넘김).
- `implementation/ios/HachabellUITests/SubwayUITests.swift`: 재생, 잠금, 위치 권한 거절 검사와 캡처 이름.
- `scratchpad/s2t6/run.sh`, `scratchpad/s2t6/replay.py`: 받아 둔 응답을 앱에 주는 재생 서버와 실행 스크립트.

## 떠 있는 것

- 시뮬레이터 iPhone 17 `243F64CD-D729-49E8-AAFC-B654AF583F35`가 부팅된 채 둠. 끄기: `xcrun simctl shutdown 243F64CD-D729-49E8-AAFC-B654AF583F35`.
- 재생 서버(포트 8766)는 `run.sh`가 검사마다 켜고 끔. 지금 떠 있는 서버, 백그라운드 프로세스 없음.

## 확인하는 법

- 빌드 폴더는 `~/Library/Developer/Xcode/DerivedData/Hachabell-cli`(키가 든 빌드를 scratchpad 밖에 둠). `scratchpad/run-ui.sh`도 이 폴더로 바꿈.
- 지하철 재생: 프로젝트 폴더에서 `sh scratchpad/s2t6/run.sh SubwayUITests/testReplay <절대 경로 폴더> [1] [위도,경도|clear|deny]`. 셋째 인자 1이면 잠근 채, 넷째는 시뮬레이터 위치.
- 재생 기준 값: 6191을 디지털미디어시티(sgoal 8)에서 공덕(sgoal-16)까지. 남은 수 8→7→5→4→3→2→1→도착(7→5는 녹화 14, 15번 시간 초과). 알림 "공덕 2역 전" 약 65초, "공덕 1역 전" 약 77초. 열차 고르기 글 "신내행 이번 4분", "봉화산행 다음 12분". 받은 차례는 폴더의 `served.txt`.
- 위치가 오지 않는 경우는 `simctl location clear`만으로 안 됨(앞 위치가 계속 옴). 시뮬레이터를 끄고 켠 뒤 `clear`.
- 버스 API 하나: `sh scratchpad/s2t5/run-api.sh ApiRouteUITests/testRouteFromAPI <폴더> <노선> <방면> <잠금>`. 기대 정류장은 `scratchpad/s2t5/expected.py`.
- 실제 API 응답 받기: 프로젝트 폴더에서 `python3 -I scratchpad/s2t6/fetch.py <파일> <swopen|openapi> "<경로>"`. 키는 `.env`에서 읽고 저장 파일에서 지움.
- 키 grep: Secrets.xcconfig의 값, URL 풀린 꼴, 앞 16자를 scratchpad, tickets, implementation에서 셈. 0이어야 함.
- 캡처 묶음 그림: `uv run -q --with pillow python -I scratchpad/s2t5/sheet.py <결과.png> <캡처>...`.
- 단위 검사의 NotificationReplaceTests는 알림 권한이 있을 때만 돌아서, 앞에 지하철 검사만 돌면 건너뜀. 버스 UI 검사 뒤에 돌리면 돎.

## 해 보고 버린 것

- 위치 응답의 역 이름으로 열차 맞추기: 목록 이름과 다름("총신대입구(이수)"와 "이수"). statnId로 맞춤.
- `proxy.scrollTo(current)`(기본 자리): 현재 줄이 고정된 내릴 역 줄에 가려짐. `anchor: .center`로 바꿈.
- 시뮬레이터 잠금 재생을 화면 꺼짐의 근거로 쓰기: 시뮬레이터는 뒤로 간 앱을 멈추지 않음. 위치 따라가기 없이도 잠근 채 계속 불렀음.
- ws.bus.go.kr HTTPS: 15초 시간 초과. 도메인별 ATS 예외로 http.
- CLBackgroundActivitySession 문서 JSON: 경로 `corelocation/clbackgroundactivitysession-3mzv3`여야 받아짐.

## 미해결과 넘긴 것

- 완료 조건 (5)의 실제 iPhone 확인: 지하 구간에서 위치가 한동안 오지 않을 때 앱이 계속 도는지 Apple 문서에 없음. 기기 시험 때 봄(`tickets/S2-T6.md` 끝 줄들).
- 위치 권한을 거절한 승객의 지하철 흐름을 막을지: 오케스트레이터가 사용자에게 물음. 답이 오면 다시 알림. 그때까지 막지 않음.
- 서버 push(길 C): 다음 스프린트에서 더할지 정함(D72).
- 2호선 순환, 6호선 응암 순환, 1호선 갈래, 다른 갈래의 내릴 역은 다루지 않음. 경의중앙선, 공항철도 등 1~9호선 밖은 역 줄에서 거름.
- 위치 응답의 오래된 줄(recptnDt) 버리기와 SR-28: 기준 분 수 미확인이라 만들지 않음.
- 와이어프레임에 없는 글자 4개(찾기 칸 이름, 알림 글, 타는 중 오류 글 자리, 행선지별 줄 나눔)는 사용자 확인 전.
- 서울 지하철 두 도메인의 HTTPS는 curl로 다시 재지 않음.
