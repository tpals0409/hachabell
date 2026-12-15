// 실행(implementation/ios에서). 테스트마다 앱을 지운 뒤 하나씩 돌림. 권한 창이 처음 1번만 뜨기 때문.
//   xcrun simctl uninstall <기기> app.hachabell.ios
//   TEST_RUNNER_HACHABELL_SHOTS=<캡처 폴더> xcodebuild -project Hachabell.xcodeproj -scheme Hachabell \
//     -destination 'id=<기기>' -parallel-testing-enabled NO -derivedDataPath ../../scratchpad/dd test \
//     -only-testing:HachabellUITests/FlowUITests/<테스트 이름>
// 캡처는 HACHABELL_SHOTS 폴더에 png, 관찰 기록은 같은 폴더의 <테스트 이름>.txt로 남김.
import CoreLocation
import XCTest

// 470번 안골마을 방면 셋째(2)부터 여덟째(7) 정류장 좌표. Route470.swift와 같은 값.
private let stopCoordinates: [Int: (Double, Double)] = [
    1: (37.573822, 126.889228),
    2: (37.575267, 126.890647),
    3: (37.577985, 126.891323),
    4: (37.578988, 126.889637),
    5: (37.580921, 126.886335),
    6: (37.5834310105, 126.8826124496),
    7: (37.585347, 126.885192),
]

private let twoBefore = "2정류장 뒤 내려요"
private let oneBefore = "다음 정류장에서 내려요"

final class FlowUITests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var log: [String] = []

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        move(2, 3, 0)
        app.launch()
    }

    override func tearDown() {
        write("\(name.split(separator: " ").last?.dropLast() ?? "log").txt", log.joined(separator: "\n"))
    }

    private var shotsDir: URL? {
        ProcessInfo.processInfo.environment["HACHABELL_SHOTS"].map(URL.init(fileURLWithPath:))
    }

    private func write(_ file: String, _ text: String) {
        guard let dir = shotsDir else { return }
        try? text.write(to: dir.appendingPathComponent(file), atomically: true, encoding: .utf8)
    }

    private func shot(_ name: String) {
        guard let dir = shotsDir else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: dir.appendingPathComponent("\(name).png"))
    }

    private func move(_ a: Int, _ b: Int, _ t: Double) {
        let p = stopCoordinates[a]!, q = stopCoordinates[b]!
        let location = CLLocation(latitude: p.0 + (q.0 - p.0) * t, longitude: p.1 + (q.1 - p.1) * t)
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

    private var notifications: XCUIElementQuery {
        springboard.descendants(matching: .any).matching(identifier: "NotificationShortLookView")
    }

    private func notificationCount(_ text: String) -> Int {
        notifications.matching(NSPredicate(format: "label CONTAINS %@", text)).count
    }

    // 같은 앱의 알림은 잠금 화면에서 한 묶음으로 겹쳐 맨 위 하나만 보임. 눌러 펼친 뒤 셈.
    private func expandedCounts() -> [Int] {
        let stack = springboard.scrollViews.matching(identifier: "ListCell")
            .matching(NSPredicate(format: "label CONTAINS '그룹 지정됨' OR label CONTAINS 'grouped'")).firstMatch
        if stack.exists {
            stack.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()
            sleep(2)
        }
        return [notificationCount(twoBefore), notificationCount(oneBefore)]
    }

    private func waitCount(_ n: Int) {
        let match = NSPredicate(format: "label == %@", n == 0 ? "이번 정류장에서 내려요" : "\(n)정류장 전")
        wait(for: [expectation(for: match, evaluatedWith: app.staticTexts["count"])], timeout: 10)
    }

    // 노선 번호 칸에 470을 넣고 안골마을 방면 줄을 누름. 노선과 정류장은 서울 버스 API에서 받음.
    private func open470() {
        let field = app.textFields["route-number"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("470")
        let row = app.buttons["route-470-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 20), "470 안골마을 방면 줄 없음")
        shot("route")
        row.tap()
    }

    private func turnOnFromThirdStop() {
        open470()
        allow(["Allow While Using App", "앱을 사용하는 동안 허용"])
        let third = app.buttons["stop-2"]
        XCTAssertTrue(third.waitForExistence(timeout: 10))
        wait(for: [expectation(for: NSPredicate(format: "label CONTAINS '현재 정류장'"), evaluatedWith: third)], timeout: 10)
        XCTAssertFalse(app.buttons["stop-1"].isEnabled)
        XCTAssertFalse(app.buttons["알림 켜기"].isEnabled)
        shot("stop-current")
        app.buttons["stop-7"].tap()
        sleep(1)
        shot("stop-picked")
        for _ in 0..<3 { app.swipeDown() }
        shot("stop-top")
        for _ in 0..<8 { app.swipeUp() }
        shot("stop-bottom")
        app.buttons["알림 켜기"].tap()
        allow(["Allow", "허용"])
        waitCount(5)
        XCTAssertTrue(app.buttons["알림 끄기"].exists)
        shot("riding-5")
        XCTAssertTrue(app.descendants(matching: .any)["goal-pinned"].exists, "아래 끝 고정 줄 없음")
        assertGoalReadOnce("아래 끝 고정")
        for _ in 0..<2 { app.swipeUp() }
        sleep(1)
        shot("riding-scrolled")
        XCTAssertTrue(app.descendants(matching: .any)["goal-pinned"].exists, "위 끝 고정 줄 없음")
        assertGoalReadOnce("위 끝 고정")
    }

    // 2에서 7까지 정류장 사이를 10등분해 1초마다 위치를 옮기고, 그때마다 보이는 하차 알림을 기록.
    // 반환: 알림 글마다 처음 보인 자리(구간 시작 정류장 * 10 + 등분).
    private var appearances: [String: Int] = [:]

    private func playRoute(label: String) -> [String: Int] {
        var firstSeen: [String: Int] = [:]
        var visibleBefore: Set<String> = []
        for segment in 2..<7 {
            for step in 1...10 {
                move(segment, segment + 1, Double(step) / 10)
                sleep(1)
                let position = segment * 10 + step
                var seen: [String] = []
                for text in [twoBefore, oneBefore] where notificationCount(text) > 0 {
                    seen.append(text)
                    if !visibleBefore.contains(text) { appearances[text, default: 0] += 1 }
                    if firstSeen[text] == nil {
                        firstSeen[text] = position
                        shot("\(label)-\(text == twoBefore ? "2" : "1")")
                    }
                }
                visibleBefore = Set(seen)
                log.append("\(segment)->\(segment + 1) \(step)/10: \(seen.joined(separator: ", "))")
            }
        }
        return firstSeen
    }

    // UR-2 iPhone 판: 2정류장 전 알림은 다섯째(5)에 가장 가까워진 뒤, 여섯째(6)에 가장 가까워지기 전.
    // 가장 가까운 정류장은 구간의 가운데(5/10)에서 바뀜.
    private func assertWindows(_ firstSeen: [String: Int]) {
        log.append("처음 보인 자리: \(firstSeen)")
        guard let two = firstSeen[twoBefore] else { return XCTFail("2정류장 전 알림이 오지 않음") }
        guard let one = firstSeen[oneBefore] else { return XCTFail("1정류장 전 알림이 오지 않음") }
        XCTAssert((45...54).contains(two), "2정류장 전 알림 자리 \(two)")
        XCTAssert((55...64).contains(one), "1정류장 전 알림 자리 \(one)")
    }

    private func pressLock() {
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
    }

    private func unlockAndReturn() {
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.press(.home)
        app.activate()
    }

    // VoiceOver가 읽는 요소 가운데 내릴 정류장 이름은 위쪽 글 하나와 정류장 줄 하나뿐(A19).
    private func assertGoalReadOnce(_ when: String) {
        let goalName = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'DMC첨단산업센터'"))
        let rows = goalName.allElementsBoundByIndex.filter { $0.identifier != "goal-name" }
        XCTAssertEqual(rows.count, 1, "\(when): 내릴 정류장 줄이 \(rows.count)번 읽힘")
        log.append("\(when) 내릴 정류장 줄 요소 수: \(rows.count)")
    }

    private func assertArrivedAtGoal() {
        waitCount(0)
        XCTAssertEqual(app.staticTexts["count"].label, "이번 정류장에서 내려요")
        assertGoalReadOnce("도착")
        XCTAssertFalse(app.buttons["알림 끄기"].exists)
        let goalNow = app.descendants(matching: .any).matching(identifier: "ride-7")
            .matching(NSPredicate(format: "label == '현재 정류장'"))
        XCTAssertEqual(goalNow.count, 1)
    }

    func testLockedScreen() {
        turnOnFromThirdStop()
        pressLock()
        sleep(2)
        shot("locked-start")
        let firstSeen = playRoute(label: "locked")
        assertWindows(firstSeen)
        sleep(2)
        let counts = expandedCounts()
        log.append("잠금 화면 알림 수: \(counts)")
        shot("locked-end")
        write("locked-springboard.txt", springboard.debugDescription)
        XCTAssertEqual(counts, [1, 1])
        unlockAndReturn()
        assertArrivedAtGoal()
        shot("locked-back")
    }

    func testOtherAppInFront() {
        turnOnFromThirdStop()
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.activate()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10))
        shot("other-start")
        let firstSeen = playRoute(label: "other")
        assertWindows(firstSeen)
        log.append("배너가 나타난 횟수: \(appearances)")
        XCTAssertEqual(appearances[twoBefore], 1)
        XCTAssertEqual(appearances[oneBefore], 1)
        XCTAssertTrue(settings.state == .runningForeground)
        sleep(6)
        // 앞에 있는 앱 위에 배너로 보인 알림은 잠금 화면이 아니라 알림 센터에 남음. 위에서 끌어내려 셈.
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.003))
        top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.7)))
        sleep(2)
        // 알림 센터는 앞서 온 알림을 접어 두어 접근성 트리에 맨 위 하나만 나올 때가 있음. 수는 캡처와 기록으로만 봄.
        log.append("알림 센터에서 읽힌 알림 수: \(expandedCounts())")
        shot("other-end-center")
        write("other-springboard.txt", springboard.debugDescription)
        unlockAndReturn()
        assertArrivedAtGoal()
        shot("other-back")
    }

    private func blockShows(_ reason: String) {
        let text = app.staticTexts["block-reason"]
        XCTAssertTrue(text.waitForExistence(timeout: 10))
        XCTAssertEqual(text.label, reason)
        XCTAssertTrue(app.buttons["설정 열기"].exists)
    }

    private func pickSeventhAndTurnOn() {
        let seventh = app.buttons["stop-7"]
        XCTAssertTrue(seventh.waitForExistence(timeout: 10))
        wait(for: [expectation(for: NSPredicate(format: "label CONTAINS '현재 정류장'"), evaluatedWith: app.buttons["stop-2"])], timeout: 10)
        seventh.tap()
        app.buttons["알림 켜기"].tap()
    }

    // 앱을 지우지 않고 testLockedScreen 뒤에 돌림.
    func testPromptsOnlyOnce() {
        open470()
        sleep(3)
        XCTAssertFalse(springboard.alerts.firstMatch.exists, "위치 권한 창이 다시 뜸")
        pickSeventhAndTurnOn()
        sleep(3)
        XCTAssertFalse(springboard.alerts.firstMatch.exists, "알림 권한 창이 다시 뜸")
        waitCount(5)
        shot("again-riding")
    }

    func testLocationDenied() {
        open470()
        allow(["Don’t Allow", "Don't Allow", "허용 안 함"])
        blockShows("위치 권한")
        XCTAssertFalse(app.buttons["알림 켜기"].isEnabled)
        shot("block-location")
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        app.buttons["설정 열기"].tap()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10))
        sleep(5)
        shot("block-location-settings")
        // SR-18의 "하차벨의 설정 쪽"이 열렸는지는 캡처와 이 기록으로 봄. iOS 26.5 시뮬레이터는 설정 첫 화면을 엶.
        log.append("열린 설정 화면: \(settings.navigationBars.firstMatch.identifier)")
    }

    func testNotificationDenied() {
        open470()
        allow(["Allow While Using App", "앱을 사용하는 동안 허용"])
        pickSeventhAndTurnOn()
        allow(["Don’t Allow", "Don't Allow", "허용 안 함"])
        blockShows("알림 권한")
        XCTAssertFalse(app.staticTexts["count"].exists)
        shot("block-notification")
        app.buttons["알림 켜기"].tap()
        sleep(2)
        XCTAssertFalse(app.staticTexts["count"].exists)
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        app.buttons["설정 열기"].tap()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10))
        sleep(5)
        shot("block-notification-settings")
        log.append("열린 설정 화면: \(settings.navigationBars.firstMatch.identifier)")
    }

    func testPreciseOff() {
        open470()
        allow(["Allow While Using App", "앱을 사용하는 동안 허용"])
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        func open(_ label: String) {
            let cell = settings.cells.containing(.staticText, identifier: label).firstMatch
            var tries = 0
            while !cell.isHittable && tries < 8 { settings.swipeUp(); tries += 1 }
            XCTAssertTrue(cell.exists, "\(label) 없음\n" + settings.debugDescription.prefix(6000))
            cell.tap()
        }
        open("앱")
        open("하차벨")
        open("위치")
        let precise = settings.switches.matching(NSPredicate(format: "label CONTAINS '정확한'")).firstMatch
        XCTAssertTrue(precise.waitForExistence(timeout: 5), settings.debugDescription)
        shot("precise-settings-before")
        if (precise.value as? String) == "1" { precise.switches.firstMatch.exists ? precise.switches.firstMatch.tap() : precise.tap() }
        sleep(1)
        XCTAssertEqual(precise.value as? String, "0")
        shot("precise-settings-off")
        app.activate()
        let current = app.buttons.matching(NSPredicate(format: "label CONTAINS '현재 정류장'")).firstMatch
        XCTAssertTrue(current.waitForExistence(timeout: 10))
        let picked = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'stop-' AND isEnabled == true")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 10))
        picked.tap()
        app.buttons["알림 켜기"].tap()
        blockShows("정확한 위치")
        XCTAssertFalse(app.staticTexts["count"].exists)
        shot("block-precise")
    }
}
