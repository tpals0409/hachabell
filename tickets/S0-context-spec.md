# S0 context: spec

S0을 닫은 때(2026-12-15 09:55)의 spec 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `docs/why.md` 왜 표: S1에서 먼저 확인할 가능성은 61(백그라운드에서 멈춤), 29와 59(버스 위치 갱신 간격), 26(휴대폰 위치 오차). 이 순서로 추천함.
- `docs/requirements.md` 4절: UR-1~UR-11의 범위가 전부 넣음이지만, 통과 기준과 SR은 UR-2만 깊게 씀.
- `docs/open-values.md` 2, 3: 아직 답이 없음. 걸린 행은 UR-9, UR-7의 "가정:".
- `docs/abstract/problem.json`: 왜 표에 행을 더할 때마다 같은 고침에서 번호를 더함.

## 떠 있는 것

- 없음.

## 확인하는 법

- Janus dump: 최상위에서 `cargo run -q --manifest-path 도구/janus/src-tauri/Cargo.toml --example dump -- "도구/hachabell" > 도구/hachabell/scratchpad/janus-dump.json`. 기대 값은 `problems` 빈 배열, `whyTree.nodes` 수가 묶음 아닌 왜 행 수와 같음, `whyTree.requirements` 수가 UR 행 수와 같음.
- UR 행 수를 셀 때 `^| UR-` 정규식은 `docs/requirements.md` 7절(요구 문장 점검)의 UR-2 행도 같이 셈. 4절 안에서만 셈.
- 잎 점검: 왜 표를 파싱해 상위 칸에 한 번도 나오지 않는 번호를 잎으로 봄. 잎마다 아래를 봄.
  - 사실: 답에 `D<n>`이나 "2026-12-15에 연"이 있어야 함.
  - 가능성: 답에 "틀림:"이 있어야 함.
  - 미확인: 답에 "확인할 곳"이나 "물음"이 있어야 함.
- problem.json 점검: groups를 재귀로 돌며 nodes를 모아, 왜 표 번호와 정확히 한 번씩 맞는지 봄.
- 웹 원문 확인: `aside repl`에서 `openTab(url)`로 열고, try 안에서 `snapshot(t).tree`를 `console.log`하고, finally에서 `closeTab`. stdout은 `scratchpad/`의 파일로 받음.
  - snapshot에 `…[+N chars]`가 붙은 칸은 글자가 잘린 것이라 미확인으로 둠.
  - FAQ처럼 접힌 글은 버튼 ref를 click한 뒤 snapshot을 다시 찍어야 보임.

## 해 보고 버린 것

- Aside exec 답의 인용을 사실로 쓰기: 직접 연 글자가 아니라서 버림. 2, 8번은 다시 열어 고쳤고, 9번의 TAGO 부분은 40번(미확인)으로 옮김.
- repl에서 `fs.writeFileSync`: 이 환경의 `fs`는 promises라 실패함. stdout으로 받음.
- `/tmp`에 임시 파일 쓰기: hook이 막음. 프로젝트의 `scratchpad/`에 씀.
- 한글이 든 긴 grep 정규식: ugrep이 복잡도 오류를 냄. python의 re로 대신함.
- "정류소"를 "정류장"으로 한꺼번에 바꾸기: 조사가 틀어짐(가, 를, 와, 로, 는). 바꾼 뒤 조사를 따로 고침.
- TAGO 연계 현황 쪽에서 지역 이름 읽기: 표에 개수만 보이고 지역 목록은 못 읽음(왜 40).

## 미해결과 넘긴 것

- D18(인증키를 Aside와 1Password로 발급할 수 있는지)은 이 자리에서 다루지 않음.
- 요구 후보 셋은 UR에 넣지 않음: 화면이 꺼진 동안의 알림, 무음 모드, 인증키 보관. 근거는 왜 48, 60, 61, 57. 사용자 결정 대기.
- UR-11의 "가정:": D17의 사용자 글은 다이나믹 아일랜드만 말함. 잠금 화면은 오케스트레이터 지시로 넣음.
- `docs/requirements.md` 출처 표의 네이버 지도 행에 있는 "정류소 목록"은 인용이 아니라 내가 쓴 요약임. "정류장"으로 바꿀지 오케스트레이터의 답을 받지 못함.
- BR-2(3번 누름 이내, A2)는 지금의 단계 수를 확인한 자료가 없음.
- UR-8의 첫 조각은 서울 버스만 다뤘고, 범위는 D22로 넣음이 됨.
- 이 PC의 Aside CLI는 2.26.1207.418이고 `규칙/aside-rules.md`의 기준 버전은 1208.708임. exec 사용법은 같아 규칙은 고치지 않음.
- `scratchpad/janus-dump.json`은 남겨 둠. 같은 폴더의 ds, flow, janus, tree 파일은 이 자리가 만든 것이 아님.
