// 왜 90의 확인: 같은 identifier로 로컬 알림을 다시 보내면 알림 센터의 앞 알림을 바꿔 쓰는가.
// 앱 로직은 알림마다 새 UUID라 이 시험과 무관. 알림 권한이 허용된 시뮬레이터에서만 돌고, 없으면 건너뜀.
import UserNotifications
import XCTest

final class NotificationReplaceTests: XCTestCase {
    private final class ShowInList: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
        func userNotificationCenter(
            _ center: UNUserNotificationCenter, willPresent notification: UNNotification
        ) async -> UNNotificationPresentationOptions {
            [.banner, .list]
        }
    }

    func testSameIdentifierReplacesDeliveredNotification() async throws {
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .authorized else {
            throw XCTSkip("알림 권한 없음")
        }
        let appDelegate = center.delegate
        let show = ShowInList()
        center.delegate = show
        center.removeAllDeliveredNotifications()
        let id = "why90"
        for body in ["첫째 알림", "둘째 알림"] {
            let content = UNMutableNotificationContent()
            content.body = body
            content.sound = .default
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
            try await Task.sleep(for: .seconds(2))
        }
        let delivered = await center.deliveredNotifications().filter { $0.request.identifier == id }
        print("WHY90 같은 identifier 알림 수=\(delivered.count) 글=\(delivered.map(\.request.content.body))")
        XCTAssertEqual(delivered.count, 1)
        XCTAssertEqual(delivered.first?.request.content.body, "둘째 알림")
        center.removeAllDeliveredNotifications()
        center.delegate = appDelegate
    }
}
