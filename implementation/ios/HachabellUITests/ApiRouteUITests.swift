// 서울 버스 API로 찾은 노선(470 밖)으로 하차 알림. 실행은 scratchpad/s2t5/run-api.sh가 환경 변수를 줌.
//   HACHABELL_ROUTE_NUMBER 노선 번호, HACHABELL_DIRECTION 방면(0, 1),
//   HACHABELL_ROUTE_STOPS 그 방면 정류장 [{name, lat, lon}] JSON(앱과 따로 API 원 응답에서 뽑음), HACHABELL_LOCK 1이면 잠근 채.
import CoreLocation
import XCTest

private let twoBefore = "2정류장 뒤 내려요"
private let oneBefore = "다음 정류장에서 내려요"

private struct ExpectedStop: Decodable {
    let name: String
    let lat: Double
    let lon: Double
}

final class ApiRouteUITests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var log: [String] = []
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var stops: [ExpectedStop] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        write("\(name.split(separator: " ").last?.dropLast() ?? "log")-\(env["HACHABELL_ROUTE_NUMBER"] ?? "").txt",
              log.joined(separator: "\n"))
    }

    private var shotsDir: URL? { env["HACHABELL_SHOTS"].map(URL.init(fileURLWithPath:)) }

    private func write(_ file: String, _ text: String) {
        guard let dir = shotsDir else { return }
        try? text.write(to: dir.appendingPathComponent(file), atomically: true, encoding: .utf8)
    }

    private func shot(_ name: String) {
        guard let dir = shotsDir else { return }
        let tag = env["HACHABELL_ROUTE_NUMBER"] ?? ""
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: dir.appendingPathComponent("\(tag)-\(name).png"))
    }

    private func move(_ a: Int, _ b: Int, _ t: Double) {
        let p = stops[a], q = stops[b]
        let location = CLLocation(latitude: p.lat + (q.lat - p.lat) * t, longitude: p.lon + (q.lon - p.lon) * t)
        XCUIDevice.shared.location = XCUILocation(location: location)
    }

    private func allow(_ labels: [String]) {
        let alert = springboard.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "권한 창이 뜨지 않음")
        for label in labels where alert.buttons[label].exists {
            alert.buttons[label].tap()
            return
        }
        XCTFail("권한 창 버튼 없음: \(alert.buttons.allElementsBoundByIndex.map(\.label))")
    }

    private func typeRoute(_ number: String) {
        let field = app.textFields["route-number"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(number)
    }

    private func visible(_ text: String, locked: Bool) -> Bool {
        if locked {
            return springboard.descendants(matching: .any).matching(identifier: "NotificationShortLookView")
                .matching(NSPredicate(format: "label CONTAINS %@", text)).count > 0
        }
        return app.staticTexts[text].exists
    }

    func testRouteFromAPI() throws {
        guard let number = env["HACHABELL_ROUTE_NUMBER"], let path = env["HACHABELL_ROUTE_STOPS"] else {
            throw XCTSkip("환경 변수 없음")
        }
        let direction = env["HACHABELL_DIRECTION"] ?? "0"
        let locked = env["HACHABELL_LOCK"] == "1"
        stops = try JSONDecoder().decode([ExpectedStop].self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        log.append("노선 \(number) 방면 \(direction) 정류장 수 \(stops.count) 잠금 \(locked)")
        move(2, 3, 0)
        app.launch()
        typeRoute(number)
        let row = app.buttons["route-\(number)-\(direction)"]
        XCTAssertTrue(row.waitForExistence(timeout: 20), "노선 줄 없음")
        log.append("노선 줄: \(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'route-'")).allElementsBoundByIndex.map(\.label))")
        shot("route")
        row.tap()
        allow(["Allow While Using App", "앱을 사용하는 동안 허용"])
        let third = app.buttons["stop-2"]
        XCTAssertTrue(third.waitForExistence(timeout: 20))
        wait(for: [expectation(for: NSPredicate(format: "label CONTAINS '현재 정류장'"), evaluatedWith: third)], timeout: 10)
        shot("stop")
        for index in 0..<8 {
            let label = app.buttons["stop-\(index)"].label
            log.append("stop-\(index): \(label)")
            XCTAssert(label.contains(stops[index].name), "stop-\(index) \(label) ≠ \(stops[index].name)")
        }
        var swipes = 0
        let last = app.buttons["stop-\(stops.count - 1)"]
        while !last.exists && swipes < 40 { app.swipeUp(); swipes += 1 }
        XCTAssertTrue(last.exists, "마지막 줄 없음")
        log.append("stop-\(stops.count - 1): \(last.label)")
        XCTAssert(last.label.contains(stops[stops.count - 1].name))
        XCTAssertFalse(app.buttons["stop-\(stops.count)"].exists, "API보다 줄이 많음")
        shot("stop-last")
        for _ in 0..<40 { app.swipeDown() }
        let goal = app.buttons["stop-7"]
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        goal.tap()
        app.buttons["알림 켜기"].tap()
        if springboard.alerts.firstMatch.waitForExistence(timeout: 5) { allow(["Allow", "허용"]) }
        wait(for: [expectation(for: NSPredicate(format: "label == '5정류장 전'"), evaluatedWith: app.staticTexts["count"])], timeout: 10)
        shot("riding")
        if locked {
            XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
            sleep(2)
        }
        var firstSeen: [String: Int] = [:]
        for segment in 2..<7 {
            for step in 1...10 {
                move(segment, segment + 1, Double(step) / 10)
                sleep(1)
                let position = segment * 10 + step
                var seen: [String] = []
                for text in [twoBefore, oneBefore] where visible(text, locked: locked) {
                    seen.append(text)
                    if firstSeen[text] == nil {
                        firstSeen[text] = position
                        shot(text == twoBefore ? "alert-2" : "alert-1")
                    }
                }
                log.append("\(segment)->\(segment + 1) \(step)/10: \(seen.joined(separator: ", "))")
            }
        }
        log.append("처음 보인 자리: \(firstSeen)")
        XCTAssert((45...54).contains(firstSeen[twoBefore] ?? -1), "2정류장 전 자리 \(firstSeen[twoBefore] ?? -1)")
        XCTAssert((55...64).contains(firstSeen[oneBefore] ?? -1), "1정류장 전 자리 \(firstSeen[oneBefore] ?? -1)")
        if locked {
            XCUIDevice.shared.press(.home)
            sleep(1)
            XCUIDevice.shared.press(.home)
            app.activate()
        }
        wait(for: [expectation(for: NSPredicate(format: "label == '이번 정류장에서 내려요'"), evaluatedWith: app.staticTexts["count"])], timeout: 10)
        shot("arrived")
    }

    private func failureShows(_ arguments: [String], _ label: String) {
        app.launchArguments = arguments
        app.launch()
        typeRoute("273")
        let failed = app.staticTexts["failed"]
        XCTAssertTrue(failed.waitForExistence(timeout: 30), "오류 글 없음")
        log.append("\(label): \(failed.label)")
        XCTAssertFalse(app.buttons["route-273-0"].exists)
        shot(label)
        app.textFields["route-number"].typeText("0")
        sleep(3)
        XCTAssertEqual(app.state, .runningForeground, "앱이 멈춤")
        XCTAssertTrue(app.staticTexts["failed"].exists)
    }

    func testOffline() {
        failureShows(["-relayBase", "http://127.0.0.1:9"], "offline")
    }
}
