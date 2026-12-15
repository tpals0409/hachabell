# 실행(프로젝트 폴더에서): python3 -I implementation/ios/tools/make_route470_swift.py scratchpad/api/getStaionByRoute_470.json
# fetch_route470.py가 저장한 응답 원문에서 안골마을 방면(상암차고지 출발 첫 정류장부터 안골마을까지)을 골라
# implementation/ios/Hachabell/Route470.swift를 다시 씀.
import json
import pathlib
import sys

items = json.loads(pathlib.Path(sys.argv[1]).read_text())["msgBody"]["itemList"]
items.sort(key=lambda i: int(i["seq"]))
end = next(int(i["seq"]) for i in items if i["stationNm"] == "안골마을")
leg = [i for i in items if int(i["seq"]) <= end]

lines = [
    "// 생성된 파일. implementation/ios/tools/make_route470_swift.py로 다시 만듦.",
    "// 서울 간선 470(busRouteId 100100073) 안골마을 방면 정류장 차례와 좌표.",
    "// 출처: 서울특별시_노선정보조회 getStaionByRoute, 2026-12-15 받음. 한 방향만 다룸(작업 기록 결정 A3).",
    "import CoreLocation",
    "",
    "struct Stop {",
    "    let name: String",
    "    let arsId: String",
    "    let coordinate: CLLocationCoordinate2D",
    "}",
    "",
    "enum Route470 {",
    '    static let number = "470"',
    "    static let stops: [Stop] = [",
]
for i in leg:
    lines.append(
        f'        Stop(name: "{i["stationNm"]}", arsId: "{i["arsId"]}", '
        f'coordinate: .init(latitude: {i["gpsY"]}, longitude: {i["gpsX"]})),'
    )
lines += ["    ]", "}", ""]
out = pathlib.Path(__file__).resolve().parent.parent / "Hachabell" / "Route470.swift"
out.write_text("\n".join(lines))
print(out.name, len(leg), "정류장")
