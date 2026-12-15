// 지하철 흐름: 역 고르기(노선 고르기 화면의 찾기) → 내릴 역 고르기 → 열차 고르기 → 타고 가는 중(지하철).
// 배치는 design-draft/wireframe/subway-goal, subway-train, subway-riding a.html. 이동은 flow.md 연결 표 61~64행.
// 자료는 SubwayAPI가 준 SubwayStation, SubwayLine, TrainOption, TrainPosition만 읽음(D69).
import CoreLocation
import SwiftUI

enum SubwayStage {
    case goal, train, riding
}

@MainActor
@Observable
final class SubwayFlow {
    // 용어집 "열차 정보를 못 받고 있어요"(D65 (4)).
    static let failedText = "열차 정보를 못 받고 있어요"

    private(set) var line: SubwayLine?
    private(set) var sequence: [SubwayStation] = []
    private(set) var boarding: Int?
    private(set) var goal: Int?
    private(set) var stage: SubwayStage?
    private(set) var options: [TrainOption] = []
    private(set) var failed = false
    private(set) var ride: Ride?
    @ObservationIgnored private var trainNo: String?
    @ObservationIgnored private var poll: Task<Void, Never>?
    @ObservationIgnored let api: SubwayAPI
    @ObservationIgnored var configure: (Ride) -> Void = { _ in }

    // 열차 위치를 부르는 간격 30초(작업 기록 A22). 검사는 실행 인자 -subwayPollSeconds로 줄임.
    @ObservationIgnored let pollSeconds: Double

    init(api: SubwayAPI = .standard) {
        self.api = api
        let seconds = UserDefaults.standard.double(forKey: "subwayPollSeconds")
        pollSeconds = seconds > 0 ? seconds : 30
    }

    func open(_ station: SubwayStation) async throws {
        let line = try await api.line(station.line)
        let sequence = line.sequence(containing: station.code)
        guard let index = sequence.firstIndex(where: { $0.code == station.code }) else { throw SubwayAPIError.failed }
        self.line = line
        self.sequence = sequence
        boarding = index
        goal = nil
        options = []
        failed = false
        stage = .goal
    }

    func pickGoal(_ index: Int) async {
        guard let boarding, index != boarding, sequence.indices.contains(index) else { return }
        goal = index
        options = []
        failed = false
        stage = .train
        await loadTrains()
    }

    func loadTrains() async {
        guard let line, let boarding, let goal else { return }
        do {
            options = try await api.arrivals(at: sequence[boarding], line: line,
                                             direction: line.direction(increasing: goal > boarding))
            failed = false
        } catch {
            options = []
            failed = true
        }
    }

    func turnOn(_ option: TrainOption) async {
        guard let line, let boarding, let goal else { return }
        let forward = goal > boarding
        let ordered = forward ? sequence : sequence.reversed()
        let ride = Ride(
            stops: ordered.map { Stop(name: $0.name, arsId: line.statnId($0.code), coordinate: kCLLocationCoordinate2DInvalid) },
            mode: .subway)
        configure(ride)
        let start = ride.onStart, finish = ride.onFinish
        ride.onStart = { [weak self] in start(); self?.startPolling() }
        ride.onFinish = { [weak self] in finish(); self?.stopPolling() }
        ride.onTurnOff = { [weak self] in self?.backToGoal() }
        let count = sequence.count
        ride.board(at: forward ? boarding : count - 1 - boarding, goal: forward ? goal : count - 1 - goal)
        trainNo = option.trainNo
        self.ride = ride
        await ride.turnOn()
        if ride.screen == .riding { stage = .riding }
    }

    func backToGoal() {
        stopPolling()
        ride = nil
        goal = nil
        options = []
        failed = false
        stage = .goal
    }

    func close() {
        stopPolling()
        ride = nil
        line = nil
        sequence = []
        boarding = nil
        goal = nil
        stage = nil
    }

    private func startPolling() {
        poll?.cancel()
        poll = Task { [weak self] in
            while !Task.isCancelled {
                await self?.pollOnce()
                guard let seconds = self?.pollSeconds else { return }
                try? await Task.sleep(for: .seconds(seconds))
            }
        }
    }

    private func stopPolling() {
        poll?.cancel()
        poll = nil
    }

    func pollOnce() async {
        guard let line, let ride, let trainNo else { return }
        do {
            let positions = try await api.positions(of: line)
            failed = false
            guard let position = positions.first(where: { $0.trainNo == trainNo }),
                  let index = ride.stops.firstIndex(where: { $0.arsId == position.statnId }) else { return }
            ride.advance(to: index)
        } catch is CancellationError {
        } catch {
            failed = true
        }
    }
}

struct SubwayGoalScreen: View {
    let flow: SubwayFlow

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(flow.sequence.indices, id: \.self) { index in
                        Button { Task { await flow.pickGoal(index) } } label: {
                            StepRow(
                                name: flow.sequence[index].name,
                                tag: index == flow.boarding ? Mode.subway.nowTag : nil,
                                look: StepLook(isNow: index == flow.boarding, isGoal: index == flow.goal,
                                               isFirst: index == 0, isLast: index == flow.sequence.count - 1),
                                isDisabled: index == flow.boarding)
                        }
                        .buttonStyle(PressedRowStyle())
                        .disabled(index == flow.boarding)
                        .accessibilityIdentifier("sgoal-\(index)")
                        .id(index)
                    }
                }
            }
            .onAppear { if let boarding = flow.boarding { proxy.scrollTo(boarding, anchor: .center) } }
        }
    }
}

struct SubwayTrainScreen: View {
    let flow: SubwayFlow

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if flow.failed {
                    FailedNotice(text: SubwayFlow.failedText)
                }
                let coming = flow.options.filter { !$0.departed }
                ForEach(Array(flow.options.enumerated()), id: \.element.id) { offset, option in
                    if offset == 0 || flow.options[offset - 1].destination != option.destination {
                        Text("\(option.destination)행")
                            .textStyle(.bodyStrong)
                            .foregroundStyle(Palette.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, Space.lg)
                            .padding(.bottom, Space.md)
                            .padding(.horizontal, Space.xl)
                    }
                    TrainRow(
                        label: option.departed ? "방금 출발" : (coming.first == option ? "이번" : "다음"),
                        minutes: option.departed || option.seconds <= 0 ? nil : max(1, option.seconds / 60),
                        trainNo: option.trainNo,
                        onTurnOn: { Task { await flow.turnOn(option) } })
                    .accessibilityIdentifier("train-row-\(offset)")
                }
            }
        }
    }
}

// 열차 줄(subway-train/a.html .row, .chip). 줄 끝의 알림 켜기를 누르면 그 열차로 켬.
struct TrainRow: View {
    let label: String
    let minutes: Int?
    let trainNo: String
    let onTurnOn: () -> Void

    var body: some View {
        HStack(spacing: Space.md) {
            HStack(spacing: Space.lg) {
                Image(systemName: "tram.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Icon.md, height: Icon.md)
                    .foregroundStyle(Palette.muted)
                    .accessibilityHidden(true)
                HStack(spacing: Space.sm) {
                    Text(label).foregroundStyle(Palette.text)
                    if let minutes { Text("\(minutes)분").foregroundStyle(Palette.muted) }
                }
                .textStyle(.body)
            }
            Spacer(minLength: Space.md)
            Button(action: onTurnOn) {
                IconLabel(text: "알림 켜기", systemName: "bell.fill")
                    .textStyle(.bodyStrong)
                    .foregroundStyle(Palette.onPrimary)
                    .padding(.vertical, Space.md)
                    .padding(.horizontal, Space.lg)
                    .frame(minHeight: 44)
                    .background(Palette.primary, in: RoundedRectangle(cornerRadius: Radius.button))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("train-\(trainNo)")
        }
        .padding(.vertical, Line.rowPadY)
        .padding(.horizontal, Space.xl)
        .frame(maxWidth: .infinity, minHeight: Line.rowMinHeight, alignment: .leading)
        .padding(.bottom, Line.hairline)
        .background(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: Line.hairline) }
        .accessibilityElement(children: .contain)
    }
}

struct FailedNotice: View {
    let text: String

    var body: some View {
        Text(text)
            .textStyle(.bodyStrong)
            .foregroundStyle(Palette.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.xl)
            .padding(.vertical, Space.md)
            .accessibilityIdentifier("failed")
    }
}
