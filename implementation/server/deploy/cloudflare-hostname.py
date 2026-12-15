"""터널 leo-cloudflared에 하차벨 hostname을 더하고 DNS CNAME을 만듦. 기본은 --dry-run, --apply를 줄 때만 바꿈.

실행: `python3 -I implementation/server/deploy/cloudflare-hostname.py` (확인만), `... --apply` (바꿈).
터널 설정 고침은 설정 전체를 갈아 끼우므로 지금 설정을 읽어 그 위에 한 줄만 더함. 이미 있으면 더하지 않음.
"""
import json
import os
import subprocess
import sys

TUNNEL = "8f1f38b9-04ea-4e13-b6a9-5d795ee38d96"  # "Leo's Build Log". 에테르 leo-cloudflared 로그의 tunnelID
HOST = "hachabell.leo0409.com"  # docs/work-log.md D76
ZONE = "leo0409.com"
SERVICE = "http://traefik.kube-system.svc.cluster.local:80"  # 터널의 argocd hostname 줄과 같은 대상. 하차벨 Ingress도 traefik
CF = ["/opt/homebrew/bin/node", "/opt/homebrew/lib/node_modules/cf/bin/cf"]
# 이 Mac의 node가 llhttp 9.4를 못 찾아 그 폴더를 알려 줌. 시스템은 바꾸지 않음.
ENV = dict(os.environ, DYLD_FALLBACK_LIBRARY_PATH="/opt/homebrew/Cellar/llhttp/9.4.3/lib")

apply = "--apply" in sys.argv[1:]
mode = [] if apply else ["--dry-run"]


def cf(*args):
    out = subprocess.run(CF + list(args), env=ENV, capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit(f"cf {' '.join(args[:3])} 실패: {out.stderr.strip()[:500]}")
    return out.stdout


config = json.loads(cf("tunnels", "config", "get", TUNNEL))["config"]
ingress = config["ingress"]
if any(r.get("hostname") == HOST for r in ingress):
    print(f"터널: {HOST} 줄이 이미 있음. 고치지 않음")
else:
    if "hostname" in ingress[-1]:
        sys.exit("터널: 마지막 줄이 전체 받기(hostname 없음)가 아님. 고치지 않고 멈춤")
    config["ingress"] = ingress[:-1] + [{"hostname": HOST, "service": SERVICE}] + ingress[-1:]
    print("터널 설정 고침" + (" (실행)" if apply else " (dry-run)"))
    print(cf("tunnels", "config", "update", TUNNEL, "--body", json.dumps({"config": config}), *mode))

zone_id = next((z["id"] for z in json.loads(cf("zones", "list")) if z["name"] == ZONE), None)
if not zone_id:
    sys.exit(f"DNS: 존 {ZONE}을 찾지 못함")
records = json.loads(cf("dns", "records", "list", "-z", zone_id, "--name", HOST))
if records:
    print(f"DNS: {HOST} 레코드가 이미 있음({records[0].get('type')} {records[0].get('content')}). 만들지 않음")
else:
    body = {"type": "CNAME", "name": HOST, "content": f"{TUNNEL}.cfargotunnel.com", "proxied": True, "ttl": 1}
    print("DNS 레코드 만들기" + (" (실행)" if apply else " (dry-run)"))
    print(cf("dns", "records", "create", "-z", zone_id, "--body", json.dumps(body), *mode))
