# S0 context: human

S0을 닫은 때(2026-12-15 09:55)의 human 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `human/index.html`: 지금 현황판. 다음 고침의 출발점.
- `human/history.html`: D1~D22, A1~A7을 옮긴 표. 다음 결정은 맨 아래 행에 이어서 씀.
- `규칙/human-rules.md` 4번: 세 칸과 근거 펼침의 세 줄 기준.
- `tickets/plan.md` 마일스톤 표와 S1 계획 줄: 현황판 요약 줄의 원문.

## 떠 있는 것

- 없음. 확인용 서버(`도구`를 8766으로 띄움)는 확인마다 켜고 끔.
- 웹 첫 화면 서버(8765)는 2026-12-15 09:55 무렵 꺼져 있음. 이 자리가 8765를 켜는 명령은 권한 검사에서 거절됨. 켜는 쪽은 사용자나 오케스트레이터.

## 확인하는 법

- 모양 검사: `python3 /Users/kimsemin/harness/도구/human-style/check.py /Users/kimsemin/harness/도구/hachabell/human`. 기준 "2개 중 2개 통과".
- 글쓰기 검사: `echo '{"tool_name":"Write","tool_input":{"file_path":"<html 절대 경로>"}}' | python3 /Users/kimsemin/harness/.claude/hooks/check_writing.py`. Bash로 고친 파일은 hook이 돌지 않아 직접 실행. 기준 exit 0.
- 링크 확인: `cd /Users/kimsemin/harness/도구 && python3 -m http.server 8766 --bind 127.0.0.1`을 백그라운드로 띄움. `도구/human-style/human.css`가 하차벨 폴더 밖이라 8765로는 CSS가 안 열림.
- 그 뒤 `aside repl --agent claude-code --title ...`로 두 페이지의 `a[href]`를 탭으로 하나씩 열어 제목과 본문 길이 출력. 폭 1440, 높이 900 캡처 1장 열어 봄. `.summary`의 아래 끝이 900 안인지 측정.
- 임시 파일은 `human/scratchpad/`에 쓰고 끝나면 파일을 지운 뒤 `rmdir`. 작업 폴더가 scratchpad일 때 `rm -rf`는 안전 검사가 막음.
- 끄기: `pkill -f "http.server 8766 --bind"`. 8765는 건드리지 않음.

## 해 보고 버린 것

- `/tmp`에 임시 파일 쓰기: hook이 거절. `human/scratchpad/`로 바꿈.
- `fetch()`로 링크 상태 보기: 다른 포트(8765) 주소는 본문 확인이 안 되어 탭으로 여는 방법으로 바꿈.
- 확인용으로 8765 켜기: 권한 검사가 거절.
- 회사 이름(토스, 카카오버스)을 현황판 본문에 쓰기: `규칙/writing-rules.md` 2번 용어 항목에 걸려 "널리 쓰는 금융 앱", "다른 버스 앱"으로 바꿈. 원문은 `docs/work-log.md` A4~A6.
- 티켓 근거에 사용자 확인 줄을 따로 더하기: 펼침이 네 줄이 되어 상태 줄 끝에 붙임.

## 미해결과 넘긴 것

- 웹 첫 화면 링크가 서버가 꺼져 열리지 않음. 켜진 뒤 그 링크만 다시 열어 보기.
- 티켓 6개는 상태 칸이 미확인 제출이라 배지는 "확인 필요". 사용자 확인으로 닫힌 것은 요약 줄과 근거에만 적음. 배지 표시를 바꿀지는 오케스트레이터 판단.
- Aside CLI 판이 2.26.1207.418로 `규칙/aside-rules.md` 기준 판(2.26.1208.708)과 다름. 오케스트레이터에게 보고만 함.
- S1을 열면 지난 스프린트 0의 티켓 줄을 접을지(Janus 현황판처럼 닫힌 스프린트는 `<details>` 한 줄) 정해야 함.
