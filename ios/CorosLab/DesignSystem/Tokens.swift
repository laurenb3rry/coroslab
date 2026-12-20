import SwiftUI
import CorosLabCore

// MARK: - Locked OLED Hardware Palette (design_refs/DESIGN_MANIFEST.md)

public enum CorosColors {
    public static let background = Color(hex: 0x000000)
    public static let hairline = Color(hex: 0x1C1E22)
    public static let primaryText = Color(hex: 0xFFFFFF)
    public static let secondaryText = Color(hex: 0xB4B8C0)
    public static let mutedLabel = Color(hex: 0x6E737D)
    public static let dormant = Color(hex: 0x2A2D34)

    public static let mint = Color(hex: 0x3AE0A2)
    public static let amber = Color(hex: 0xF5A623)
    public static let coral = Color(hex: 0xF05A4F)
    public static let deepBlue = Color(hex: 0x4A86B8)
    public static let bayCyan = Color(hex: 0x38D9E8)
    public static let lightSlate = Color(hex: 0x5C636E)

    // Body Review OLED anatomical canvas & luminous muscle pad palette
    public static let bodySilhouetteFill = Color(hex: 0x0A0C10)
    public static let bodySilhouetteStroke = Color(hex: 0x2E333D)
    public static let bodyPadDormantFill = Color(hex: 0x151820)
    public static let bodyPadDormantStroke = Color(hex: 0x262B35)
    public static let bodyPadSoreCore = Color(hex: 0xF5A623)
    public static let bodyPadSoreEdge = Color(hex: 0xF06E4B)
    public static let bodyPadSoreStroke = Color(hex: 0xFFC86B)
    public static let bodyPadSharpCore = Color(hex: 0xFF8A80)
    public static let bodyPadSharpEdge = Color(hex: 0xF05A4F)
    public static let bodyPadSharpStroke = Color(hex: 0xFF9E96)

    public static func sportColor(for subSport: String) -> Color {
        switch subSport {
        case "open_water_swim": return bayCyan
        case "road_run", "trail_run": return coral
        case "road_cycling": return amber
        case "track_run": return primaryText
        default: return secondaryText
        }
    }

    public static func accent(for tone: LensAccentTone) -> Color {
        switch tone {
        case .mint: return mint
        case .amber: return amber
        case .coral: return coral
        case .bayCyan: return bayCyan
        case .deepBlue: return deepBlue
        }
    }
}

#if canImport(UIKit)
import UIKit
#endif

@MainActor
public enum CorosHaptics {
    public static func light() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }

    public static func medium() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }

    public static func soft() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        #endif
    }

    public static func selection() {
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

// MARK: - Typography Helpers (Monospaced Hardware Precision + Tabular Numerals)

public enum CorosFonts {
    public static let headerIndex = Font.system(size: 13, weight: .regular, design: .monospaced)
    public static let headerTitle = Font.system(size: 13, weight: .medium, design: .monospaced)
    public static let subTab = Font.system(size: 12, weight: .medium, design: .monospaced)
    public static let bodyNarrative = Font.system(size: 15, weight: .regular, design: .default)
    public static let bodySecondary = Font.system(size: 13, weight: .regular, design: .default)
    public static let heroNumber = Font.system(size: 32, weight: .medium, design: .monospaced)
    public static let largeNumber = Font.system(size: 26, weight: .medium, design: .monospaced)
    public static let mediumNumber = Font.system(size: 20, weight: .medium, design: .monospaced)
    public static let microLabel = Font.system(size: 10.5, weight: .regular, design: .monospaced)
    public static let microAxis = Font.system(size: 9.5, weight: .regular, design: .monospaced)
}

// MARK: - Boxless Shared Primitives (ZERO rounded gray cards, ZERO grid dividers)

public struct HairlineDivider: View {
    public var color: Color = CorosColors.hairline
    public init(color: Color = CorosColors.hairline) {
        self.color = color
    }

    public var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 0.5)
    }
}

/// Strictly center-aligned equal-width metric readout with ZERO borders or divider lines
/// (Matches 01a_state_today_calm.png and 04c_training_single_activity.png).
public struct CenteredMetricCell: View {
    public let valueText: String
    public let unitOrDelta: String?
    public let valueColor: Color
    public let deltaColor: Color
    public let indicatorDotColor: Color?
    public let label: String
    public let numberFont: Font

    public init(
        valueText: String,
        unitOrDelta: String? = nil,
        valueColor: Color = CorosColors.primaryText,
        deltaColor: Color = CorosColors.amber,
        indicatorDotColor: Color? = nil,
        label: String,
        numberFont: Font = CorosFonts.heroNumber
    ) {
        self.valueText = valueText
        self.unitOrDelta = unitOrDelta
        self.valueColor = valueColor
        self.deltaColor = deltaColor
        self.indicatorDotColor = indicatorDotColor
        self.label = label
        self.numberFont = numberFont
    }

    public var body: some View {
        VStack(spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(valueText)
                    .font(numberFont)
                    .monospacedDigit()
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if let dot = indicatorDotColor {
                    Circle()
                        .fill(dot)
                        .frame(width: 7, height: 7)
                        .offset(y: -4)
                }

                if let extra = unitOrDelta, !extra.isEmpty {
                    Text(extra)
                        .font(.system(size: 15, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(deltaColor)
                        .lineLimit(1)
                }
            }
            .multilineTextAlignment(.center)

            Text(label)
                .font(CorosFonts.microLabel)
                .tracking(1.1)
                .foregroundStyle(CorosColors.mutedLabel)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Top instrument header bar matching `01 STATE | TODAY TRENDS` / `04 TRAINING | ATLAS TRENDS`.
public struct InstrumentHeaderBar: View {
    public let indexLabel: String
    public let title: String
    public let rightItems: [(id: String, title: String)]
    public let selectedRightId: String?
    public let onSelectRight: ((String) -> Void)?
    public let trailingAccessory: AnyView?

    public init(
        indexLabel: String,
        title: String,
        rightItems: [(id: String, title: String)] = [],
        selectedRightId: String? = nil,
        onSelectRight: ((String) -> Void)? = nil,
        trailingAccessory: AnyView? = nil
    ) {
        self.indexLabel = indexLabel
        self.title = title
        self.rightItems = rightItems
        self.selectedRightId = selectedRightId
        self.onSelectRight = onSelectRight
        self.trailingAccessory = trailingAccessory
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text(indexLabel)
                        .font(CorosFonts.headerIndex)
                        .foregroundStyle(CorosColors.mutedLabel)
                    Text(title)
                        .font(CorosFonts.headerTitle)
                        .tracking(1.4)
                        .foregroundStyle(CorosColors.primaryText)
                }

                Spacer(minLength: 8)

                HStack(spacing: 18) {
                    ForEach(rightItems, id: \.id) { item in
                        let isSelected = (selectedRightId == item.id)
                        Button {
                            onSelectRight?(item.id)
                        } label: {
                            Text(item.title)
                                .font(CorosFonts.subTab)
                                .tracking(1.2)
                                .foregroundStyle(isSelected ? CorosColors.primaryText : CorosColors.mutedLabel)
                                .padding(.bottom, 6)
                                .overlay(alignment: .bottom) {
                                    Rectangle()
                                        .fill(isSelected ? CorosColors.primaryText : Color.clear)
                                        .frame(height: 1.0)
                                }
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("subtab_\(item.id)")
                    }
                    if let acc = trailingAccessory {
                        acc
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 6)

            HairlineDivider()
                .padding(.horizontal, 20)
        }
    }
}

// MARK: - Safe Formatting Utilities (US Imperial Presentation)

public enum CorosFormat {
    public static let metersPerMile: Double = 1609.344
    public static let yardsPerMeter: Double = 1.0936132983377078
    public static let feetPerMeter: Double = 3.280839895013123
    public static let mphPerMps: Double = 2.2369362920544

    public static func miles(fromMeters meters: Double?) -> Double? {
        guard let m = meters.finiteOrNil else { return nil }
        return (m / metersPerMile).finiteOrNil
    }

    public static func yards(fromMeters meters: Double?) -> Double? {
        guard let m = meters.finiteOrNil else { return nil }
        return (m * yardsPerMeter).finiteOrNil
    }

    public static func feet(fromMeters meters: Double?) -> Double? {
        guard let m = meters.finiteOrNil else { return nil }
        return (m * feetPerMeter).finiteOrNil
    }

    public static func mph(fromMps speedMps: Double?) -> Double? {
        guard let s = speedMps.finiteOrNil else { return nil }
        return (s * mphPerMps).finiteOrNil
    }

    public static func fahrenheit(fromCelsius celsius: Double?) -> Double? {
        guard let c = celsius.finiteOrNil else { return nil }
        return (c * 9.0 / 5.0 + 32.0).finiteOrNil
    }

    public static func durationHM(_ minutes: Double?) -> String {
        guard let m = minutes.finiteOrNil, m > 0 else { return "--" }
        let total = Int(m.rounded())
        let h = total / 60
        let rem = total % 60
        return h > 0 ? "\(h)h \(rem)m" : "\(rem)m"
    }

    /// Running / walking / track pace in `M:SS` per mile.
    public static func paceMinPerMile(speedMps: Double?) -> String {
        guard let s = speedMps.finiteOrNil, s > 0.1 else { return "--:--" }
        let secPerMile = metersPerMile / s
        guard secPerMile.isFinite, secPerMile > 0, secPerMile < 5400 else { return "--:--" }
        let totalSec = Int(secPerMile.rounded())
        let m = totalSec / 60
        let sec = totalSec % 60
        return String(format: "%d:%02d", m, sec)
    }

    /// Swimming pace in `M:SS` per 100 yards (`91.44 m`).
    public static func swimPacePer100Yd(speedMps: Double?) -> String {
        guard let s = speedMps.finiteOrNil, s > 0.05 else { return "--:--" }
        let secPer100Yd = 91.44 / s
        guard secPer100Yd.isFinite, secPer100Yd > 0, secPer100Yd < 3600 else { return "--:--" }
        let totalSec = Int(secPer100Yd.rounded())
        let m = totalSec / 60
        let sec = totalSec % 60
        return String(format: "%d:%02d", m, sec)
    }

    public static func shortMonthDay(_ isoDate: String) -> String {
        let parts = isoDate.split(separator: "-")
        guard parts.count == 3,
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              month >= 1, month <= 12 else { return isoDate }
        let months = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"]
        return String(format: "%@ %02d", months[month - 1], day)
    }
}
