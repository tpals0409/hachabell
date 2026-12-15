# S2 context: orchestrator

S2를 닫은 때(2026-12-15 18:03)의 orchestrator 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/plan.md`: M1 행, S3 계획 줄과 후보 넷, 대기 목록의 2026-12-15 15:18 뒤 행.
- `docs/work-log.md` 결정 표: D68~D73, A21, A22. 차례를 바꾼 결정은 D68, 공개 배포는 D69, 서버 자리는 D70과 D71, 지하철 위치 따라가기는 D72, 닫는 결정은 D73.
- `docs/requirements.md` "5-1. 앱이 부르는 API" 절: 다섯 API의 주소, 읽는 칸, 한도. 지하철 위치 따라가기는 SR-53.
- `tickets/S2-T1.md` 기록 절: 서명 팀, 설치 명령, 사용자가 iPhone에서 할 조작. `tickets/S2-T2.md`는 탑승 전후 할 일, `tickets/S2-T3.md`는 세 항목의 조작 순서.
- `scratchpad/thisstop/aside.json`, `scratchpad/limits/aside.json`: 이번정거장 조사와 호출 한도 조사의 원문.

## 떠 있는 것

- paseo 세션 넷: 자리 표(`docs/work-log.md` 7행 아래)의 `S2부터` 행. 모두 쉬는 중.
- S1 오케스트레이터 `0e24411a`: 워크스페이스 `wks_e255b30ed1d8fbe2`에 남음. 백그라운드 작업 1개(`tickets/S1-context-orchestrator.md` 15행의 로컬 서버로 보임. 직접 확인하지 않음). 그래서 S2를 열 때 그 워크스페이스를 보관하지 못함.
- 시뮬레이터: 화면 세션이 부팅된 채로 둠.
- 에테르: `ssh oci`로 접속됨. 읽기만 했고 바꾼 것 없음.

## 확인하는 법

- Janus: `tickets/S1-context-orchestrator.md` 20행의 명령. 닫을 때 값은 problems 0, 왜 노드 113, 요구 15.
- 세션이 일하는 중인지: `paseo ls -a -g --json`의 `backgroundWork.count`. `status`가 idle이어도 이 수가 1 이상이면 검사를 돌리는 중.
- 사용자 확인 줄: `grep -nE '^- [0-9]{4}-[0-9]{2}-[0-9]{2}( [0-9]{2}:[0-9]{2})? 사용자 확인\. 사용자 글 "' tickets/S2-T*.md`.
- 웹 글자 확인: `aside repl`에서 `openTab` 뒤 `document.body.innerText`의 `indexOf`. 조사는 `aside exec --json --timeout 9m`을 백그라운드로.
- 에테르: `ssh -o BatchMode=yes -o ConnectTimeout=10 oci '<명령>'`. kubectl이 없으면 `sudo -n k3s kubectl`. 배포는 ArgoCD가 `~/aether-gitops`를 읽음.
- 인증키가 샜는지: `.env`의 값마다 결과 파일에 들었는지 세는 파이썬 한 줄. 값은 출력하지 않음.

## 해 보고 버린 것

- 티켓 상태 칸에 괄호 글 붙이기: Janus가 problems로 잡음. 다섯 값 가운데 하나만.
- 화면 세션이 검사 도는 동안 보내는 중간 글: 알림이 7번 옴. 브리프에 "끝난 뒤 보고 하나"를 적음.
- OCI CLI 로그인: 이 Mac에 없고 필요 없음. `ssh oci`로 됨.
- `7CSDQM2CRV`를 서명 팀으로 봄: 틀림. 인증서 이름 속 개인 식별자. 팀은 `3RR93ZTUZC` 하나.
- 서울 열린데이터광장과 공공데이터포털의 FAQ 쪽: 답이 접혀 있어 `innerText`로 읽히지 않음.
- `도구/harness-tests/measure/tickets.py`: 이 PC에 없음. 세 수는 `규칙/checkin-rules.md` 8-4의 세는 법으로 직접 셈.

## 미해결과 넘긴 것

- 사용자는 S2 내내 외부에 있었음. iPhone 연결, 개발자 모드, 탑승은 돌아온 뒤.
- 사용자는 S2의 앱 화면을 직접 본 적이 없음. 캡처는 오케스트레이터가 일부만 엶(S2-T5 30/54, S2-T6 22/126. D72 반영의 95장은 열지 않음).
- 답을 받지 못한 결정: 설치 방법(케이블 추천, TestFlight는 승인 넷), 탑승을 같은 날 두 번 할지, 사용자가 타는 노선 번호, S2-T3 세 항목을 설치 직후에 할지, 중계 서버의 도메인, 대기 목록의 위치 권한 거절 행.
- Apple로 간 전송 하나: 2026-12-15 15:10 화면 세션의 실제 기기용 빌드가 프로비저닝 프로파일을 받음. 그 뒤로는 시뮬레이터만.
- SR-25의 "휴대폰이 열차 위치를 직접 받음"(D44)은 D69와 어긋남. 요구는 고치지 않음. 중계 서버 일을 열 때 함께 고침.
- 지하철 한도를 푸는 갤러리 심사가 스토어에 올라간 앱만 받는다는 글: Aside 인용이고 직접 열지 못함.
- 지하에서 위치가 오지 않는 동안 앱이 계속 도는지: Apple 문서에서 찾지 못함. 기기 시험에서 봄.
- 디자인과 디자인-지하철 세션은 S2에 맡은 티켓이 없었음. 와이어프레임은 앱보다 뒤에 있음(대기 목록 15:37, 16:14 행).
- paseo 0.21.3과 Aside CLI 2.26.1207.418은 규칙 파일의 기준 버전과 다름. 규칙 파일은 고치지 않음.
- `human/` 현황판은 맞추지 않음. human 자리의 세션은 S2에 없음.
- commit 없음. push와 배포도 없음. 저장소 전체가 untracked.
