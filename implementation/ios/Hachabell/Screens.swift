// 화면 셋. 배치는 design-draft/wireframe/의 route, stop, riding a.html. 이동은 flow.md의 연결 표.
import SwiftUI
import UIKit

struct RootView: View {
    @State private var ride = Ride()
    @State private var subway = SubwayFlow()
    @State private var tracker = LocationTracker()
    @State private var notifier = Notifier()

    // 화면 쌓기. 노선 고르기가 바닥이고 고르는 화면은 iOS 표준 뒤로 가기로 돌아감(작업 기록 A21).
    // 타고 가는 중은 뒤로 가기를 숨기고 알림 끄기로만 돌아감.
    private var path: [Screen] {
        switch ride.screen {
        case .stop: return [.stop]
        case .riding: return [.stop, .riding]
        default: break
        }
        switch subway.stage {
        case .goal: return [.subwayGoal]
        case .train: return [.subwayGoal, .subwayTrain]
        case .riding: return [.subwayGoal, .subwayRiding]
        case nil: return []
        }
    }

    private var pathBinding: Binding<[Screen]> {
        Binding(get: { path }, set: { newPath in
            guard newPath.count < path.count else { return }
            if ride.screen == .stop {
                ride.backToRoute()
            } else if newPath.isEmpty {
                subway.close()
            } else if subway.stage == .train {
                subway.backToGoal()
            }
        })
    }

    private var activeAlert: (text: String, close: () -> Void)? {
        if let text = ride.alertText { return (text, ride.closeAlert) }
        if let sub = subway.ride, let text = sub.alertText { return (text, sub.closeAlert) }
        return nil
    }

    var body: some View {
        ZStack {
            Palette.surface.ignoresSafeArea()
            NavigationStack(path: pathBinding) {
                RouteScreen(ride: ride, subway: subway)
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: Screen.self) { screen in
                        destination(screen)
                            .background(Palette.surface)
                            .toolbarRole(.editor)
                            .toolbarBackground(Palette.surface, for: .navigationBar)
                    }
            }
            // 목록이 상태 막대 밑으로 그려지지 않게 안전 영역 안으로 자름. 상태 막대 바탕은 위의 surface.
            .clipped()
            if let alert = activeAlert {
                AlertCard(text: alert.text, onClose: alert.close)
            }
        }
        .preferredColorScheme(.light)
        .onAppear(perform: connect)
        .onChange(of: ride.screen) { _, screen in
            if screen == .stop { tracker.startForeground() }
        }
        // 지하철도 같은 위치 권한 창(D72). 거절해도 지하철 흐름은 막지 않음.
        .onChange(of: subway.stage) { _, stage in
            if stage == .goal { tracker.startForeground() }
        }
    }

    @ViewBuilder
    private func destination(_ screen: Screen) -> some View {
        switch screen {
        case .stop: StopScreen(ride: ride)
        case .riding: RidingScreen(ride: ride).navigationBarBackButtonHidden(true)
        case .subwayGoal: SubwayGoalScreen(flow: subway)
        case .subwayTrain: SubwayTrainScreen(flow: subway)
        case .subwayRiding:
            if let sub = subway.ride {
                RidingScreen(ride: sub, notice: subway.failed ? SubwayFlow.failedText : nil)
                    .navigationBarBackButtonHidden(true)
            }
        case .route: EmptyView()
        }
    }

    private func connect() {
        let ride = ride, tracker = tracker, notifier = notifier
        tracker.onLocation = { ride.locate($0) }
        tracker.onAuthorization = {
            if tracker.isDenied {
                ride.block = .location
            } else if ride.block == .location {
                ride.block = nil
            }
        }
        ride.notify = notifier.post
        let log = RideLog.standard
        subway.configure = { sub in
            sub.notify = notifier.post
            // D72: 화면이 꺼진 동안 앱을 살려 두려고 버스와 같은 위치 따라가기를 켬.
            // 현재 역은 열차 위치 API로만 정함(tracker.onLocation은 지하철 Ride에 잇지 않음).
            sub.onStart = tracker.startBackground
            sub.onFinish = tracker.stopBackground
            sub.record = { event in
                log.append(RideLog.row(
                    event: event,
                    current: sub.current.map { sub.stops[$0].name } ?? "",
                    goal: sub.goal.map { sub.stops[$0].name } ?? "",
                    location: tracker.lastLocation,
                    appState: RideLog.appState(),
                    locked: !UIApplication.shared.isProtectedDataAvailable,
                    at: .now))
            }
            sub.checkPermissions = {
                switch await notifier.status() {
                case .notDetermined: return await notifier.request() ? nil : .notification
                case .denied: return .notification
                default: return nil
                }
            }
        }
        ride.onStart = tracker.startBackground
        ride.onFinish = tracker.stopBackground
        ride.record = { event in
            let app = UIApplication.shared
            log.append(RideLog.row(
                event: event,
                current: ride.current.map { ride.stops[$0].name } ?? "",
                goal: ride.goal.map { ride.stops[$0].name } ?? "",
                location: tracker.lastLocation,
                appState: RideLog.appState(),
                locked: !app.isProtectedDataAvailable,
                at: .now))
        }
        ride.checkPermissions = {
            if !tracker.isAllowed { return .location }
            if !tracker.isPrecise { return .precise }
            switch await notifier.status() {
            case .notDetermined: return await notifier.request() ? nil : .notification
            case .denied: return .notification
            default: return nil
            }
        }
    }
}

struct RouteScreen: View {
    let ride: Ride
    let subway: SubwayFlow
    @State private var finder = RouteFinder()

    var body: some View {
        VStack(spacing: 0) {
            NumberField(label: "노선 번호, 역 이름", text: $finder.query)
            if finder.failed {
                FailedNotice(text: RouteFinder.failedText)
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(finder.results) { route in
                        Button { Task { await finder.open(route, in: ride) } } label: {
                            RouteRow(icon: "bus.fill", main: route.number, sub: "\(route.towards) 방면")
                        }
                        .buttonStyle(PressedRowStyle())
                        .disabled(finder.opening != nil)
                        .accessibilityIdentifier("route-\(route.number)-\(route.direction)")
                    }
                    ForEach(finder.stations) { station in
                        Button { Task { await finder.open(station, in: subway) } } label: {
                            RouteRow(icon: "tram.fill", main: station.name, sub: station.lineName)
                        }
                        .buttonStyle(PressedRowStyle())
                        .disabled(finder.opening != nil)
                        .accessibilityIdentifier("station-\(station.name)-\(station.lineName)")
                    }
                }
            }
        }
        // 글자를 칠 때마다 부르지 않게 멈춘 뒤 0.3초에 찾음. 새 글자가 오면 앞 찾기는 취소됨.
        .task(id: finder.query) {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await finder.search()
        }
    }
}

struct StopScreen: View {
    let ride: Ride

    var body: some View {
        VStack(spacing: 0) {
            if let block = ride.block {
                BlockNotice(reason: block.reason, settingsURLString: block.settingsURLString)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(ride.stops.indices, id: \.self) { index in
                            Button { ride.pick(index) } label: {
                                StepRow(
                                    name: ride.stops[index].name, tag: tag(index), look: look(index),
                                    isDisabled: !ride.canPick(index)
                                )
                            }
                            .buttonStyle(PressedRowStyle())
                            .disabled(!ride.canPick(index))
                            .accessibilityAddTraits(index == ride.goal ? .isSelected : [])
                            .accessibilityIdentifier("stop-\(index)")
                            .id(index)
                        }
                    }
                }
                .onChange(of: ride.current, initial: true) { old, current in
                    if old == nil, let current { proxy.scrollTo(current, anchor: .top) }
                }
            }
            Foot {
                Button { Task { await ride.turnOn() } } label: {
                    IconLabel(text: "알림 켜기", systemName: "bell.fill")
                }
                    .buttonStyle(BigButtonStyle(kind: .primary))
                    .disabled(!ride.canTurnOn)
            }
        }
    }

    private func tag(_ index: Int) -> String? {
        if index == ride.current { return ride.mode.nowTag }
        if index == ride.goal { return ride.mode.goalTag }
        return nil
    }

    private func look(_ index: Int) -> StepLook {
        StepLook(
            isPast: ride.current.map { index < $0 } ?? false,
            isNow: index == ride.current,
            isGoal: index == ride.goal,
            isFirst: index == 0,
            isLast: index == ride.stops.count - 1
        )
    }
}

struct BlockNotice: View {
    let reason: String
    let settingsURLString: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            Text(reason)
                .textStyle(.bodyStrong)
                .foregroundStyle(Palette.text)
                .accessibilityIdentifier("block-reason")
            Button("설정 열기") {
                if let url = URL(string: settingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(BigButtonStyle(kind: .secondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.lg)
        .background(Palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Palette.border).frame(height: Line.hairline)
        }
    }
}

struct RidingScreen: View {
    let ride: Ride
    var notice: String?
    @State private var goalFrame = CGRect.zero
    @State private var viewport: CGFloat = 0
    private let listSpace = "ride-list"
    private var isGoalPinned: Bool { goalFrame.minY < 0 || goalFrame.maxY > viewport }

    var body: some View {
        if let goal = ride.goal, let current = ride.current, let remaining = ride.remaining {
            VStack(spacing: 0) {
                RemainingBlock(mode: ride.mode, goalName: ride.stops[goal].name, remaining: remaining)
                if let notice { FailedNotice(text: notice) }
                ScrollViewReader { proxy in
                    ScrollView {
                        // 내릴 정류장 줄의 자리를 늘 재려고 Lazy가 아닌 VStack(45줄).
                        VStack(spacing: 0) {
                            ForEach(ride.stops.indices, id: \.self) { index in
                                row(index, current: current, goal: goal)
                                    .id(index)
                                    .accessibilityIdentifier("ride-\(index)")
                                    // 고정된 줄이 보이는 동안 목록 안의 내릴 정류장 줄은 읽지 않음(A19. 한 번만 읽힘).
                                    .accessibilityHidden(index == goal && isGoalPinned)
                                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(listSpace)) } action: {
                                        if index == goal { goalFrame = $0 }
                                    }
                            }
                        }
                    }
                    .coordinateSpace(name: listSpace)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewport = $0 }
                    // 내릴 정류장 줄을 보이는 끝에 고정(ab/riding-dest B, D43). 아래에 있으면 아래 끝, 지나치면 위 끝.
                    .overlay(alignment: goalFrame.minY < 0 ? .top : .bottom) {
                        if isGoalPinned {
                            row(goal, current: current, goal: goal)
                                .background(Palette.surface)
                                .overlay(alignment: .top) { Rectangle().fill(Palette.border).frame(height: Line.hairline) }
                                .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: Line.hairline) }
                                .accessibilityIdentifier("goal-pinned")
                        }
                    }
                    // 가운데로: 아래 끝에 두면 고정된 내릴 정류장 줄에 현재 줄이 가려짐(S2-T6 재생에서 찾음).
                    .onChange(of: current, initial: true) { _, current in
                        proxy.scrollTo(current, anchor: .center)
                    }
                }
                if remaining > 0 {
                    Foot {
                        Button(action: ride.turnOff) {
                            IconLabel(text: "알림 끄기", systemName: "bell.slash.fill")
                        }
                        .buttonStyle(BigButtonStyle(kind: .secondary))
                    }
                }
            }
        }
    }

    private func row(_ index: Int, current: Int, goal: Int) -> StepRow {
        StepRow(
            name: ride.stops[index].name,
            tag: tag(index, current: current, goal: goal),
            look: StepLook(
                isPast: index < current, isNow: index == current, isGoal: index == goal,
                isFirst: index == 0, isLast: index == ride.stops.count - 1
            )
        )
    }

    private func tag(_ index: Int, current: Int, goal: Int) -> String? {
        if index == current { return ride.mode.nowTag }
        if index == goal { return ride.mode.goalTag }
        return nil
    }
}
