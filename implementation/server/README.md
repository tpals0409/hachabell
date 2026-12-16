# 하차벨 중계 서버

읽은 사람이 할 수 있어야 하는 일: Mac에서 서버 띄우기. 에테르에 올리기.

- 기준: `docs/requirements.md` 5-2절(R1~R9). 스택: Go 표준 라이브러리, 바깥 의존성 0개.
- 인증키: 환경 변수 `DATA_GO_KR_KEY_ENCODED`, `SEOUL_OPENAPI_KEY`, `SEOUL_SUBWAY_KEY`. 하나라도 비면 종료 코드 2로 멈춤.
- 받아 두는 초: `TTL_R1`~`TTL_R9` 환경 변수로 덮어씀. 기본값은 5-2절 표.
- 하루 선(SR-56): 단위 `BUS_ROUTES`, `BUS_STATIONS`, `BUS_STOP_NAME`(R6), `BUS_STOP_UID`(R7과 R8을 함께 셈), `BUS_POS`(R9), `SUBWAY_LIST`, `SUBWAY_LIVE`(R4와 R5를 함께 셈)마다 한도 `LIMIT_<단위>`(기본 1,000)의 95%. 시험은 `LINE_<단위>`로 선을 바로 줌. 셈은 한국 시각 0시에 다시 시작. 선에 닿으면 받아 둔 응답을 주고, 없으면 503. 로그는 `"kind":"limit"`.
- 로그: 한 줄에 JSON 하나. `"kind":"upstream"` 한 줄이 원 API 호출 1회. `"kind":"request"`는 앱 요청.
- 응답 머리: `Age`(받은 뒤 지난 초), `X-Cache`(`MISS`, `HIT`, `SHARED`, `STALE`), `Cache-Control`.

## Mac에서 띄우기

프로젝트 폴더에서 실행.

```sh
set -a; . ./.env; set +a
cd implementation/server && ADDR=127.0.0.1:8787 go run .
```

## 검사

```sh
(cd implementation/server && go test ./...)
set -a; . ./.env; set +a; python3 -I implementation/server/tools/compare.py http://127.0.0.1:8787 scratchpad/s3t2
```

`compare.py`는 같은 요청을 원 API와 중계 서버에 보내 응답 칸과 행을 견줌. 어긋나거나 인증키가 보이면 종료 코드 1.

## 에테르에 올리는 순서

에테르의 꼴: aarch64 노드 1대, k3s, ArgoCD가 `tpals0409/aether-gitops`의 `main`을 읽음, 이미지는 ghcr, 인증키는 SealedSecret, 바깥 연결은 cloudflared 터널 `leo-cloudflared`(Cloudflare 터널 "Leo's Build Log" `8f1f38b9-04ea-4e13-b6a9-5d795ee38d96`, 설정은 Cloudflare 쪽에서 관리)와 traefik Ingress.

- 정한 값(`docs/work-log.md` D75, D76, D77): 도메인 `hachabell.leo0409.com`, 이미지 `ghcr.io/tpals0409/hachabell-relay:main-<git sha 40자>`, 패키지 공개 범위 Public, 이미지 빌드와 태그 고침은 GitHub Actions(`.github/workflows/relay.yml`).
- 저장소 이름은 `tpals0409/hachabell`로 둔 가정. 오케스트레이터가 다른 이름으로 만들면 아래의 `-R` 값만 바꿈.
- [사용자]는 사용자가 직접 하는 동작. [에이전트]는 사용자가 올리라고 시킨 뒤 에이전트가 실행하는 동작. 명령은 프로젝트 폴더 기준.

### workflow가 하는 일

- `implementation/server/**`나 `.github/workflows/relay.yml`이 바뀐 push와 pull request에서만 돎.
- check: `go vet`, `go test`. 원 API를 부르지 않고 인증키 없이 돎.
- image(main push만): amd64 러너에서 Go 교차 컴파일로 linux/arm64 이미지를 만들어 `ghcr.io/tpals0409/hachabell-relay:main-<sha>`로 push. `GITHUB_TOKEN`의 `packages: write`.
- deploy(main push만): `aether-gitops`의 `hachabell/base/relay.yaml`에서 `image: ghcr.io/tpals0409/hachabell-relay:main-<40자>` 줄 하나만 고쳐 push. 그 줄이 정확히 1곳이 아니면 실패, 이미 같은 태그면 commit 없이 끝, push 전에 `git fetch`와 `git rebase`.
- `aether-gitops`에 `hachabell/base/relay.yaml`이 없을 때 deploy가 돌면: 고칠 줄 0곳이라 "hachabell/base/relay.yaml not found" 글과 함께 실패. image job의 이미지는 그대로 남음. 아래 차례는 manifest를 먼저 넣어 이 실패가 나지 않게 함. 차례가 어긋나 실패했으면 manifest를 넣은 뒤 `gh run rerun <run id> --failed -R tpals0409/hachabell`.
- `deploy/relay.yaml`의 태그 `main-0000…0000`(0 40자)은 첫 workflow가 진짜 sha로 고칠 자리. ArgoCD 앱을 걸기 전이라 이 태그로 파드가 뜨지 않음.

### 첫 배포(한 번만)

1. [에이전트] Mac: `sh implementation/server/deploy/seal-keys.sh .env implementation/server/deploy/hachabell-api-keys.sealedsecret.yaml`
2. [에이전트] 에테르: `ssh oci 'cd ~/aether-gitops && git fetch origin && git switch -c feat/hachabell-relay origin/main'`
3. [에이전트] 에테르: `ssh oci 'mkdir -p ~/aether-gitops/hachabell/base'`
4. [에이전트] Mac: `scp implementation/server/deploy/{namespace,relay,ingress,kustomization,hachabell-api-keys.sealedsecret}.yaml oci:aether-gitops/hachabell/base/`
5. [에이전트] Mac: `scp implementation/server/deploy/argocd-app.yaml oci:aether-gitops/argocd/hachabell-app.yaml`
6. [에이전트] 에테르: `ssh oci 'cd ~/aether-gitops && git add hachabell argocd/hachabell-app.yaml && git commit -m "feat: add hachabell relay manifests"'`
7. [에이전트] 에테르: `ssh oci 'cd ~/aether-gitops && git -c credential.helper="!gh auth git-credential" push -u origin feat/hachabell-relay'`
8. [에이전트] Mac: `gh pr create -R tpals0409/aether-gitops -H feat/hachabell-relay -B main -t "feat: add hachabell relay manifests" -b "하차벨 중계 서버(hachabell 네임스페이스). ArgoCD 앱은 병합 뒤 따로 걺"`
9. [에이전트] Mac: `gh pr merge -R tpals0409/aether-gitops feat/hachabell-relay --squash`. 지금 ArgoCD 앱(leo-build-log)은 `leos-build-log/base`만 읽어 이 병합으로 뜨는 것 없음.
10. [에이전트] 오케스트레이터 몫: `tpals0409/hachabell` 저장소 만들기, `aether-gitops`에 쓰기 권한 deploy key 넣기, 저장소 secret `AETHER_GITOPS_DEPLOY_KEY`에 그 개인 키 넣기, 첫 commit과 `main` push.
11. [에이전트] Mac: `gh run watch -R tpals0409/hachabell $(gh run list -R tpals0409/hachabell -w relay -L 1 --json databaseId -q '.[0].databaseId')` 결과 check, image, deploy 셋 모두 성공.
12. [에이전트] Mac: `gh api repos/tpals0409/aether-gitops/contents/hachabell/base/relay.yaml -q .content | base64 -d | grep image:` 결과 `main-<첫 push의 sha>`.
13. [사용자] GitHub: https://github.com/users/tpals0409/packages/container/hachabell-relay/settings 의 Danger Zone에서 Change visibility를 Public으로 바꿈.
14. [에이전트] Mac: `T=main-$(gh api repos/tpals0409/hachabell/commits/main -q .sha); curl -s -o /dev/null -w "%{http_code}\n" https://ghcr.io/v2/tpals0409/hachabell-relay/manifests/$T -H "Authorization: Bearer $(curl -s 'https://ghcr.io/token?scope=repository:tpals0409/hachabell-relay:pull' | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')" -H "Accept: application/vnd.oci.image.index.v1+json,application/vnd.docker.distribution.manifest.v2+json,application/vnd.oci.image.manifest.v1+json"` 결과 200(로그인 없이 받아짐)
15. [에이전트] 에테르: `ssh oci 'cd ~/aether-gitops && git switch main && git pull --ff-only && sudo -n k3s kubectl apply -f argocd/hachabell-app.yaml'`
16. [에이전트] 에테르: `ssh oci 'sudo -n k3s kubectl -n hachabell rollout status deploy/relay --timeout=180s'`
17. [에이전트] Mac: `python3 -I implementation/server/deploy/cloudflare-hostname.py` 로 보낼 요청 확인(dry-run). 터널 설정 PUT의 ingress에 `hachabell.leo0409.com` → `http://traefik.kube-system.svc.cluster.local:80` 한 줄이 404 줄 앞에 더해지고 나머지 줄은 그대로인지, DNS POST가 존 `leo0409.com`에 CNAME `hachabell.leo0409.com` → `8f1f38b9-04ea-4e13-b6a9-5d795ee38d96.cfargotunnel.com`(proxied)인지 봄.
18. [에이전트] Mac: `python3 -I implementation/server/deploy/cloudflare-hostname.py --apply`
19. [에이전트] Mac: `curl -s https://hachabell.leo0409.com/healthz` 결과 `{"ok":true}`
20. [에이전트] Mac: `set -a; . ./.env; set +a; python3 -I implementation/server/tools/compare.py https://hachabell.leo0409.com scratchpad/s3t4` 종료 0

### 그 뒤의 배포

- `main`에 `implementation/server/**`를 고쳐 push하면 workflow가 이미지와 `aether-gitops`의 태그를 바꾸고 ArgoCD가 올림. 사람이 할 동작 없음.

- 되돌리기: [에이전트] `ssh oci 'sudo -n k3s kubectl delete -f ~/aether-gitops/argocd/hachabell-app.yaml'`. finalizer가 `hachabell` 네임스페이스의 자원을 함께 지움. Cloudflare는 [에이전트]가 터널 설정에서 그 줄을 빼고 DNS 레코드를 지움.
- 파드는 1개(`replicas: 1`). 받아 둔 응답이 파드 메모리에 있어 파드가 둘이면 원 호출도 둘로 나뉨.
