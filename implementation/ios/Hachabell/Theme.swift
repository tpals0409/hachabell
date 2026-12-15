// 하차벨 디자인 토큰. 값의 원천은 design-draft/design-system/tokens.css이고 여기는 그 값을 옮긴 것.
import CoreText
import SwiftUI
import UIKit

enum Palette {
    static let primary = Color(hex: 0x3182F6)
    static let onPrimary = Color(hex: 0xFFFFFF)
    static let primarySoft = Color(hex: 0xE8F3FF)
    static let surface = Color(hex: 0xFFFFFF)
    static let surface2 = Color(hex: 0xF2F4F6)
    static let text = Color(hex: 0x191F28)
    // 토스 #8b95a1은 대비 3.04:1. 흔들리는 버스에서 읽으려고 토스증권 #4e5968(7.11:1). 작업 기록 결정 A5
    static let muted = Color(hex: 0x4E5968)
    static let border = Color(hex: 0xE5E8EB)
    static let scrim = Color(red: 25 / 255, green: 31 / 255, blue: 40 / 255).opacity(0.5)
}

enum Radius {
    static let sm: CGFloat = 4
    static let md: CGFloat = 6
    static let button: CGFloat = 16
}

enum Space {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 6
    static let md: CGFloat = 8
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum Line {
    static let hairline: CGFloat = 1
    // 정류장 줄(ab/density B). tokens.css --row-min-height, --row-pad-y
    static let rowMinHeight: CGFloat = 64
    static let rowPadY: CGFloat = 20
}

// 세로 스테퍼(ab/stepper B). components.css .stepper의 값.
enum Stepper {
    static let rowLeading: CGFloat = 64
    static let lineX: CGFloat = 31
    static let lineWidth: CGFloat = 2
    static let dot: CGFloat = 14
    static let dotBorder: CGFloat = 2
    static var center: CGFloat { lineX + lineWidth / 2 }
}

// 아이콘(SF Symbols, D38). tokens.css --icon-md. 버튼 곁 아이콘과 내릴 정류장 벨(components.css .icon).
enum Icon {
    static let sm: CGFloat = 20
    static let md: CGFloat = 24
}

struct TextStyle {
    let size: CGFloat
    let lineHeight: CGFloat
    let semibold: Bool

    static let body = TextStyle(size: 16, lineHeight: 24, semibold: false)
    static let bodyStrong = TextStyle(size: 16, lineHeight: 24, semibold: true)
    // 흰 글자/primary 대비 3.71:1은 큰 글자(굵게 18.66px 이상)만 AA. 버튼 글자는 토스 h4
    static let button = TextStyle(size: 22, lineHeight: 33, semibold: true)
    static let title = TextStyle(size: 24, lineHeight: 36, semibold: true)
    // 남은 정류장 글의 숫자만(ab/emphasis B). tokens.css --text-count
    static let count = TextStyle(size: 56, lineHeight: 56, semibold: true)

    var postScriptName: String { semibold ? "Pretendard-SemiBold" : "Pretendard-Regular" }

    var uiFont: UIFont {
        UIFont(name: postScriptName, size: size)
            ?? .systemFont(ofSize: size, weight: semibold ? .semibold : .regular)
    }
}

extension View {
    func textStyle(_ style: TextStyle) -> some View {
        let leading = style.lineHeight - style.uiFont.lineHeight
        return font(Font(style.uiFont))
            .lineSpacing(leading)
            .padding(.vertical, leading / 2)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

enum Fonts {
    // Info.plist를 빌드 설정으로 만들어 UIAppFonts 배열을 넣을 수 없어 실행 때 등록.
    static func register() {
        for name in ["Pretendard-Regular", "Pretendard-SemiBold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "otf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
