// 탑승 기록. 알림 켜기, 하차 알림, 도착, 알림 끄기마다 Documents/ride-log.csv에 한 줄. 탑승 뒤 Mac에서 꺼내 읽음.
// 꺼내기: xcrun devicectl device copy from --device <기기 id> --domain-type appDataContainer
//   --domain-identifier app.hachabell.ios --source Documents/ride-log.csv --destination <Mac 파일>
import CoreLocation
import Foundation
import UIKit

struct RideLog {
    static let header = ["시각", "일", "현재 정류장", "내릴 정류장", "위도", "경도", "위치 오차 m", "위치 시각", "앱 상태", "잠김"]

    let url: URL

    static var standard: RideLog {
        RideLog(url: URL.documentsDirectory.appending(path: "ride-log.csv"))
    }

    @MainActor
    static func appState() -> String {
        switch UIApplication.shared.applicationState {
        case .active: "앞"
        case .background: "뒤"
        default: "비활성"
        }
    }

    static func timestamp(_ date: Date) -> String {
        date.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true, timeZone: .current))
    }

    static func row(event: String, current: String, goal: String, location: CLLocation?,
                    appState: String, locked: Bool, at date: Date) -> [String] {
        [
            timestamp(date), event, current, goal,
            location.map { String(format: "%.6f", $0.coordinate.latitude) } ?? "",
            location.map { String(format: "%.6f", $0.coordinate.longitude) } ?? "",
            location.map { String(format: "%.0f", $0.horizontalAccuracy) } ?? "",
            location.map { timestamp($0.timestamp) } ?? "",
            appState, locked ? "예" : "아니오",
        ]
    }

    static func line(_ fields: [String]) -> String {
        fields.map { field in
            field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" })
                ? "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : field
        }.joined(separator: ",") + "\n"
    }

    func append(_ fields: [String]) {
        let data = Data(Self.line(fields).utf8)
        // 화면이 잠긴 동안에도 써야 함. 보호 등급 complete면 잠긴 뒤 열리지 않음.
        guard let handle = try? FileHandle(forWritingTo: url) else {
            let first = Data(Self.line(Self.header).utf8) + data
            try? first.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return
        }
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: data)
    }

    func read() -> String {
        (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }
}
