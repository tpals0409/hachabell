// 앱이 부르는 곳은 중계 서버 하나(docs/requirements.md 5-2절). 원 API의 주소와 인증키는 앱에 두지 않음.
// 바탕 주소는 Config/Hachabell.xcconfig의 RELAY_BASE 한 줄에서 바꿈. 검사는 실행 인자 -relayBase로 바꿈.
import Foundation

enum Relay {
    static var base: String {
        UserDefaults.standard.string(forKey: "relayBase")
            ?? (Bundle.main.object(forInfoDictionaryKey: "RelayBase") as? String) ?? ""
    }

    // 중계 서버는 200이 아니면 실패(400, 404, 502, 503). 본문은 원 API의 JSON 꼴 그대로.
    static func get(_ base: String, _ path: String, _ query: [String: String], session: URLSession) async throws -> Data? {
        guard var components = URLComponents(string: base + path) else { return nil }
        components.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = components.url else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return data
    }
}
