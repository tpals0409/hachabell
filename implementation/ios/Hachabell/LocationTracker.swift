// 휴대폰 위치. 정류장 고르기에서는 앞에 있을 때만, 알림이 켜진 동안은 뒤로 가도 받음.
// 위치 권한은 앱을 사용하는 동안만 물음(작업 기록 결정 D25).
import CoreLocation
import Observation

@MainActor
@Observable
final class LocationTracker: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var backgroundSession: CLBackgroundActivitySession?
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var isPrecise = true
    @ObservationIgnored private(set) var lastLocation: CLLocation?
    @ObservationIgnored var onLocation: (CLLocationCoordinate2D) -> Void = { _ in }
    @ObservationIgnored var onAuthorization: () -> Void = {}

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .otherNavigation
        // 버스가 정류장에 서 있는 동안 iPhone이 위치 받기를 멈추면 다음 정류장을 놓침.
        manager.pausesLocationUpdatesAutomatically = false
        readAuthorization()
    }

    var isAllowed: Bool { authorization == .authorizedWhenInUse || authorization == .authorizedAlways }
    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    func startForeground() {
        if authorization == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if isAllowed {
            manager.startUpdatingLocation()
        }
    }

    // 앱을 사용하는 동안 권한에서 뒤로 가도 위치를 받으려면 앞에 있을 때 이 셋을 켠 채 받기를 시작해야 함.
    // Info.plist UIBackgroundModes location, allowsBackgroundLocationUpdates, CLBackgroundActivitySession.
    // 파란 위치 표시는 이 권한에서 iPhone이 스스로 띄움(Apple 문서 showsBackgroundLocationIndicator).
    func startBackground() {
        manager.allowsBackgroundLocationUpdates = true
        backgroundSession = CLBackgroundActivitySession()
        manager.startUpdatingLocation()
    }

    func stopBackground() {
        backgroundSession?.invalidate()
        backgroundSession = nil
        manager.allowsBackgroundLocationUpdates = false
    }

    private func readAuthorization() {
        authorization = manager.authorizationStatus
        isPrecise = manager.accuracyAuthorization == .fullAccuracy
    }

    nonisolated func locationManagerDidChangeAuthorization(_: CLLocationManager) {
        MainActor.assumeIsolated {
            readAuthorization()
            if isAllowed { self.manager.startUpdatingLocation() }
            onAuthorization()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        MainActor.assumeIsolated {
            lastLocation = last
            onLocation(last.coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {}
}
