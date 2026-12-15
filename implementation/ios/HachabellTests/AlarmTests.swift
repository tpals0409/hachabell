import CoreLocation
import XCTest
@testable import Hachabell

@MainActor
final class AlarmTests: XCTestCase {
    private func at(_ index: Int) -> CLLocationCoordinate2D { Route470.stops[index].coordinate }

    private func between(_ a: Int, _ b: Int, _ t: Double) -> CLLocationCoordinate2D {
        let p = at(a), q = at(b)
        return .init(latitude: p.latitude + (q.latitude - p.latitude) * t,
                     longitude: p.longitude + (q.longitude - p.longitude) * t)
    }

    private func ridingRide(from start: Int, to goal: Int) async -> (Ride, [String]) {
        let ride = Ride()
        var sent: [String] = []
        ride.notify = { [unowned ride] in sent.append("\(ride.remaining ?? -1) \($0)") }
        ride.pickRoute()
        ride.locate(at(start))
        ride.pick(goal)
        await ride.turnOn()
        return (ride, sent)
    }

    func testAlertTimesMatchWebSlice() {
        let goal = 6
        var shown: [(Int, String)] = []
        for current in 0...goal {
            if let text = alertFor(remaining: goal - current) { shown.append((goal - current, text)) }
        }
        XCTAssertEqual(shown.map(\.0), [2, 1])
        XCTAssertEqual(shown.map(\.1), ["2정류장 뒤 내려요", "다음 정류장에서 내려요"])
        XCTAssertNil(alertFor(remaining: 0))
        XCTAssertNil(alertFor(remaining: 3))
    }

    func testRouteHas470StopsWithCoordinatesInSeoul() {
        XCTAssertEqual(Route470.stops.count, 45)
        XCTAssertEqual(Route470.stops.first?.name, "서부면허시험장")
        XCTAssertEqual(Route470.stops.last?.name, "안골마을")
        for stop in Route470.stops {
            XCTAssert((37.4...37.7).contains(stop.coordinate.latitude), stop.name)
            XCTAssert((126.7...127.2).contains(stop.coordinate.longitude), stop.name)
        }
    }

    func testNearestStopIsEachStopItself() {
        for index in Route470.stops.indices {
            XCTAssertEqual(nearestStop(to: at(index), in: Route470.stops), index, Route470.stops[index].name)
        }
    }

    func testStopScreenFollowsLocation() {
        let ride = Ride()
        ride.pickRoute()
        XCTAssertNil(ride.current)
        XCTAssertFalse(ride.canTurnOn)
        ride.locate(at(2))
        XCTAssertEqual(ride.current, 2)
        ride.locate(at(3))
        XCTAssertEqual(ride.current, 3)
    }

    func testPassedStopsCannotBePicked() {
        let ride = Ride()
        ride.pickRoute()
        ride.locate(at(4))
        for index in 0...4 {
            ride.pick(index)
            XCTAssertNil(ride.goal)
        }
        XCTAssertFalse(ride.canTurnOn)
    }

    func testBoardedStopIsCurrentWhenTurningOn() async {
        let (ride, _) = await ridingRide(from: 2, to: 7)
        XCTAssertEqual(ride.screen, .riding)
        XCTAssertEqual(ride.current, 2)
        XCTAssertEqual(ride.remaining, 5)
    }

    func testAlertsOnceEachAlongPlayedRoute() async {
        let ride = Ride()
        var sent: [String] = []
        ride.notify = { [unowned ride] in sent.append("\(ride.remaining ?? -1) \($0)") }
        ride.pickRoute()
        ride.locate(at(2))
        ride.pick(7)
        await ride.turnOn()
        for segment in 2..<7 {
            for step in 1...10 { ride.locate(between(segment, segment + 1, Double(step) / 10)) }
        }
        XCTAssertEqual(sent, ["2 2정류장 뒤 내려요", "1 다음 정류장에서 내려요"])
        XCTAssertEqual(ride.current, 7)
        XCTAssertNil(ride.alertText)
    }

    func testCurrentNeverMovesBack() async {
        let (ride, _) = await ridingRide(from: 2, to: 7)
        ride.locate(at(4))
        XCTAssertEqual(ride.current, 4)
        ride.locate(at(2))
        XCTAssertEqual(ride.current, 4)
    }

    func testTurnOffStopsAlerts() async {
        let ride = Ride()
        var sent: [String] = []
        ride.notify = { sent.append($0) }
        ride.pickRoute()
        ride.locate(at(2))
        ride.pick(7)
        await ride.turnOn()
        ride.turnOff()
        for index in 3...7 { ride.locate(at(index)) }
        XCTAssertEqual(ride.screen, .stop)
        XCTAssertNil(ride.goal)
        XCTAssertEqual(sent, [])
    }

    func testBlockedPermissionStaysOnStopScreen() async {
        for block in [Block.location, .precise, .notification] {
            let ride = Ride()
            ride.checkPermissions = { block }
            ride.pickRoute()
            ride.locate(at(2))
            ride.pick(7)
            await ride.turnOn()
            XCTAssertEqual(ride.screen, .stop)
            XCTAssertEqual(ride.block, block)
        }
    }
}
