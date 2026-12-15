// 하차벨 컴포넌트. design-draft/design-system/components.css의 목록 줄, 버튼, 남은 정류장, 하차 알림.
import SwiftUI

// 노선 줄. components.css .row(줄 아래 선 1px).
// 노선 줄. 방면마다 한 줄(route/a.html .row .lead).
struct RouteRow: View {
    let icon: String
    let main: String
    let sub: String

    var body: some View {
        HStack(spacing: Space.lg) {
            Image(systemName: icon)
                .resizable()
                .scaledToFit()
                .frame(width: Icon.md, height: Icon.md)
                .foregroundStyle(Palette.muted)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(main).textStyle(.body).foregroundStyle(Palette.text)
                Text(sub).textStyle(.body).foregroundStyle(Palette.muted)
            }
        }
        .padding(.vertical, Line.rowPadY)
        .padding(.horizontal, Space.xl)
        .frame(maxWidth: .infinity, minHeight: Line.rowMinHeight, alignment: .leading)
        .padding(.bottom, Line.hairline)
        .background(alignment: .bottom) {
            Rectangle().fill(Palette.border).frame(height: Line.hairline)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// 노선 번호 칸(route/a.html .field).
struct NumberField: View {
    let label: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).textStyle(TextStyle(size: 14, lineHeight: 21, semibold: false)).foregroundStyle(Palette.muted)
            HStack(spacing: Space.md) {
                Image(systemName: "magnifyingglass")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Icon.sm, height: Icon.sm)
                    .foregroundStyle(Palette.muted)
                    .accessibilityHidden(true)
                TextField("", text: $text)
                    .textStyle(.body)
                    .foregroundStyle(Palette.text)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier("route-number")
            }
        }
        .padding(Space.lg)
        .background(Palette.surface2, in: RoundedRectangle(cornerRadius: Radius.md))
        .padding(.vertical, Space.md)
        .padding(.horizontal, Space.xl)
    }
}

struct StepLook {
    var isPast = false
    var isNow = false
    var isGoal = false
    var isFirst = false
    var isLast = false

    var isStrong: Bool { isNow || isGoal }
}

// 정류장 줄을 세로 스테퍼로 그림. components.css .stepper .row.
// 버스 자리는 현재 정류장의 점 위에만(점 사이에 그리지 않음).
struct StepRow: View {
    let name: String
    var tag: String?
    var look = StepLook()
    var isDisabled = false

    var body: some View {
        HStack(spacing: Space.md) {
            Text(name)
                .textStyle(look.isStrong ? .bodyStrong : .body)
                .foregroundStyle(look.isPast || isDisabled ? Palette.muted : Palette.text)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if let tag {
                Text(tag)
                    .textStyle(.body)
                    .foregroundStyle(Palette.muted)
                    .fixedSize()
            }
        }
        .padding(.vertical, Line.rowPadY)
        .padding(.leading, Stepper.rowLeading)
        .padding(.trailing, Space.xl)
        .frame(maxWidth: .infinity, minHeight: Line.rowMinHeight, alignment: .leading)
        .background(alignment: .leading) {
            VStack(spacing: 0) {
                Rectangle().fill(look.isFirst ? .clear : Palette.border)
                Rectangle().fill(look.isLast ? .clear : Palette.border)
            }
            .frame(width: Stepper.lineWidth)
            .padding(.leading, Stepper.lineX)
        }
        .overlay(alignment: .leading) {
            dot.frame(width: Icon.md, height: Icon.md)
                .padding(.leading, Stepper.center - Icon.md / 2)
        }
        .contentShape(Rectangle())
    }

    // 내릴 정류장은 파란 벨(ab/identity B, D52. 정류장 고르기의 고른 줄도 A15).
    // 내릴 정류장에 닿은 때(현재이면서 내릴 정류장)도 벨. components.css 규칙 차례와 같음.
    @ViewBuilder private var dot: some View {
        if look.isGoal {
            Image(systemName: "bell.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.primary)
                .frame(width: Icon.md, height: Icon.md)
                .background(Circle().fill(Palette.surface))
                .accessibilityHidden(true)
        } else if look.isNow {
            Circle().fill(Palette.primary).frame(width: Stepper.dot, height: Stepper.dot)
        } else if look.isPast {
            Circle().fill(Palette.border).frame(width: Stepper.dot, height: Stepper.dot)
        } else {
            Circle().fill(Palette.surface)
                .overlay(Circle().strokeBorder(Palette.muted, lineWidth: Stepper.dotBorder))
                .frame(width: Stepper.dot, height: Stepper.dot)
        }
    }
}

struct PressedRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Palette.surface2 : .clear)
    }
}

enum BigButtonKind {
    case primary, secondary
}

struct BigButtonStyle: ButtonStyle {
    let kind: BigButtonKind
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textStyle(.button)
            .frame(maxWidth: .infinity)
            .padding(Space.lg)
            .foregroundStyle(foreground)
            .background(background, in: RoundedRectangle(cornerRadius: Radius.button))
            .brightness(configuration.isPressed && isEnabled ? -0.08 : 0)
    }

    private var background: Color {
        guard isEnabled else { return Palette.surface2 }
        return kind == .primary ? Palette.primary : Palette.surface2
    }

    private var foreground: Color {
        guard isEnabled else { return Palette.muted }
        return kind == .primary ? Palette.onPrimary : Palette.text
    }
}

// 글자 곁 아이콘(components.css .with-icon). 아이콘은 글자 색을 따르고 읽기 도구에는 글자만.
struct IconLabel: View {
    let text: String
    let systemName: String

    var body: some View {
        HStack(spacing: Space.md) {
            Image(systemName: systemName)
                .resizable()
                .scaledToFit()
                .frame(width: Icon.md, height: Icon.md)
                .accessibilityHidden(true)
            Text(text)
        }
    }
}

struct Foot<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content.padding(Space.xl).background(Palette.surface)
    }
}

// 타고 가는 중의 위쪽 글(ab/riding-head B, D41): 내릴 정류장 이름을 위에 크게, 그 아래 "5정류장 전".
struct RemainingBlock: View {
    let mode: Mode
    let goalName: String
    let remaining: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(goalName)
                .textStyle(.title)
                .foregroundStyle(Palette.text)
                .accessibilityIdentifier("goal-name")
            // 내릴 정류장에 닿은 때(0)는 숫자 자리에 "이번 정류장에서 내려요"(A19). 크기는 "정류장 전"과 같은 title.
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                if remaining == 0 {
                    Text(mode.arrived).textStyle(.title)
                } else {
                    Text("\(remaining)").textStyle(.count)
                    Text("\(mode.unit) 전").textStyle(.title)
                }
            }
            .foregroundStyle(Palette.text)
            .padding(.top, Space.md)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(remaining == 0 ? mode.arrived : mode.before(remaining))
            .accessibilityAddTraits(.isStaticText)
            .accessibilityIdentifier("count")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Space.xxl)
        .padding([.horizontal, .bottom], Space.xl)
        .background(Palette.surface)
    }
}

struct AlertCard: View {
    let text: String
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Palette.scrim.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                Text(text)
                    .textStyle(.title)
                    .foregroundStyle(Palette.text)
                    .padding(.bottom, Space.xl)
                    .accessibilityIdentifier("alert-text")
                Button("닫기", action: onClose)
                    .buttonStyle(BigButtonStyle(kind: .secondary))
            }
            .padding(Space.xl)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.button))
            .padding(Space.xl)
            .accessibilityAddTraits(.isModal)
        }
    }
}
