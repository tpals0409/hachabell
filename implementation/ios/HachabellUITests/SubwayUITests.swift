// 지하철 흐름과 뒤로 가기(A21). 실행은 scratchpad/s3t3/run.sh가 환경 변수와 재생 서버를 줌.
//   HACHABELL_REPLAY 중계 서버 꼴로 받아 둔 응답을 주는 재생 서버 주소(예: http://127.0.0.1:8766), HACHABELL_LOCK 1이면 잠근 채, HACHABELL_LOCATION deny면 위치 권한 거절, HACHABELL_SHOTS 캡처 폴더.
import XCTest

final class SubwayUITests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var log: [String] = []
    private var env: [String: String] { ProcessInfo.processInfo.environment }

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        write("\(name.split(separator: " ").last?.dropLast() ?? "log")\(env["HACHABELL_LOCK"] == "1" ? "-lock" : "").txt",
              log.joined(separator: "\n"))
    }

    private func write(_ file: String, _ text: String) {
        guard let dir = env["HACHABELL_SHOTS"] else { return }
        try? text.write(to: URL(fileURLWithPath: dir).appendingPathComponent(file), atomically: true, encoding: .utf8)
    }

    private func shot(_ name: String) {
        guard let dir = env["HACHABELL_SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation
            .write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    private func allowIfAsked(_ labels: [String]) {
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: 5) else { return }
        for label in labels where alert.buttons[label].exists {
            alert.buttons[label].tap()
            return
        }
    }

    private func type(_ text: String) {
        let field = app.textFields["route-number"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(text)
    }

    private func replayArgs(_ base: String) -> [String] {
        ["-relayBase", base, "-subwayPollSeconds", "3"]
    }

    private func openGoal(station: String, line: String) {
        type(station)
        let row = app.buttons["station-\(station)-\(line)"]
        XCTAssertTrue(row.waitForExistence(timeout: 20), "역 줄 없음")
        log.append("찾기 줄: \(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'station-' OR identifier BEGINSWITH 'route-'")).allElementsBoundByIndex.map(\.label))")
        shot("search-\(station)")
        row.tap()
        allowIfAsked(env["HACHABELL_LOCATION"] == "deny"
            ? ["Don’t Allow", "Don't Allow", "허용 안 함"]
            : ["Allow While Using App", "앱을 사용하는 동안 허용"])
    }

    // (1) 실제 API: 디지털미디어시티 6호선에서 공덕을 고르면 신내 쪽 열차 줄.
    func testRealTrains() {
        app.launch()
        openGoal(station: "디지털미디어시티", line: "6호선")
        let goal = app.buttons["sgoal-16"]
        XCTAssertTrue(goal.waitForExistence(timeout: 20))
        let boarding = app.buttons["sgoal-8"]
        log.append("sgoal-8: \(boarding.label)")
        XCTAssert(boarding.label.contains("디지털미디어시티") && boarding.label.contains("현재 역"), boarding.label)
        XCTAssertFalse(boarding.isEnabled)
        log.append("sgoal-16: \(goal.label)")
        XCTAssert(goal.label.contains("공덕"))
        shot("goal")
        goal.tap()
        let train = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'train-' AND NOT identifier BEGINSWITH 'train-row'")).firstMatch
        XCTAssertTrue(train.waitForExistence(timeout: 20), "열차 줄 없음")
        sleep(1)
        let ids = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'train-' AND NOT identifier BEGINSWITH 'train-row'"))
            .allElementsBoundByIndex.map(\.identifier)
        log.append("열차: \(ids)")
        log.append("글: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
        log.append("받은 때: \(Date())")
        shot("train")
    }

    // (2)(3)(5) 받아 둔 열차 위치를 차례로 넣음. 6191을 디지털미디어시티에서 타고 공덕에서 내림.
    func testReplay() throws {
        guard let base = env["HACHABELL_REPLAY"] else { throw XCTSkip("HACHABELL_REPLAY 없음") }
        let locked = env["HACHABELL_LOCK"] == "1"
        app.launchArguments = replayArgs(base)
        app.launch()
        openGoal(station: "디지털미디어시티", line: "6호선")
        let goal = app.buttons["sgoal-16"]
        XCTAssertTrue(goal.waitForExistence(timeout: 20))
        goal.tap()
        let train = app.buttons["train-6191"]
        XCTAssertTrue(train.waitForExistence(timeout: 20), "6191 줄 없음")
        log.append("열차 고르기 글: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
        shot("replay-train")
        train.tap()
        allowIfAsked(["Allow", "허용"])
        let count = app.staticTexts["count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        log.append("켠 뒤: \(count.label)")
        shot("replay-riding")
        if locked {
            XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
            sleep(2)
        }
        var seen: [String] = []
        var lastCount = ""
        var shots: Set<String> = []
        for second in 0..<240 {
            sleep(1)
            for text in ["공덕 2역 전", "공덕 1역 전"] {
                let shown = locked
                    ? springboard.descendants(matching: .any).matching(identifier: "NotificationShortLookView")
                        .matching(NSPredicate(format: "label CONTAINS %@", text)).count > 0
                    : app.staticTexts[text].exists
                if shown && !seen.contains(text) {
                    seen.append(text)
                    log.append("\(second)s 알림 \(text)")
                    shot("replay-\(text.hasSuffix("2역 전") ? "2" : "1")\(locked ? "-lock" : "")")
                }
            }
            // 받아 둔 응답 14, 15번은 실제 시간 초과. 그동안 오류 글이 보이고 앱이 멈추지 않는지 봄.
            if !locked, !shots.contains("failed"), app.staticTexts["failed"].exists {
                shots.insert("failed")
                log.append("\(second)s 오류 글 \(app.staticTexts["failed"].label), 남은 수 \(count.label)")
                shot("replay-failed")
            }
            if !locked, count.exists, count.label != lastCount {
                lastCount = count.label
                log.append("\(second)s 남은 수 \(lastCount)")
                if !shots.contains(lastCount) { shots.insert(lastCount); shot("replay-\(lastCount)") }
                if lastCount == "이번 역에서 내려요" { break }
            }
            if locked && seen.count == 2 { sleep(3); break }
        }
        log.append("알림: \(seen)")
        if locked {
            shot("replay-lock-end")
            XCUIDevice.shared.press(.home)
            sleep(1)
            XCUIDevice.shared.press(.home)
            app.activate()
            sleep(2)
            log.append("돌아온 뒤: \(count.label)")
        }
        shot("replay-end\(locked ? "-lock" : "")")
        XCTAssertEqual(seen, ["공덕 2역 전", "공덕 1역 전"])
    }

    // 실제 중계 서버의 열차 위치로 내는 알림(S3-T3 단위 5). HACHABELL_LIVE_GOAL 내릴 역 줄 id(예: sgoal-11), 기다리는 초 1,500.
    func testLiveRelay() throws {
        guard let goalId = env["HACHABELL_LIVE_GOAL"] else { throw XCTSkip("HACHABELL_LIVE_GOAL 없음") }
        app.launch()
        openGoal(station: "디지털미디어시티", line: "6호선")
        let goal = app.buttons[goalId]
        XCTAssertTrue(goal.waitForExistence(timeout: 20))
        let goalName = goal.label.components(separatedBy: ",").first ?? goal.label
        log.append("내릴 역: \(goal.label)")
        goal.tap()
        let train = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'train-' AND NOT identifier BEGINSWITH 'train-row'")).firstMatch
        XCTAssertTrue(train.waitForExistence(timeout: 20), "열차 줄 없음")
        log.append("열차 고르기 글: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
        log.append("고른 열차: \(train.identifier) \(Date())")
        shot("live-train")
        train.tap()
        allowIfAsked(["Allow", "허용"])
        let count = app.staticTexts["count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        shot("live-riding")
        var seen: [String] = []
        var lastCount = ""
        for second in 0..<1500 {
            sleep(1)
            for text in ["\(goalName) 2역 전", "\(goalName) 1역 전"] where !seen.contains(text) && app.staticTexts[text].exists {
                seen.append(text)
                log.append("\(second)s \(Date()) 알림 \(text)")
                shot("live-\(text.hasSuffix("2역 전") ? "2" : "1")")
            }
            if count.exists, count.label != lastCount {
                lastCount = count.label
                log.append("\(second)s \(Date()) 남은 수 \(lastCount)")
            }
            if app.staticTexts["failed"].exists, !log.last!.contains("오류") {
                log.append("\(second)s \(Date()) 오류 글 \(app.staticTexts["failed"].label)")
            }
            if seen.count == 2 { sleep(2); break }
        }
        log.append("알림: \(seen)")
        shot("live-end")
        XCTAssertEqual(seen, ["\(goalName) 2역 전", "\(goalName) 1역 전"])
    }

    // (4) 중계 서버가 꺼진 때, 도착정보가 오류를 준 때.
    func testErrors() throws {
        app.launchArguments = ["-relayBase", "http://127.0.0.1:9"]
        app.launch()
        type("공덕")
        XCTAssertTrue(app.staticTexts["failed"].waitForExistence(timeout: 30), "끊김 오류 글 없음")
        log.append("끊김: \(app.staticTexts["failed"].label)")
        shot("error-offline")
        XCTAssertEqual(app.state, .runningForeground)
        app.terminate()

        guard let base = env["HACHABELL_REPLAY"] else { throw XCTSkip("HACHABELL_REPLAY 없음") }
        app.launchArguments = replayArgs(base)
        app.launch()
        openGoal(station: "공덕", line: "6호선")
        let next = app.buttons["sgoal-17"]
        XCTAssertTrue(next.waitForExistence(timeout: 20))
        next.tap()
        XCTAssertTrue(app.staticTexts["failed"].waitForExistence(timeout: 30), "도착정보 오류 글 없음")
        log.append("도착정보 오류: \(app.staticTexts["failed"].label)")
        shot("error-arrival")
        XCTAssertEqual(app.state, .runningForeground)
    }

    // A21: 고르는 화면의 iOS 표준 뒤로 가기. 버튼과 왼쪽 끝 쓸기.
    func testBack() {
        app.launch()
        type("273")
        XCTAssertTrue(app.buttons["route-273-0"].waitForExistence(timeout: 20))
        app.buttons["route-273-0"].tap()
        allowIfAsked(["Allow While Using App", "앱을 사용하는 동안 허용"])
        XCTAssertTrue(app.buttons["stop-0"].waitForExistence(timeout: 20))
        log.append("273 홍대입구역 방면 첫 줄: \(app.buttons["stop-0"].label)")
        shot("back-stop-1")
        let back = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(back.exists, "뒤로 버튼 없음")
        log.append("뒤로 버튼: \(back.label)")
        back.tap()
        XCTAssertTrue(app.buttons["route-273-1"].waitForExistence(timeout: 10), "노선 고르기로 안 돌아옴")
        shot("back-route")
        app.buttons["route-273-1"].tap()
        XCTAssertTrue(app.buttons["stop-0"].waitForExistence(timeout: 20))
        log.append("273 중랑공영차고지 방면 첫 줄: \(app.buttons["stop-0"].label)")
        shot("back-stop-2")
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        XCTAssertTrue(app.textFields["route-number"].waitForExistence(timeout: 10), "쓸어서 안 돌아옴")
        shot("back-swipe")

        app.textFields["route-number"].tap()
        app.textFields["route-number"].typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue
                                                + XCUIKeyboardKey.delete.rawValue + "공덕")
        let station = app.buttons["station-공덕-6호선"]
        XCTAssertTrue(station.waitForExistence(timeout: 20))
        station.tap()
        XCTAssertTrue(app.buttons["sgoal-17"].waitForExistence(timeout: 20))
        app.buttons["sgoal-17"].tap()
        sleep(3)
        shot("back-train")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["sgoal-17"].waitForExistence(timeout: 10), "내릴 역 고르기로 안 돌아옴")
        shot("back-goal")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.textFields["route-number"].waitForExistence(timeout: 10))
        log.append("지하철 고르는 화면 두 번 뒤로: 노선 고르기")
        shot("back-route-2")
    }
}
