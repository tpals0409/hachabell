// 지하철 자료를 받는 곳은 이 파일 하나. 밖에는 SubwayStation, SubwayLine, TrainOption, TrainPosition만 내놓음.
// 응답 칸 이름은 이 파일 밖에서 읽지 않음.
// 자료: 중계 서버 R3 /v1/subway/stations, R4 /v1/subway/positions, R5 /v1/subway/arrivals(docs/requirements.md 5-2절).
// 본문은 SearchSTNBySubwayLineInfo, realtimePosition, realtimeStationArrival 꼴 그대로.
import Foundation

struct SubwayStation: Hashable, Identifiable {
    let name: String
    let line: String
    let code: String
    var id: String { "\(line)-\(code)" }
    var lineName: String { SubwayAPI.lineName(line) }
}

struct SubwayLine {
    let line: String
    let stations: [SubwayStation]

    var subwayId: String { "100" + line.prefix(2).dropFirst() }

    // 역 번호(FR_CODE) 차례가 노선의 차례. 숫자만인 번호가 본선, "211-1"은 211에서 갈라진 지선,
    // "P549"는 본선 548에서 갈라진 지선. 2026-12-15 1~9호선 열차 위치 두 번(60초 사이)으로 확인한 가정.
    func sequence(containing code: String) -> [SubwayStation] {
        let main = stations.filter { Int($0.code) != nil }.sorted { Int($0.code)! < Int($1.code)! }
        if main.contains(where: { $0.code == code }) { return main }
        let byCode = Dictionary(stations.map { ($0.code, $0) }, uniquingKeysWith: { a, _ in a })
        if let dash = code.firstIndex(of: "-") {
            let root = String(code[..<dash])
            let branch = stations.filter { $0.code.hasPrefix(root + "-") }
                .sorted { $0.code.localizedStandardCompare($1.code) == .orderedAscending }
            return (byCode[root].map { [$0] } ?? []) + branch
        }
        let pLine = stations.filter { $0.code.hasPrefix("P") && !$0.code.contains("-") }
            .sorted { $0.code.localizedStandardCompare($1.code) == .orderedAscending }
        guard let first = pLine.first, let number = Int(first.code.dropFirst()) else { return [] }
        return (byCode[String(number - 1)].map { [$0] } ?? []) + pLine
    }

    // 열차 위치의 방향 칸(updnLine). 역 번호가 커지는 쪽이 2호선은 "0"(내선), 그 밖은 "1"(하행).
    // 2026-12-15 1~9호선 열차 위치 두 번으로 확인. scratchpad/s2t6/check_order.py.
    func direction(increasing: Bool) -> String {
        (line == "02호선") == increasing ? "0" : "1"
    }

    // 역 번호를 열차 위치의 statnId 끝 여섯 자리로. "647" → "000647", "234-3" → "002343",
    // "P549" → "080549", "P157-1" → "801571". 2026-12-15 응답에서 맞춘 꼴.
    func statnId(_ code: String) -> String {
        let digits = code.filter(\.isNumber)
        let tail: String
        if code.hasPrefix("P") {
            tail = (code.contains("-") ? "80" : "08") + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
        } else {
            tail = String(repeating: "0", count: max(0, 6 - digits.count)) + digits
        }
        return subwayId + tail
    }
}

struct TrainOption: Hashable, Identifiable {
    let trainNo: String
    let destination: String
    let seconds: Int
    let departed: Bool
    var id: String { trainNo }
}

struct TrainPosition: Hashable {
    let trainNo: String
    let statnId: String
}

enum SubwayAPIError: Error {
    case failed
}

struct SubwayAPI: Sendable {
    static let lines = (1...9).map { "0\($0)호선" }

    let base: String
    var session: URLSession = .shared

    static var standard: SubwayAPI { SubwayAPI(base: Relay.base) }

    static func lineName(_ line: String) -> String {
        line.hasPrefix("0") ? String(line.dropFirst()) : line
    }

    // 괄호 속 부역명을 뺀 이름(SR-29). "대흥(서강대앞)" → "대흥".
    static func plainName(_ name: String) -> String {
        name.replacingOccurrences(of: #"\s*\(.*?\)"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    func stations(named name: String) async throws -> [SubwayStation] {
        let query = name.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        return try await stationList(["name": query])
    }

    func line(_ line: String) async throws -> SubwayLine {
        let stations = try await stationList(["line": line])
        guard !stations.isEmpty else { throw SubwayAPIError.failed }
        return SubwayLine(line: line, stations: stations)
    }

    func arrivals(at station: SubwayStation, line: SubwayLine, direction: String) async throws -> [TrainOption] {
        let data = try await get("/v1/subway/arrivals", ["station": station.name])
        let body = try JSONDecoder().decode(ArrivalBody.self, from: data)
        try check(body.errorMessage?.code ?? body.code)
        let items = (body.realtimeArrivalList ?? [])
            .filter { $0.subwayId == line.subwayId && Self.updn($0.updnLine) == direction }
            .sorted { $0.ordkey < $1.ordkey }
        return Self.options(from: items)
    }

    func positions(of line: SubwayLine) async throws -> [TrainPosition] {
        let data = try await get("/v1/subway/positions", ["line": Self.lineName(line.line)])
        let body = try JSONDecoder().decode(PositionBody.self, from: data)
        try check(body.errorMessage?.code ?? body.code)
        return (body.realtimePositionList ?? []).map { TrainPosition(trainNo: $0.trainNo, statnId: $0.statnId) }
    }

    // 열차 고르기의 줄: 방금 출발(arvlCd 2 "출발") 하나, 나머지 둘이 이번과 다음(ordkey 차례). docs flow-subway 2절.
    static func options(from items: [ArrivalItem]) -> [TrainOption] {
        let departed = items.first { $0.arvlCd == "2" }
        let coming = items.filter { $0.arvlCd != "2" }.prefix(2)
        return ([departed].compactMap { $0 } + coming).map {
            TrainOption(trainNo: $0.btrainNo, destination: plainName($0.bstatnNm),
                        seconds: Int($0.barvlDt) ?? 0, departed: $0.arvlCd == "2")
        }
    }

    static func updn(_ text: String) -> String {
        text == "하행" || text == "외선" ? "1" : "0"
    }

    private func stationList(_ query: [String: String]) async throws -> [SubwayStation] {
        let data = try await get("/v1/subway/stations", query)
        let body = try JSONDecoder().decode(ListBody.self, from: data)
        guard let list = body.SearchSTNBySubwayLineInfo else {
            // 결과 없음은 INFO-200. 그 밖의 코드는 키 오류와 서버 오류.
            if body.RESULT?.CODE == "INFO-200" { return [] }
            throw SubwayAPIError.failed
        }
        guard list.RESULT.CODE == "INFO-000" else { throw SubwayAPIError.failed }
        return list.row.filter { Self.lines.contains($0.LINE_NUM) }
            .map { SubwayStation(name: Self.plainName($0.STATION_NM), line: $0.LINE_NUM, code: $0.FR_CODE) }
    }

    private func check(_ code: String?) throws {
        switch code {
        case "INFO-000": return
        case "INFO-200": return
        default: throw SubwayAPIError.failed
        }
    }

    private func get(_ path: String, _ query: [String: String]) async throws -> Data {
        guard let data = try await Relay.get(base, path, query, session: session) else { throw SubwayAPIError.failed }
        return data
    }

    struct Result: Decodable { let CODE: String }
    struct ListBody: Decodable {
        struct List: Decodable { let RESULT: Result; let row: [Row] }
        struct Row: Decodable { let STATION_NM: String; let LINE_NUM: String; let FR_CODE: String }
        let SearchSTNBySubwayLineInfo: List?
        let RESULT: Result?
    }

    struct Status: Decodable { let code: String }
    struct ArrivalItem: Decodable {
        let subwayId: String
        let updnLine: String
        let btrainNo: String
        let bstatnNm: String
        let barvlDt: String
        let arvlCd: String
        let ordkey: String
    }
    struct ArrivalBody: Decodable {
        let errorMessage: Status?
        let code: String?
        let realtimeArrivalList: [ArrivalItem]?
    }
    struct PositionItem: Decodable { let trainNo: String; let statnId: String }
    struct PositionBody: Decodable {
        let errorMessage: Status?
        let code: String?
        let realtimePositionList: [PositionItem]?
    }
}
