# 알림과 Live Activity 흐름

읽은 사람이 할 수 있어야 하는 일: 알림 종류마다 배너로 낼지 Live Activity를 바꿀지 찾기. 이미 그린 알림 화면 가운데 고칠 곳 찾기. `flow.md`의 화면 표와 연결 표에 더할 행 옮기기.

- 결정: D59 "추천대로 진행". 알림은 쌓지 않음. 진행 상태는 Live Activity 하나. 알림 배너는 1정류장 전(1역 전)에만. 티켓 S1-T14.
- 크기: HIG Live Activities Specifications(2026-12-15 Aside로 연 문서, `scratchpad/t14/hig-live-activities.txt`). 393x852 화면에서 잠금 화면 371x84~160pt, 펼친 모습 371x84~160pt, 접힌 모습 양쪽 52.33x36.67pt, 가장 작은 모습 36.67~45x36.67pt, 잠금 화면 여백 14pt. 와이어프레임 폰은 390x844라 1pt를 1px로 그림.
- 뒤에서 바꾸기: 뒤에 있는 앱이 서버 push 없이 Live Activity를 바꿈. Live Activity는 최대 8시간, 잠금 화면에는 최대 12시간(`docs/why.md` 84).
- 소리: AlertConfiguration을 붙인 갱신은 화면을 켜고 기본 알림 소리를 냄. 다이나믹 아일랜드는 펼친 모습, 없는 기기는 배너(`docs/why.md` 85). 진동과 집중 모드는 미확인(86).
- 최소 iOS: LiveActivityIntent와 대화형 위젯 17.0, DynamicIsland와 AlertConfiguration 16.1. 앱 target 18.0이라 모두 됨(`docs/why.md` 89).
- 미확인: 잠금된 기기에서 Live Activity의 알림 끄기, 탔어요 버튼이 잠금 해제 없이 동작하는지. 위젯 버튼은 잠금 해제가 필요(`docs/why.md` 87).
- 잠금 화면 Live Activity의 배치: A/B `live-lock`에서 A(세로 꼴. 이름 줄, 남은 수 숫자 줄, 현재 정류장 줄)를 고름(`design-draft/ab/ab.md` 고름(A)).

## 알림 글 규칙

| 종류 | 제목 | 본문 | 버튼 | 쌓이는지 바뀌는지 | 내린 뒤 치우는지 |
|---|---|---|---|---|---|
| 하차 알림(2정류장 전, 2역 전) | 배너 없음 | Live Activity의 숫자만 2로 바뀜 | Live Activity의 알림 끄기 | Live Activity 하나가 바뀜 | Live Activity를 끝냄 |
| 하차 알림(1정류장 전, 1역 전) | 따로 뜨는 배너 없음. Live Activity 알림(AlertConfiguration, D65). 진동 확인 뒤 확정 | Live Activity의 숫자가 1로 바뀜. 화면이 켜지고 기본 알림 소리. 다이나믹 아일랜드는 펼친 모습, 없는 기기는 배너(`docs/why.md` 85) | Live Activity의 알림 끄기 | Live Activity 하나가 바뀜 | 내릴 곳을 지나면 Live Activity를 끝냄 |
| 타는 곳 근처 | 탈 정류장이나 역 이름 | 노선과 방면, 이번·다음 남은 분(D37) | 알림 켜기 | 알림. Live Activity가 생기기 전이라 배너. 같은 정류장에서 다시 보내면 덮어씀 | 알림 켜기를 누르면 지우고 Live Activity를 시작. 정류장을 떠나면 지움 |
| 환승(다음이 버스) | 배너 없음. Live Activity의 이름 줄에 갈아탈 정류장(디지털미디어시티역) | 숫자 자리에 이번 남은 분, 아래 줄에 노선과 방면, 다음 남은 분 | 알림 끄기 | Live Activity 하나가 환승 대기로 바뀜. 버스를 타면 앱이 뒤 구간 타는 중으로 바꿈 | 뒤 구간 내릴 곳을 지나면 끝냄 |
| 환승(다음이 지하철, 탔어요) | 배너 없음. Live Activity의 이름 줄에 갈아탈 역(디지털미디어시티) | 숫자 자리에 이번 남은 분, 아래 줄에 노선과 행선지, 다음 남은 분 | 탔어요 | Live Activity 하나가 환승 대기로 바뀜. 탔어요를 누르면 지하철 구간 타는 중으로 바뀜 | 뒤 구간 내릴 곳을 지나면 끝냄 |
| 다시 묻기(환승 대기 5분 뒤, D48) | 배너 없음. 이름 줄은 환승 대기와 같음 | 숫자 자리에 이번 남은 분, 아래 줄 "공덕 하차 알림이 아직 꺼져 있어요" | 탔어요 | 같은 Live Activity가 바뀜. AlertConfiguration을 붙이면 화면을 켜고 기본 알림 소리를 냄(`docs/why.md` 85). 붙일지는 1정류장 전 방식과 함께 결정 대기 | 탔어요를 누르거나 다시 묻기 뒤 탈 차가 모두 떠나면 환승 대기를 끝냄 |

## 이미 그린 알림 화면을 고친 것(D65 (3))

- `subway-alert`: "공덕 2역 전" 배너 폰을 빼고 1역 전을 Live Activity 알림 한 폰으로(13:26, 현재 역 대흥).
- `transfer-alert`: 왼쪽 폰은 앞 구간 1역 전 Live Activity 알림(13:40, 현재 역 월드컵경기장). 오른쪽 폰은 Live Activity의 환승 대기(470 상암차고지 방면 이번 9분, 다음 15분). 환승 알림 배너의 둘째 줄 "DMC첨단산업센터 하차 알림이 켜졌어요"는 배너와 함께 빠짐.
- `transfer-board`: 배너 둘을 Live Activity의 환승 대기(탔어요)와 다시 묻기로.
- `nearby`(세션 `3647b2a5`의 파일): 어긋나는 곳 없음. Live Activity가 생기기 전의 알림이라 배너 그대로.
- `flow.md`(세션 `3647b2a5`의 파일): 연결 표 62, 63, 66~68행. 고칠 글자는 S1-T14 보고.
- 작업 기록 A10(하차 알림 두 개의 thread를 따로): 하차 알림 배너가 없어져 쓸 곳이 없어짐.

## 화면 표에 더할 행

| 화면 | 파일 |
|---|---|
| Live Activity 잠금 화면(버스) | live-lock/a.html |
| Live Activity 잠금 화면(지하철) | live-lock-subway/a.html |
| 다이나믹 아일랜드 | live-island/a.html |

## 연결 표에 더할 행

| 에서 | 누르는 것 | 으로 |
|---|---|---|
| 타고 가는 중 | 누르지 않음. 화면을 끔 | Live Activity 잠금 화면(버스) |
| 타고 가는 중(지하철) | 누르지 않음. 화면을 끔 | Live Activity 잠금 화면(지하철) |
| 타는 곳 근처 알림 | 알림 켜기 | Live Activity 잠금 화면(버스) |
| Live Activity 잠금 화면(버스) | Live Activity 누름 | 타고 가는 중 |
| Live Activity 잠금 화면(지하철) | Live Activity 누름 | 타고 가는 중(지하철) |
| Live Activity 잠금 화면(버스) | 탔어요 | Live Activity 잠금 화면(지하철) |
| Live Activity 잠금 화면(지하철) | 누르지 않음. 470을 타면 앱이 뒤 구간을 켬 | Live Activity 잠금 화면(버스) |
| 다이나믹 아일랜드 | 누름 | 타고 가는 중 |

## 화면 차례

- `live-lock`(버스, 470 DMC첨단산업센터에서 내림): 타는 중 5정류장 전, 2정류장 전, 1정류장 전(Live Activity 알림), 도착, 환승 대기(버스 → 지하철, 6호선 신내행 이번 5분, 다음 13분, 탔어요), 다시 묻기, 위치를 못 받는 때.
- `live-lock-subway`(6호선 신내행, 망원에서 공덕): 타는 중 5역 전, 2역 전, 1역 전(Live Activity 알림), 도착, 환승 대기(지하철 → 버스, 470 이번 9분, 다음 15분), 열차 정보를 못 받는 때.
- `live-island`: 버스 접힌 모습, 가장 작은 모습, 펼친 모습. 지하철 같은 셋. 이어서 버스 예시의 나머지 상태: 2정류장 전 접힌 모습, 1정류장 전 Live Activity 알림의 펼친 모습, 도착 펼친 모습, 환승 대기 접힌 모습과 펼친 모습, 위치를 못 받는 때 접힌 모습과 펼친 모습.
- `subway-alert`, `transfer-alert`, `transfer-board`: Live Activity 꼴(D65 (3)). `scratchpad/t14/build.py`가 만듦.
- 남은 분과 시각: 환승 대기는 앞 티켓의 응답 값(S1-T11, 13:18과 13:28:53). 다시 묻기의 8분과 잠금 화면 시각은 예시 값.

## 새 글자

| 글자 | 자리 |
|---|---|
| 이번 역에서 내려요 | 지하철 도착 때 숫자 자리(버스 "이번 정류장에서 내려요" A19의 지하철 꼴). 확정(D65 (4)) |
| 위치를 못 받고 있어요 | 버스 Live Activity와 다이나믹 아일랜드 펼친 모습의 현재 정류장 줄 자리. 확정(D65 (4)) |
| 열차 정보를 못 받고 있어요 | 지하철 Live Activity의 현재 역 줄 자리. 확정(D65 (4)) |
| 분 | 환승 대기의 숫자 단위 |
| 다음 13분, 다음 15분 | 환승 대기의 아래 줄(본문 "이번 N분, 다음 N분"을 숫자와 줄로 나눔) |
