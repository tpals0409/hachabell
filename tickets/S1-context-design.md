# S1 context: design

S1을 닫은 때(2026-12-15 14:58)의 design 작업 기억. 대화에만 있던 것만 기재. 다른 파일에 있는 값은 경로와 행만.

## 읽을 파일

- `scratchpad/t9/make_wireframes.py`: 버스 와이어프레임 생성기. `design-draft/wireframe/` 버스 화면 HTML은 손으로 고치지 않고 이 파일을 고쳐 다시 만듦.
- `scratchpad/t15/make_widgets.py`: widget-home, widget-lock, widget-gallery와 `design-draft/ab/widget-small/` 생성기. `make_wireframes.py`를 `files = {}` 줄까지 exec 해서 CSS, FRAME, P, ic, page, phone, noti를 빌림.
- `scratchpad/t15/make_home_route.py`, `make_nearby_routes.py`, `make_riding_unknown.py`: 고름이 끝난 A/B 생성기. 같은 축을 다시 올릴 때 출발점.
- `scratchpad/t15/hig.md`: HIG Widgets 크기와 여백 값. 원문은 `scratchpad/t15/hig-widgets.txt`.
- `design-draft/ab/ab.md`: 쓰기 직전에 다시 읽고 한 행만 더함. 사용자는 Janus에서 고르고 상태 칸이 바뀜.
- `tickets/S1-T15.md` "sprint-close 대조" 절: 남는 항목 표.

## 떠 있는 것

- 로컬 서버: 프로젝트 폴더에서 `python3 -m http.server 8765 --bind 127.0.0.1`(pid 7295, 오케스트레이터가 다시 띄움). 끄기는 `kill 7295`.
- Aside 세션은 탭을 열고 닫기만 해서 떠 있는 탭 없음.

## 확인하는 법

- Janus(최상위에서): `cargo run -q --manifest-path 도구/janus/src-tauri/Cargo.toml --example dump -- [--flow|--ab|--design-system] "도구/hachabell"`. 출력 앞에 머리글이 있어 `s[s.find('{'):]`부터 JSON으로 읽음. `--design-system`은 url만 내고 problems 칸이 없음. S1을 닫을 때 `--flow` 24, 39, 0. `--ab` 0, 0. 전체 0.
- Aside 캡처: `aside repl --agent claude-code --title "..." "const t=await openTab(URL+'?v='+Date.now()); await t.setViewportSize({width:1600,height:2000}); await sleep(800); console.log('SHOT:n:'+Buffer.from(await t.screenshot({type:'jpeg',quality:55})).toString('base64')); await closeTab(t);" > out`. 그 뒤 `grep -a '^SHOT:n:' out | sed 's/^SHOT:n://' | base64 -d > n.jpg`. `?v=`가 없으면 옛 CSS를 씀.
- 위젯 크기: Aside `t.evaluate`로 `.w`, `.lw > *`의 getBoundingClientRect를 잼. 기준은 폰 390x844에서 작은 158x158, 중간 338x158, 원형 72x72, 네모 160x72, 글 11pt 이상.
- SF Symbols의 iOS 버전: `/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist`를 plistlib으로 읽어 `symbols[이름]`의 해를 `year_to_release`의 iOS로 바꿈.
- 와이어프레임에 쓴 아이콘 목록: `grep -ohE 'data-sf="[^"]+"' design-draft/wireframe/*/a.html | sort | uniq -c`.

## 해 보고 버린 것

- Aside REPL에서 `require`와 파일 쓰기: 쓰지 못하고 세션 폴더 밖 쓰기도 막힘. base64를 stdout으로 냄.
- `screenshot`의 `clip` y 오프셋: 먹지 않아 전체 화면을 찍음.
- `fullPage: true`: 폰이 여러 줄인 페이지(widget-home, live-*)는 이어 붙이기가 겹치고 잘림. 창 높이를 키워 한 번에 찍음.
- base64가 섞인 출력에 짧은 낱말 grep('DS' 등): base64 안에서 걸려 출력이 커짐. `^SHOT:이름:`으로만 grep.
- zsh에서 `L="a b c"; for n in $L`: 단어로 나뉘지 않음. 배열 `L=(a b c)`을 씀.
- 임시 파일을 `/tmp`에 쓰기: 훅이 막음. `scratchpad/`에 씀.

## 미해결과 넘긴 것

- 남는 항목(실제 iPhone, API 자료): `tickets/S1-T7.md`, `S1-T9.md`, `S1-T15.md` 각 "sprint-close 대조" 절. D67(1)로 `tickets/plan.md` 대기 목록에 넘어감.
- 어긋남 후보 셋을 오케스트레이터에게 보냈고 답을 받지 않음. (1) `transfer-home`(세션 `0435c3d8` 담당)의 즐겨찾기 줄에 구간이 다 나와 home-route B("내릴 곳만")와 다름. (2) `widget-gallery` 설명 글이 D40에 걸릴 수 있음. HIG 자리라 남겨 둠. (3) D50 뒤로 `directions` 첫째 폰(도착지 넣기)으로 들어오는 연결이 `flow.md`에 없음.
- D62 뒤 타는 곳 근처 알림에 집과 회사 가운데 어느 즐겨찾기의 알림인지 보이는 글자가 없음. 오케스트레이터에게 알렸고 결정 없음.
- `design-draft/design-system/components.css`의 `.foot .note` 규칙은 D63 뒤로 쓰는 곳이 없는데 남아 있음(고칠 파일 밖이라 그대로).
