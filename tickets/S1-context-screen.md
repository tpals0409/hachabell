# S1 context: screen

S1을 닫은 때(2026-12-15 14:58)의 screen 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `tickets/S1-T4.md`: 다음 스프린트의 첫 티켓(실제 탑승). 준비 상황은 기록 절.
- `tickets/S1-T3.md` "미확인 해소" 절과 마지막 줄들: 남은 것(SR-16, SR-18, UR-2 실제 탑승).
- `tickets/S1-T12.md`: 지금 앱 화면의 마지막 모양과 고침(A19, D63).
- `implementation/ios/HachabellUITests/FlowUITests.swift`: 재생 구간, 알림 창 구간, 캡처 이름이 모두 여기.
- `scratchpad/run-ui.sh`: UI 테스트 하나를 돌리는 스크립트.

## 떠 있는 것

- 시뮬레이터 iPhone 17(iOS 26.5) `243F64CD-D729-49E8-AAFC-B654AF583F35`가 부팅된 채 둠. 끄기: `xcrun simctl shutdown 243F64CD-D729-49E8-AAFC-B654AF583F35`.
- 서버, 포트, 백그라운드 프로세스 없음.

## 확인하는 법

- 작업 폴더 `implementation/ios`. 단위: `xcodebuild -project Hachabell.xcodeproj -scheme Hachabell -destination "id=<시뮬레이터 id>" -derivedDataPath ../../scratchpad/dd test -only-testing:HachabellTests` → 11개 통과(NotificationReplaceTests는 알림 권한이 있어야 돌고 없으면 건너뜀).
- UI 하나: 프로젝트 폴더에서 `sh scratchpad/run-ui.sh <테스트 이름> <절대 경로 캡처 폴더>`. 상대 경로를 주면 `implementation/ios/` 아래에 써짐.
- testPromptsOnlyOnce는 앱을 지우지 않고 testLockedScreen 바로 뒤에 같은 xcodebuild로 돌림(`-only-testing` 둘). run-ui.sh는 앞에서 앱을 지워서 혼자 돌리면 실패.
- 기준 값: 처음 보인 자리 "2정류장 뒤 내려요" 46, "다음 정류장에서 내려요" 56. 잠금 화면 수 [1, 1]. 다른 앱 앞 배너 1, 1. 내릴 정류장 줄 접근성 요소 수 1(아래 끝, 위 끝, 도착). 결과는 캡처 폴더의 `<테스트>.txt`.
- 캡처는 3배(1pt = 3px). `uv run --with pillow`로 잼. 상태 막대 겹침은 y 150~177px 띠의 흰색 아닌 점 수(다이나믹 아일랜드가 찍히면 0이 아님, 열어 볼 것).
- 많은 캡처는 PIL로 묶음 그림(sheet)을 만들어 열어 봄.
- 틀린 코드 검사: 원본을 `scratchpad/mut-*/`에 복사, 한 줄 바꿔 돌림, 복사본으로 되돌린 뒤 `cmp`. 저장소에 commit이 없어 `git diff`로 되돌림을 볼 수 없음.

## 해 보고 버린 것

- `rm`, `rmdir`: 오케스트레이터가 승인하지 않음. 새 폴더 이름으로 다시 돌리고 남은 것은 `mv`.
- 알림 센터를 열어 알림 수 세기(다른 앱 앞): 접힌 알림이 접근성 트리에 없어 [0,1]. 배너가 나타난 횟수로 셈.
- 잠금 화면 알림 묶음 펼치기: 눌러도 안 펼쳐짐. 알림마다 threadIdentifier를 달리 함.
- 시뮬레이터 권한 창의 정확한 위치 끄기: 창에 그 칸이 없음. 설정 앱 > 앱 > 하차벨 > 위치에서 끔.
- Apple 문서 HTML 페이지: JS로 그려 읽히지 않음. `https://developer.apple.com/tutorials/data/documentation/<경로>.json`을 curl.
- 정류장 고르기의 맨 아래 줄을 이름으로 찾기: LazyVStack이라 없음. 첫 누를 수 있는 줄을 씀.

## 미해결과 넘긴 것

- XCTest 기본 끼어들기 처리가 위치 권한 창의 "허용 안 함"을 먼저 누르는 때가 가끔 있음(검사 쪽 흔들림). 실패하면 다시 돌림. 고치려면 `addUIInterruptionMonitor`로 "허용"을 누르게 하는 것이 후보(해 보지 않음).
- Xcode 27.3에 Simulator.app이 없음. 사용자가 시뮬레이터 창을 보는 길(DeviceHub.app 또는 Xcode 실행)은 미확인.
- 고정된 내릴 정류장 줄은 목록 위 복사본. 목록이 바뀌는 화면(검색, 지하철 두 구간)에 옮길 때 접근성 숨김 조건(`isGoalPinned`)도 함께.
- 앱은 탑승 기록을 남기지 않음. S1-T4에서 알림 자리를 앱이 적게 할지는 오케스트레이터에게 물을 질문.
