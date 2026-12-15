import XCTest
@testable import Hachabell

final class BusAPITests: XCTestCase {
    private func station(_ name: String, _ ars: String, _ dir: String, _ x: String = "126.9", _ y: String = "37.5") -> BusAPI.StationItem {
        .init(stationNm: name, arsId: ars, direction: dir, gpsX: x, gpsY: y)
    }

    func testDirectionRunsEndAtTurnaroundAndSkipVirtualStops() {
        let items = [
            station("기점", "1", "종점"), station("가", "2", "종점"), station("회차", "3", "종점"),
            station("종점", "4", "기점"), station("나(가상)", " ", "기점"), station("다", "5", "기점"),
        ]
        XCTAssertEqual(BusAPI.stops(from: items, direction: 0).map(\.name), ["기점", "가", "회차", "종점"])
        XCTAssertEqual(BusAPI.stops(from: items, direction: 1).map(\.name), ["종점", "다"])
        XCTAssertEqual(BusAPI.stops(from: items, direction: 2).map(\.name), [])
        XCTAssertEqual(BusAPI.stops(from: items, direction: 0).first?.coordinate.latitude, 37.5)
    }

    func testRouteRowsPutExactNumberFirstWithTwoDirections() {
        let items = [
            BusAPI.RouteItem(busRouteId: "9", busRouteNm: "급행470", stStationNm: "상암차고지", edStationNm: "서울시청"),
            BusAPI.RouteItem(busRouteId: "1", busRouteNm: "470", stStationNm: "상암차고지", edStationNm: "안골마을"),
            BusAPI.RouteItem(busRouteId: "5", busRouteNm: "순환", stStationNm: "같은곳", edStationNm: "같은곳"),
        ]
        let rows = BusAPI.routes(from: items, query: "470")
        XCTAssertEqual(rows.map { "\($0.number) \($0.towards) \($0.direction)" },
                       ["470 안골마을 0", "470 상암차고지 1", "급행470 서울시청 0", "급행470 상암차고지 1", "순환 같은곳 0"])
    }

    func testErrorHeaderIsFailure() throws {
        let body = #"{"msgHeader":{"headerCd":"7","headerMsg":"인증 실패"},"msgBody":{"itemList":null}}"#
        let decoded = try JSONDecoder().decode(BusAPI.Body<BusAPI.RouteItem>.self, from: Data(body.utf8))
        XCTAssertEqual(decoded.msgHeader.headerCd, "7")
    }

    // 2026-12-15에 받은 470 응답으로 안골마을 방면이 고정 데이터(Route470)와 같은지. 응답 파일 경로는 환경 변수로 줌.
    func test470ResponseMatchesFixedData() throws {
        guard let path = ProcessInfo.processInfo.environment["HACHABELL_STATIONS_470"] else {
            throw XCTSkip("HACHABELL_STATIONS_470 없음")
        }
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let items = try JSONDecoder().decode(BusAPI.Body<BusAPI.StationItem>.self, from: data).msgBody?.itemList ?? []
        let stops = BusAPI.stops(from: items, direction: 0)
        XCTAssertEqual(stops.map(\.name), Route470.stops.map(\.name))
        for (a, b) in zip(stops, Route470.stops) {
            XCTAssertEqual(a.coordinate.latitude, b.coordinate.latitude, accuracy: 1e-6, a.name)
            XCTAssertEqual(a.coordinate.longitude, b.coordinate.longitude, accuracy: 1e-6, a.name)
        }
    }
}
