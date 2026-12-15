# riding-off 비교의 근거

읽은 사람이 할 수 있어야 하는 일: 타고 가는 중의 알림 끄기 버튼 꼴을 고르기. B의 대가를 알기.

- 다른 축: 알림 끄기 버튼의 크기와 세기만. 자리(아래 버튼 영역), 아이콘 `bell.slash.fill`, 글자 "알림 끄기", 그 위 "앱을 끄면 하차 알림이 오지 않아요"는 같음.
- 유지한 앞 고름: palette A, density B, stepper B, emphasis B, range A, riding-head B(D41), riding-dest B(D43), 아이콘(D38).

## 값

| 항목 | A | B |
|---|---|---|
| 너비 | 화면 너비(좌우 여백 24px) | 글자와 아이콘 너비(119px) |
| 높이 | 65px | 44px(터치 영역 44pt 이상) |
| 바탕 | `--color-surface-2` | 없음 |
| 글자 | `--text-button` 22px 600, `--color-text` | `--text-body` 16px 600, `--color-muted` |
| 아이콘 | `--icon-md` 24px | `--icon-sm` 20px |

## B의 대가

- 끄려고 할 때 바탕이 없어 버튼을 찾는 데 눈이 조금 더 감.
- 글자 버튼 꼴은 디자인 시스템에 아직 없음. B를 고르면 `components.css`에 컴포넌트 1개 추가.

## 추천

- B. 타고 가는 중에서 자주 하는 일은 보기이고 끄기는 한 번. 큰 회색 버튼보다 덜 눈에 띄고 흔들리는 버스에서 잘못 누를 넓이가 줄어듦.
