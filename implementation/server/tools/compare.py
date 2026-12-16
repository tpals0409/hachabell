"""중계 서버 응답과 원 API 응답을 같은 요청으로 받아 견줌.

실행: .env를 환경에 읽어 둔 채 `python3 -I implementation/server/tools/compare.py <중계 주소> <응답을 둘 폴더>`.
예: `set -a; . ./.env; set +a; python3 -I implementation/server/tools/compare.py http://127.0.0.1:8787 scratchpad/s3t2`
인증키 값은 출력하지 않음. 원 응답 파일은 키를 <KEY>로 바꿔 저장.
"""
import json
import os
import sys
import urllib.parse
import urllib.request

relay, out = sys.argv[1].rstrip("/"), sys.argv[2]
bus_key = os.environ["DATA_GO_KR_KEY_ENCODED"]
list_key = os.environ["SEOUL_OPENAPI_KEY"]
live_key = os.environ["SEOUL_SUBWAY_KEY"]
keys = [k for k in (bus_key, list_key, live_key, urllib.parse.unquote(bus_key), os.environ.get("DATA_GO_KR_KEY", "")) if k]
q = urllib.parse.quote

# docs/requirements.md 5-2절 표의 "응답 칸(서버가 남길 칸)". 마지막 칸이 None이면 그 칸들과 행 차례를 견줌, "set"이면 행 집합.
# None은 행 전체가 아니라 그 칸만 견줌. 하루 받아 두는 R1, R2에서 원 API가 날마다 바꾸는 칸(firstBusTm의 날짜, sectSpd)이 어긋나 종료 1이 됨(2026-12-16).
R1 = ["busRouteId", "busRouteNm", "stStationNm", "edStationNm", "routeType"]
STN = ["STATION_CD", "STATION_NM", "LINE_NUM", "FR_CODE"]
cases = [
    *[(f"1_routes_{n}", f"/v1/bus/routes?number={q(n)}",
       f"http://ws.bus.go.kr/api/rest/busRouteInfo/getBusRouteList?serviceKey={bus_key}&strSrch={q(n)}&resultType=json",
       lambda b: b["msgBody"]["itemList"] or [], R1, None) for n in ("470", "7016", "273", "6512", "N", "1", "마포", "강서", "0")],
    ("3_subway_name", f"/v1/subway/stations?name={q('공덕')}&line=%20",
     f"http://openapi.seoul.go.kr:8088/{list_key}/json/SearchSTNBySubwayLineInfo/1/1000/%20/{q('공덕')}/%20",
     lambda b: [r for r in b["SearchSTNBySubwayLineInfo"]["row"] if r["LINE_NUM"] in [f"0{i}호선" for i in range(1, 10)]], STN, "set"),
    ("2_stations", "/v1/bus/stations?routeId=100100073",
     f"http://ws.bus.go.kr/api/rest/busRouteInfo/getStaionByRoute?serviceKey={bus_key}&busRouteId=100100073&resultType=json",
     lambda b: b["msgBody"]["itemList"], ["seq", "stationNm", "arsId", "station", "gpsX", "gpsY", "direction", "transYn"], None),
    ("3_subway_stations", f"/v1/subway/stations?line={q('06호선')}",
     f"http://openapi.seoul.go.kr:8088/{list_key}/json/SearchSTNBySubwayLineInfo/1/1000/%20/%20/{q('06호선')}",
     lambda b: b["SearchSTNBySubwayLineInfo"]["row"], STN, None),
    ("4_positions", f"/v1/subway/positions?line={q('6호선')}",
     f"http://swopenAPI.seoul.go.kr/api/subway/{live_key}/json/realtimePosition/0/300/{q('6호선')}",
     lambda b: b["realtimePositionList"], ["trainNo", "statnId", "statnNm", "updnLine", "trainSttus", "statnTnm", "recptnDt"], "trainNo"),
    *[(f"5_arrivals_{plain}", f"/v1/subway/arrivals?station={q(plain)}",
       f"http://swopenAPI.seoul.go.kr/api/subway/{live_key}/json/realtimeStationArrival/0/40/{q(full)}",
       lambda b: b.get("realtimeArrivalList") or [], ["subwayId", "updnLine", "btrainNo", "barvlDt", "arvlCd", "arvlMsg2", "arvlMsg3", "trainLineNm", "recptnDt", "bstatnNm", "ordkey"], "btrainNo")
      for plain, full in (("대흥", "대흥(서강대앞)"), ("군자", "군자(능동)"), ("상도", "상도(중앙대앞)"), ("공덕", "공덕"), ("디지털미디어시티", "디지털미디어시티"))],
]


def get(url):
    with urllib.request.urlopen(url, timeout=15) as r:
        return r.status, dict(r.headers), r.read()


def hide(b):
    s = b.decode("utf-8")
    for k in keys:
        s = s.replace(k, "<KEY>")
    return s


failed = 0
for name, path, origin, items_of, fields, live_id in cases:
    rs, rh, rb = get(relay + path)
    os_, _, ob = get(origin)
    open(f"{out}/{name}_relay.json", "w").write(hide(rb))
    open(f"{out}/{name}_origin.json", "w").write(hide(ob))
    r_items, o_items = items_of(json.loads(rb)), items_of(json.loads(ob))
    lacking = sorted({f for it in r_items for f in fields if f not in it})
    if live_id == "set":
        same = sorted(map(json.dumps, r_items)) == sorted(map(json.dumps, o_items))
        how = f"행 집합 같음={same}"
    elif live_id:
        same = sorted(i[live_id] for i in r_items) == sorted(i[live_id] for i in o_items)
        how = f"{live_id} 목록 같음={same}"
    else:
        same = [{f: i.get(f) for f in fields} for i in r_items] == [{f: i.get(f) for f in fields} for i in o_items]
        how = f"남길 칸과 차례 같음={same}"
    ok = rs == 200 and len(r_items) > 0 and not lacking and "Age" in rh and (same or live_id not in (None, "set"))
    failed += 0 if ok else 1
    print(f"{name}: 중계 {rs} {len(r_items)}행 X-Cache={rh.get('X-Cache')} Age={rh.get('Age')} / 원 {os_} {len(o_items)}행 / 빠진 칸 {lacking or '없음'} / {how}")

leaks = sum(open(f"{out}/{n}_{s}.json").read().count(k) for n, *_ in cases for s in ("relay", "origin") for k in keys)
print(f"응답 파일 속 인증키 값 수: {leaks}")
sys.exit(1 if failed or leaks else 0)
