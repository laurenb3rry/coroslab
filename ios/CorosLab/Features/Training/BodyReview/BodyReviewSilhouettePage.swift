import CorosLabCore
import SwiftUI

// MARK: - BodyReviewSilhouettePage (Pages 1 & 2: Full-Height Front / Back Body Map)

public struct BodyReviewSilhouettePage: View {
    public let side: BodySide
    public let workoutTitle: String
    public let selections: [String: Int]
    public let otherSideCount: Int
    public let onTogglePad: (BodyPadSpec) -> Void
    public let onEscalatePad: (BodyPadSpec) -> Void
    public let onCycleChipSeverity: (String) -> Void
    public let onRemoveSelection: (String) -> Void
    public let onBack: () -> Void
    public let onForward: () -> Void

    public init(
        side: BodySide,
        workoutTitle: String,
        selections: [String: Int],
        otherSideCount: Int,
        onTogglePad: @escaping (BodyPadSpec) -> Void,
        onEscalatePad: @escaping (BodyPadSpec) -> Void,
        onCycleChipSeverity: @escaping (String) -> Void,
        onRemoveSelection: @escaping (String) -> Void,
        onBack: @escaping () -> Void,
        onForward: @escaping () -> Void
    ) {
        self.side = side
        self.workoutTitle = workoutTitle
        self.selections = selections
        self.otherSideCount = otherSideCount
        self.onTogglePad = onTogglePad
        self.onEscalatePad = onEscalatePad
        self.onCycleChipSeverity = onCycleChipSeverity
        self.onRemoveSelection = onRemoveSelection
        self.onBack = onBack
        self.onForward = onForward
    }

    private var activePads: [(pad: BodyPadSpec, severity: Int)] {
        BodySilhouetteGeometry.pads(for: side).compactMap { pad in
            guard let sev = selections[pad.regionId], sev > 0 else { return nil }
            return (pad, sev)
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            topNavigationBar

            contextLegendRow
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 4)

            // Full-height interactive pure-OLED vector figure centerpiece
            AnatomicalFigureCanvasView(
                side: side,
                selections: selections,
                showDotGrid: true,
                showOrientationMarkers: true,
                interactive: true,
                onTapPad: { pad in
                    CorosHaptics.light()
                    onTogglePad(pad)
                },
                onLongPressPad: { pad in
                    CorosHaptics.medium()
                    onEscalatePad(pad)
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)

            bottomSelectionStrip
        }
        .background(CorosColors.background.ignoresSafeArea())
    }

    // MARK: - Hardware-Terse OLED Top Bar

    private var topNavigationBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    CorosHaptics.light()
                    onBack()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .medium))
                        Text(side == .front ? "WORKOUT" : "FRONT")
                            .font(CorosFonts.headerTitle)
                            .tracking(1.1)
                    }
                    .foregroundStyle(CorosColors.secondaryText)
                    .contentShape(Rectangle())
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(side == .front ? "body_front_back_button" : "body_back_back_button")

                Spacer(minLength: 6)

                Text(side == .front ? "FRONT BODY · 1/2" : "BACK BODY · 2/2")
                    .font(CorosFonts.headerTitle)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)
                    .lineLimit(1)

                Spacer(minLength: 6)

                Button {
                    CorosHaptics.light()
                    onForward()
                } label: {
                    HStack(spacing: 5) {
                        Text(side == .front ? "BACK" : "FINISH")
                            .font(CorosFonts.headerTitle)
                            .tracking(1.1)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(side == .front ? CorosColors.primaryText : CorosColors.mint)
                    .contentShape(Rectangle())
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(side == .front ? "body_front_next_button" : "body_back_finish_button")
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 6)

            HairlineDivider()
                .padding(.horizontal, 20)
        }
    }

    // MARK: - Quiet Context & Severity Key

    private var contextLegendRow: some View {
        HStack(spacing: 10) {
            Text(workoutTitle.uppercased())
                .font(CorosFonts.microAxis)
                .tracking(0.9)
                .foregroundStyle(CorosColors.mutedLabel)
                .lineLimit(1)

            Spacer(minLength: 8)

            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(CorosColors.bodyPadSoreCore)
                        .frame(width: 6, height: 6)
                    Text("SORE")
                        .font(CorosFonts.microAxis)
                        .tracking(0.8)
                        .foregroundStyle(CorosColors.secondaryText)
                }
                HStack(spacing: 4) {
                    Circle()
                        .fill(CorosColors.bodyPadSharpEdge)
                        .frame(width: 6, height: 6)
                    Text("SHARP")
                        .font(CorosFonts.microAxis)
                        .tracking(0.8)
                        .foregroundStyle(CorosColors.secondaryText)
                }
            }
        }
    }

    // MARK: - Compact Fixed-Height Bottom Selection Strip

    private var bottomSelectionStrip: some View {
        VStack(spacing: 0) {
            HairlineDivider()
                .padding(.horizontal, 20)

            HStack(spacing: 10) {
                if activePads.isEmpty {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(otherSideCount > 0 ? CorosColors.amber : CorosColors.dormant)
                            .frame(width: 6, height: 6)

                        Text(emptyStripLabel)
                            .font(CorosFonts.microLabel)
                            .tracking(0.9)
                            .foregroundStyle(CorosColors.mutedLabel)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    stepDotsIndicator
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            ForEach(activePads, id: \.pad.regionId) { item in
                                selectionChip(pad: item.pad, severity: item.severity)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .workoutFlowSwipeExcluded()

                    stepDotsIndicator
                }
            }
            .frame(height: 50)
            .padding(.horizontal, 20)
        }
    }

    private var emptyStripLabel: String {
        if otherSideCount > 0 {
            let otherLabel = (side == .front) ? "BACK" : "FRONT"
            return "\(otherSideCount) MARKED ON \(otherLabel)"
        }
        return "NO SORENESS MARKED"
    }

    private func selectionChip(pad: BodyPadSpec, severity: Int) -> some View {
        let isSharp = severity >= 2
        let accent = isSharp ? CorosColors.bodyPadSharpEdge : CorosColors.bodyPadSoreCore
        let sevLabel = isSharp ? "SHARP" : "SORE"

        return HStack(spacing: 5) {
            Button {
                CorosHaptics.selection()
                onCycleChipSeverity(pad.regionId)
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(accent)
                        .frame(width: 5.5, height: 5.5)
                    Text(pad.sidedLabel)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .tracking(0.6)
                        .foregroundStyle(CorosColors.primaryText)
                    Text("· \(sevLabel)")
                        .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(accent)
                }
            }
            .buttonStyle(.plain)

            Button {
                CorosHaptics.light()
                onRemoveSelection(pad.regionId)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(CorosColors.mutedLabel)
                    .padding(.leading, 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear \(pad.fullSidedDisplayName)")
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5.5)
        .background(
            Capsule()
                .fill(accent.opacity(0.10))
                .overlay(
                    Capsule()
                        .stroke(accent.opacity(0.55), lineWidth: 0.75)
                )
        )
        .accessibilityIdentifier("body_chip_\(pad.regionId)")
    }

    private var stepDotsIndicator: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(side == .front ? CorosColors.primaryText : CorosColors.dormant)
                .frame(width: 5, height: 5)
            Circle()
                .fill(side == .back ? CorosColors.primaryText : CorosColors.dormant)
                .frame(width: 5, height: 5)
        }
        .padding(.leading, 4)
    }
}
