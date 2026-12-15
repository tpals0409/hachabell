import CoreLocation
import XCTest
@testable import Hachabell

@MainActor
final class SubwayTests: XCTestCase {
    private func line(_ name: String, _ codes: [String]) -> SubwayLine {
        SubwayLine(line: name, stations: codes.map { SubwayStation(name: "역\($0)", line: name, code: $0) })
    }

    func testSequencesFollowCodesAndBranches() {
        let two = line("02호선", ["212", "211", "211-2", "211-1", "210", "234", "234-1"])
        XCTAssertEqual(two.sequence(containing: "211").map(\.code), ["210", "211", "212", "234"])
        XCTAssertEqual(two.sequence(containing: "211-2").map(\.code), ["211", "211-1", "211-2"])
        let five = line("05호선", ["549", "548", "P550", "P549"])
        XCTAssertEqual(five.sequence(containing: "P550").map(\.code), ["548", "P549", "P550"])
        XCTAssertEqual(five.sequence(containing: "548").map(\.code), ["548", "549"])
    }

    func testStatnIdAndDirection() {
        let six = line("06호선", [])
        XCTAssertEqual(six.subwayId, "1006")
        XCTAssertEqual(six.statnId("626"), "1006000626")
        XCTAssertEqual(line("02호선", []).statnId("234-3"), "1002002343")
        XCTAssertEqual(line("05호선", []).statnId("P549"), "1005080549")
        XCTAssertEqual(line("01호선", []).statnId("P157-1"), "1001801571")
        XCTAssertEqual(six.direction(increasing: true), "1")
        XCTAssertEqual(line("02호선", []).direction(increasing: true), "0")
        XCTAssertEqual(SubwayAPI.updn("하행"), "1")
        XCTAssertEqual(SubwayAPI.updn("내선"), "0")
        XCTAssertEqual(SubwayAPI.plainName("대흥(서강대앞)"), "대흥")
        XCTAssertEqual(SubwayAPI.lineName("06호선"), "6호선")
    }

    func testTrainOptionsDepartedThenTwoComing() {
        func item(_ no: String, _ cd: String, _ key: String, _ sec: String) -> SubwayAPI.ArrivalItem {
            .init(subwayId: "1006", updnLine: "하행", btrainNo: no, bstatnNm: "신내", barvlDt: sec, arvlCd: cd, ordkey: key)
        }
        let options = SubwayAPI.options(from: [item("1", "99", "11003", "300"), item("2", "2", "10000", "0"),
                                               item("3", "99", "12008", "780"), item("4", "99", "13010", "1200")])
        XCTAssertEqual(options.map(\.trainNo), ["2", "1", "3"])
        XCTAssertEqual(options.map(\.departed), [true, false, false])
    }

    private func subwayRide() -> (Ride, () -> [String], () -> [String]) {
        let names = ["디지털미디어시티", "월드컵경기장", "마포구청", "망원", "합정", "상수", "광흥창", "대흥", "공덕"]
        let ride = Ride(stops: names.map { Stop(name: $0, arsId: $0, coordinate: kCLLocationCoordinate2DInvalid) }, mode: .subway)
        var sent: [String] = [], events: [String] = []
        ride.notify = { sent.append($0) }
        ride.record = { events.append($0) }
        ride.board(at: 0, goal: 8)
        return (ride, { sent }, { events })
    }

    func testSubwayAlertsTwoAndOneStationBefore() async {
        let (ride, sent, events) = subwayRide()
        await ride.turnOn()
        XCTAssertEqual(ride.remaining, 8)
        for index in [1, 3, 2, 6, 6, 7, 8] { ride.advance(to: index) }
        XCTAssertEqual(sent(), ["공덕 2역 전", "공덕 1역 전"])
        XCTAssertEqual(events(), ["알림 켜기", "2역 전", "1역 전", "도착"])
        XCTAssertEqual(ride.mode.arrived, "이번 역에서 내려요")
        XCTAssertEqual(ride.mode.before(3), "3역 전")
    }

    func testAdvanceBeforeTurnOnDoesNothing() {
        let (ride, sent, _) = subwayRide()
        ride.advance(to: 7)
        XCTAssertEqual(ride.current, 0)
        XCTAssertEqual(sent(), [])
    }
}

// 받아 둔 응답을 차례로 주는 URLProtocol. 열차 위치 응답에 다른 열차만 있으면 현재 역이 바뀌지 않는지 봄.
final class StubProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var bodies: [String] = []
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let body = Self.bodies.isEmpty ? "{}" : Self.bodies.removeFirst()
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                            cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@MainActor
final class SubwayFlowTests: XCTestCase {
    private func position(_ trainNo: String, _ code: String) -> String {
        #"{"trainNo":"\#(trainNo)","statnId":"1006000\#(code)"}"#
    }

    private func positions(_ items: [String]) -> String {
        #"{"errorMessage":{"code":"INFO-000"},"realtimePositionList":[\#(items.joined(separator: ","))]}"#
    }

    func testOnlyChosenTrainMovesCurrentStation() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubProtocol.self]
        var api = SubwayAPI(base: "http://stub")
        api.session = URLSession(configuration: config)
        let codes = (618...626).map(String.init)
        let rows = codes.map { #"{"STATION_NM":"역\#($0)","LINE_NUM":"06호선","FR_CODE":"\#($0)"}"# }.joined(separator: ",")
        let arrival = #"{"errorMessage":{"code":"INFO-000"},"realtimeArrivalList":[{"subwayId":"1006","updnLine":"하행","btrainNo":"6191","bstatnNm":"신내","barvlDt":"300","arvlCd":"99","ordkey":"11003"}]}"#
        StubProtocol.bodies = [
            #"{"SearchSTNBySubwayLineInfo":{"RESULT":{"CODE":"INFO-000"},"row":[\#(rows)]}}"#,
            arrival,
            positions([position("6191", "617"), position("6193", "624")]),
            positions([position("6193", "625")]),
            positions([position("6191", "624"), position("6193", "626")]),
            positions([position("6191", "625")]),
        ]
        let flow = SubwayFlow(api: api)
        try await flow.open(SubwayStation(name: "역618", line: "06호선", code: "618"))
        await flow.pickGoal(8)
        XCTAssertEqual(flow.options.map(\.trainNo), ["6191"])
        var sent: [String] = []
        flow.configure = { ride in ride.notify = { sent.append($0) } }
        await flow.turnOn(flow.options[0])
        let ride = try XCTUnwrap(flow.ride)
        // 알림 켜기와 함께 도는 부르기(30초 간격)의 첫 번째가 셋째 응답을 씀.
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(ride.current, 0, "탄 역보다 앞인 자리는 버림")
        await flow.pollOnce()
        XCTAssertEqual(ride.current, 0, "다른 열차(6193)에는 바뀌지 않음")
        await flow.pollOnce()
        XCTAssertEqual(ride.current, 6)
        await flow.pollOnce()
        XCTAssertEqual(ride.current, 7)
        XCTAssertEqual(sent, ["역626 2역 전", "역626 1역 전"])
        flow.close()
    }
}
