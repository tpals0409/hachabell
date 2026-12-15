#!/bin/sh
# 인증키 셋을 에테르의 sealed-secrets 공개 인증서로 잠가 hachabell-api-keys.sealedsecret.yaml로 씀. 키 값은 출력하지 않음.
# 실행: 프로젝트 폴더에서 `sh implementation/server/deploy/seal-keys.sh .env implementation/server/deploy/hachabell-api-keys.sealedsecret.yaml`
set -eu
env_file=$1
out=$2
cert=$(mktemp)
trap 'rm -f "$cert"' EXIT
ssh -o BatchMode=yes oci 'sudo -n k3s kubectl get secret -n kube-system -l sealedsecrets.bitnami.com/sealed-secrets-key=active -o jsonpath="{.items[0].data.tls\.crt}"' | base64 -d > "$cert"
set -a
. "$env_file"
set +a
for name in DATA_GO_KR_KEY_ENCODED SEOUL_OPENAPI_KEY SEOUL_SUBWAY_KEY; do
  eval "v=\${$name:-}"
  [ -n "$v" ] || { echo "${env_file}에 ${name} 값이 없음" >&2; exit 2; }
done
python3 -I -c '
import json, os
names = ["DATA_GO_KR_KEY_ENCODED", "SEOUL_OPENAPI_KEY", "SEOUL_SUBWAY_KEY"]
print(json.dumps({"apiVersion": "v1", "kind": "Secret",
  "metadata": {"name": "hachabell-api-keys", "namespace": "hachabell"},
  "stringData": {n: os.environ[n] for n in names}}))
' | kubeseal --cert "$cert" --controller-namespace kube-system --format yaml > "$out"
echo "wrote $out"
