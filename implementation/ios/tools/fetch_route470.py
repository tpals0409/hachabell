# 실행(프로젝트 폴더에서): python3 -I implementation/ios/tools/fetch_route470.py scratchpad/api
# .env의 DATA_GO_KR_KEY_ENCODED로 서울특별시_노선정보조회에서 470번의 정류장 차례와 좌표를 받아
# 응답 원문(키 없음)을 <폴더>에 저장. 키 값은 출력하지 않음.
import json
import pathlib
import sys
import urllib.request

BASE = "http://ws.bus.go.kr/api/rest/busRouteInfo"


def read_key():
    for line in pathlib.Path(".env").read_text().splitlines():
        if line.startswith("DATA_GO_KR_KEY_ENCODED="):
            return line.split("=", 1)[1].strip().strip('"')
    sys.exit("DATA_GO_KR_KEY_ENCODED가 .env에 없음")


def get(op, query, key):
    url = f"{BASE}/{op}?serviceKey={key}&{query}&resultType=json"
    with urllib.request.urlopen(url, timeout=20) as r:
        return json.loads(r.read().decode("utf-8"))


def main():
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    key = read_key()
    routes = get("getBusRouteList", "strSrch=470", key)
    (out / "getBusRouteList_470.json").write_text(json.dumps(routes, ensure_ascii=False, indent=1))
    items = routes["msgBody"]["itemList"]
    route = next(i for i in items if i["busRouteNm"] == "470")
    stations = get("getStaionByRoute", f"busRouteId={route['busRouteId']}", key)
    (out / "getStaionByRoute_470.json").write_text(json.dumps(stations, ensure_ascii=False, indent=1))
    print(route["busRouteId"], route["stStationNm"], "→", route["edStationNm"], len(stations["msgBody"]["itemList"]), "정류장")


main()
