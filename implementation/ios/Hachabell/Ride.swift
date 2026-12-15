import CoreLocation
import Observation
import UIKit

enum Screen: Hashable {
    case route, stop, riding, subwayGoal, subwayTrain, subwayRiding
}

// 버스와 지하철의 화면 글자. 용어집의 "현재 정류장"/"현재 역", "N정류장 전"/"N역 전"(D9, D41, D51, D65 (4)).
enum Mode {
    case bus, subway

    var unit: String { self == .bus ? "정류장" : "역" }
    var nowTag: String { "현재 \(unit)" }
    var goalTag: String { "내릴 \(unit)" }
    var arrived: String { "이번 \(unit)에서 내려요" }
    func before(_ count: Int) -> String { "\(count)\(unit) 전" }
}

enum Block: Equatable {
    case location, precise, notification

    var reason: String {
        switch self {
        case .location: "위치 권한"
        case .precise: "정확한 위치"
        case .notification: "알림 권한"
        }
    }

    var settingsURLString: String {
        self == .notification ? UIApplication.openNotificationSettingsURLString : UIApplication.openSettingsURLString
    }
}

func nearestStop(to coordinate: CLLocationCoordinate2D, in stops: [Stop]) -> Int {
    let here = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
    let distances = stops.map {
        here.distance(from: CLLocation(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude))
    }
    return distances.indices.min { distances[$0] < distances[$1] } ?? 0
}

@MainActor
@Observable
final class Ride {
    let mode: Mode
    private(set) var stops: [Stop]
    private(set) var screen: Screen = .route
    private(set) var current: Int?
    private(set) var goal: Int?
    private(set) var alertText: String?
    var block: Block?
    @ObservationIgnored var notify: (String) -> Void = { _ in }
    @ObservationIgnored var onStart: () -> Void = {}
    @ObservationIgnored var onFinish: () -> Void = {}
    @ObservationIgnored var onTurnOff: () -> Void = {}
    @ObservationIgnored var record: (String) -> Void = { _ in }
    @ObservationIgnored var checkPermissions: () async -> Block? = { nil }

    init(stops: [Stop] = Route470.stops, mode: Mode = .bus) {
        self.stops = stops
        self.mode = mode
    }

    var remaining: Int? {
        guard let goal, let current else { return nil }
        return goal - current
    }

    var canTurnOn: Bool { goal != nil && current != nil }

    func canPick(_ index: Int) -> Bool {
        guard stops.indices.contains(index) else { return false }
        guard let current else { return true }
        return index > current
    }

    func pickRoute() {
        screen = .stop
    }

    func pickRoute(stops: [Stop]) {
        self.stops = stops
        current = nil
        goal = nil
        block = nil
        screen = .stop
    }

    func pick(_ index: Int) {
        guard canPick(index) else { return }
        goal = index
    }

    func backToRoute() {
        goal = nil
        block = nil
        screen = .route
    }

    // 지하철: 탈 역과 내릴 역은 고르는 화면에서 정해 옴. 목록은 가는 차례로 놓인 역.
    func board(at current: Int, goal: Int) {
        guard stops.indices.contains(current), stops.indices.contains(goal), current < goal else { return }
        self.current = current
        self.goal = goal
        screen = .stop
    }

    // 지하철: 고른 열차가 닿은 역의 차례. 버스의 locate와 같이 뒤로 돌아가지 않음.
    func advance(to index: Int) {
        guard screen == .riding, let current, let goal, current < goal, index > current else { return }
        self.current = min(index, goal)
        arrive()
    }

    func locate(_ coordinate: CLLocationCoordinate2D) {
        let nearest = nearestStop(to: coordinate, in: stops)
        guard screen == .riding else {
            current = nearest
            if let goal, goal <= nearest { self.goal = nil }
            return
        }
        advance(to: nearest)
    }

    func turnOn() async {
        guard canTurnOn else { return }
        block = await checkPermissions()
        guard block == nil, canTurnOn else { return }
        onStart()
        screen = .riding
        record("알림 켜기")
        arrive()
    }

    func turnOff() {
        record("알림 끄기")
        alertText = nil
        goal = nil
        screen = .stop
        onFinish()
        onTurnOff()
    }

    func closeAlert() {
        alertText = nil
    }

    // 지하철 하차 알림 글은 내릴 역 이름과 "N역 전"(용어집 "N역 전", SR-26, SR-27).
    private func alertText(remaining: Int) -> String? {
        switch mode {
        case .bus: alertFor(remaining: remaining)
        case .subway: (1...2).contains(remaining) ? goal.map { "\(stops[$0].name) \(mode.before(remaining))" } : nil
        }
    }

    private func arrive() {
        guard let remaining else { return }
        if let text = alertText(remaining: remaining) {
            alertText = text
            notify(text)
            record(mode.before(remaining))
        }
        if remaining == 0 {
            record("도착")
            alertText = nil
            onFinish()
        }
    }
}

// 노선 고르기의 찾기. 버스 노선 번호와 지하철 역 이름을 함께 찾음. 자료는 BusAPI, SubwayAPI가 준 꼴만 읽음.
@MainActor
@Observable
final class RouteFinder {
    // 와이어프레임에 없는 글자. D65 (4)의 "위치를 못 받고 있어요" 꼴을 따른 후보. 사용자 확인 전.
    static let failedText = "노선 정보를 못 받고 있어요"

    var query = ""
    private(set) var results: [BusRoute] = []
    private(set) var stations: [SubwayStation] = []
    private(set) var failed = false
    private(set) var opening: String?
    @ObservationIgnored let api: BusAPI
    @ObservationIgnored let subway: SubwayAPI

    init(api: BusAPI = .standard, subway: SubwayAPI = .standard) {
        self.api = api
        self.subway = subway
    }

    func search() async {
        let query = query
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            results = []
            stations = []
            failed = false
            return
        }
        async let routes = Result(catching: { try await self.api.routes(matching: query) })
        async let found = Result(catching: { try await self.subway.stations(named: query) })
        let (busResult, subwayResult) = await (routes, found)
        guard query == self.query, !Task.isCancelled else { return }
        results = (try? busResult.get()) ?? []
        stations = (try? subwayResult.get()) ?? []
        failed = (try? busResult.get()) == nil || (try? subwayResult.get()) == nil
    }

    func open(_ route: BusRoute, in ride: Ride) async {
        guard opening == nil else { return }
        opening = route.id
        defer { opening = nil }
        do {
            let stops = try await api.stops(of: route)
            failed = false
            ride.pickRoute(stops: stops)
        } catch {
            failed = true
        }
    }

    func open(_ station: SubwayStation, in flow: SubwayFlow) async {
        guard opening == nil else { return }
        opening = station.id
        defer { opening = nil }
        do {
            try await flow.open(station)
            failed = false
        } catch {
            failed = true
        }
    }
}

extension Result where Failure == any Error {
    init(catching body: () async throws -> Success) async {
        do { self = .success(try await body()) } catch { self = .failure(error) }
    }
}
