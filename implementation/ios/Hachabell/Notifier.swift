// 하차 알림을 잠금 화면과 알림 센터에 냄. 앱이 앞에 있을 때는 화면 안의 하차 알림 글만 보임.
import UserNotifications

final class Notifier: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func status() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func request() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func post(_ text: String) {
        let content = UNMutableNotificationContent()
        content.body = text
        content.sound = .default
        let id = UUID().uuidString
        // 같은 묶음이면 잠금 화면에 위 하나만 보여 앞서 온 하차 알림 글이 가려짐. 알림마다 따로 보이게 함.
        content.threadIdentifier = id
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        []
    }
}
