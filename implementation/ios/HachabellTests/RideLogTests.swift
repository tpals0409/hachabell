import CoreLocation
import XCTest
@testable import Hachabell

@MainActor
final class RideLogTests: XCTestCase {
    private func at(_ index: Int) -> CLLocationCoordinate2D { Route470.stops[index].coordinate }

    private func ride(from start: Int, to goal: Int) async -> (Ride, () -> [String]) {
        let ride = Ride()
        var events: [String] = []
        ride.record = { events.append($0) }
        ride.pickRoute()
        ride.locate(at(start))
        ride.pick(goal)
        await ride.turnOn()
        return (ride, { events })
    }

    func testRideToGoalRecordsBothAlertsAndArrival() async {
        let (ride, events) = await ride(from: 2, to: 6)
        for index in 3...6 { ride.locate(at(index)) }
        XCTAssertEqual(events(), ["알림 켜기", "2정류장 전", "1정류장 전", "도착"])
    }

    func testTurnOffBeforeAlertsRecordsNoAlert() async {
        let (ride, events) = await ride(from: 2, to: 6)
        ride.locate(at(3))
        ride.turnOff()
        ride.locate(at(5))
        XCTAssertEqual(events(), ["알림 켜기", "알림 끄기"])
    }

    func testFileHasHeaderOnceAndQuotesComma() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "ride-log-\(UUID().uuidString).csv")
        let log = RideLog(url: url)
        let location = CLLocation(coordinate: at(4), altitude: 0, horizontalAccuracy: 12, verticalAccuracy: 0,
                                  timestamp: Date(timeIntervalSince1970: 1_800_000_000))
        let date = Date(timeIntervalSince1970: 1_800_000_001)
        log.append(RideLog.row(event: "2정류장 전", current: "가,나", goal: "다", location: location,
                               appState: "뒤", locked: true, at: date))
        log.append(RideLog.row(event: "도착", current: "다", goal: "다", location: nil,
                               appState: "앞", locked: false, at: date))
        let lines = log.read().split(separator: "\n").map(String.init)
        XCTAssertEqual(lines.count, 3)
        XCTAssertEqual(lines[0], RideLog.header.joined(separator: ","))
        XCTAssert(lines[1].contains(",2정류장 전,\"가,나\",다,"), lines[1])
        XCTAssert(lines[1].hasSuffix(",12,\(RideLog.timestamp(location.timestamp)),뒤,예"), lines[1])
        XCTAssert(lines[2].hasSuffix(",도착,다,다,,,,,앞,아니오"), lines[2])
        XCTAssert(RideLog.timestamp(date).hasPrefix("20"), RideLog.timestamp(date))
    }
}
