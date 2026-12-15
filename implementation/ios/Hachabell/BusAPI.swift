// 버스 자료를 받는 곳은 이 파일 하나. 밖에는 BusRoute와 Stop만 내놓음. 응답 칸 이름은 이 파일 밖에서 읽지 않음.
// 자료: 중계 서버 R1 /v1/bus/routes, R2 /v1/bus/stations(docs/requirements.md 5-2절). 본문은 서울특별시_노선정보조회의
// getBusRouteList, getStaionByRoute 꼴 그대로.
import CoreLocation
import Foundation

struct BusRoute: Hashable, Identifiable {
    let routeId: String
    let number: String
    let towards: String
    let direction: Int
    var id: String { "\(routeId)-\(direction)" }
}

enum BusAPIError: Error {
    case failed
}

struct BusAPI: Sendable {
    let base: String
    var session: URLSession = .shared

    static var standard: BusAPI { BusAPI(base: Relay.base) }

    func routes(matching number: String) async throws -> [BusRoute] {
        let query = number.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let items: [RouteItem] = try await fetch("/v1/bus/routes", ["number": query])
        return Self.routes(from: items, query: query)
    }

    func stops(of route: BusRoute) async throws -> [Stop] {
        let items: [StationItem] = try await fetch("/v1/bus/stations", ["routeId": route.routeId])
        let stops = Self.stops(from: items, direction: route.direction)
        guard !stops.isEmpty else { throw BusAPIError.failed }
        return stops
    }

    private func fetch<Item: Decodable>(_ path: String, _ query: [String: String]) async throws -> [Item] {
        guard let data = try await Relay.get(base, path, query, session: session) else { throw BusAPIError.failed }
        let body = try JSONDecoder().decode(Body<Item>.self, from: data)
        // headerCd 0 정상, 4 결과 없음. 그 밖은 원 API의 키 오류와 서버 오류.
        switch body.msgHeader.headerCd {
        case "0", "4": return body.msgBody?.itemList ?? []
        default: throw BusAPIError.failed
        }
    }

    // 노선마다 방면 둘. 정류장 응답의 첫 방향 구간이 종점(edStationNm) 쪽, 둘째가 기점(stStationNm) 쪽.
    // 가정. 470, 273, 7016, 6512의 2026-12-15 응답에서 확인.
    static func routes(from items: [RouteItem], query: String) -> [BusRoute] {
        let sorted = items.enumerated().sorted { a, b in
            let ea = a.element.busRouteNm == query, eb = b.element.busRouteNm == query
            return ea != eb ? ea : a.offset < b.offset
        }.map(\.element)
        return sorted.flatMap { item -> [BusRoute] in
            let first = BusRoute(routeId: item.busRouteId, number: item.busRouteNm, towards: item.edStationNm, direction: 0)
            guard item.stStationNm != item.edStationNm else { return [first] }
            return [first, BusRoute(routeId: item.busRouteId, number: item.busRouteNm, towards: item.stStationNm, direction: 1)]
        }
    }

    // 방향 칸이 같은 정류장이 이어진 구간 하나가 방면 하나. 구간 뒤 첫 정류장(회차한 종점)까지 넣음(작업 기록 A11).
    // 이름에 "(가상)"이 들거나 arsId가 빈 정류장은 서지 않는 점이라 뺌.
    static func stops(from items: [StationItem], direction: Int) -> [Stop] {
        let real = items.filter { !$0.stationNm.contains("(가상)") && !$0.arsId.trimmingCharacters(in: .whitespaces).isEmpty }
        var runs: [[StationItem]] = []
        for item in real {
            if let last = runs.last?.last, last.direction == item.direction {
                runs[runs.count - 1].append(item)
            } else {
                runs.append([item])
            }
        }
        guard runs.indices.contains(direction) else { return [] }
        var run = runs[direction]
        if let next = runs.dropFirst(direction + 1).first?.first { run.append(next) }
        return run.compactMap { item in
            guard let lat = Double(item.gpsY), let lon = Double(item.gpsX) else { return nil }
            return Stop(name: item.stationNm, arsId: item.arsId, coordinate: .init(latitude: lat, longitude: lon))
        }
    }

    struct Body<Item: Decodable>: Decodable {
        struct Header: Decodable { let headerCd: String }
        struct Content: Decodable { let itemList: [Item]? }
        let msgHeader: Header
        let msgBody: Content?
    }

    struct RouteItem: Decodable {
        let busRouteId: String
        let busRouteNm: String
        let stStationNm: String
        let edStationNm: String
    }

    struct StationItem: Decodable {
        let stationNm: String
        let arsId: String
        let direction: String
        let gpsX: String
        let gpsY: String
    }
}
