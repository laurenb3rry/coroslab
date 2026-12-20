import CorosLabCore
import SwiftUI

// MARK: - BodyReviewSummaryPage (Page 3: Dual Front+Back Silhouettes + Sports Doctor Clinical Readout)

public struct BodyReviewSummaryPage: View {
    public let workoutTitle: String
    public let workoutDateIso: String
    public let frontSelections: [BodyRegionSelection]
    public let backSelections: [BodyRegionSelection]
    public let diagnosis: SportsDoctorDiagnosis?
    public let isDiagnosing: Bool
    public let onBackToWorkout: () -> Void
    public let onEditBodyMap: () -> Void

    public init(
        workoutTitle: String,
        workoutDateIso: String,
        frontSelections: [BodyRegionSelection],
        backSelections: [BodyRegionSelection],
        diagnosis: SportsDoctorDiagnosis?,
        isDiagnosing: Bool,
        onBackToWorkout: @escaping () -> Void,
        onEditBodyMap: @escaping () -> Void
    ) {
        self.workoutTitle = workoutTitle
        self.workoutDateIso = workoutDateIso
        self.frontSelections = frontSelections
        self.backSelections = backSelections
        self.diagnosis = diagnosis
        self.isDiagnosing = isDiagnosing
        self.onBackToWorkout = onBackToWorkout
        self.onEditBodyMap = onEditBodyMap
    }

    private var frontMap: [String: Int] {
        Dictionary(uniqueKeysWithValues: frontSelections.map { ($0.regionId, $0.severity) })
    }

    private var backMap: [String: Int] {
        Dictionary(uniqueKeysWithValues: backSelections.map { ($0.regionId, $0.severity) })
    }

    private var allSelections: [BodyRegionSelection] {
        frontSelections + backSelections
    }

    public var body: some View {
        VStack(spacing: 0) {
            topNavigationBar

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Subtitle clock / session header
                    HStack {
                        Text(workoutTitle.uppercased())
                            .font(CorosFonts.microAxis)
                            .tracking(1.0)
                            .foregroundStyle(CorosColors.mutedLabel)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        if !workoutDateIso.isEmpty {
                            Text(CorosFormat.shortMonthDay(workoutDateIso))
                                .font(CorosFonts.microAxis)
                                .tracking(0.9)
                                .foregroundStyle(CorosColors.mutedLabel)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                    // Iconic Side-by-Side Dual Front + Back Silhouettes in pure CorosLab OLED
                    dualSilhouetteStage
                        .padding(.top, 6)

                    // Active region pills or clean mint ALL CLEAR badge
                    markedRegionsStrip
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                        .padding(.bottom, 16)

                    HairlineDivider()
                        .padding(.horizontal, 20)

                    // Sports Doctor Diagnosis or OLED Spinner during initial commit
                    Group {
                        if isDiagnosing || diagnosis == nil {
                            diagnosingSpinnerSection
                                .transition(.opacity)
                        } else if let diag = diagnosis {
                            clinicalDiagnosisSection(diag)
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.28), value: isDiagnosing)
                    .animation(.easeInOut(duration: 0.28), value: diagnosis != nil)
                }
                .padding(.bottom, 34)
            }
        }
        .background(CorosColors.background.ignoresSafeArea())
    }

    // MARK: - Top Navigation Bar

    private var topNavigationBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    CorosHaptics.light()
                    onBackToWorkout()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .medium))
                        Text("WORKOUT")
                            .font(CorosFonts.headerTitle)
                            .tracking(1.1)
                    }
                    .foregroundStyle(CorosColors.primaryText)
                    .contentShape(Rectangle())
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("body_summary_back_workout")

                Spacer(minLength: 6)

                Text("BODY REVIEW")
                    .font(CorosFonts.headerTitle)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)

                Spacer(minLength: 6)

                HStack(spacing: 5) {
                    Circle()
                        .fill(isDiagnosing ? CorosColors.amber : CorosColors.mint)
                        .frame(width: 6, height: 6)
                    Text(isDiagnosing ? "ACTIVE" : "SAVED")
                        .font(CorosFonts.microAxis)
                        .tracking(1.0)
                        .foregroundStyle(isDiagnosing ? CorosColors.amber : CorosColors.mint)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 6)

            HairlineDivider()
                .padding(.horizontal, 20)
        }
    }

    // MARK: - Side-by-Side Dual Front + Back OLED Stage

    private var dualSilhouetteStage: some View {
        ZStack {
            // Subtle radial OLED dot-grid unifying both figures
            Canvas { context, size in
                let spacing: CGFloat = 11.0
                let cx = size.width * 0.5
                let cy = size.height * 0.48
                let maxR = max(1.0, hypot(size.width * 0.52, size.height * 0.52))
                let cols = Int(size.width / spacing)
                let rows = Int(size.height / spacing)
                let offsetX = (size.width - CGFloat(cols) * spacing) * 0.5
                let offsetY = (size.height - CGFloat(rows) * spacing) * 0.5

                for r in 0...rows {
                    let y = offsetY + CGFloat(r) * spacing
                    for c in 0...cols {
                        let x = offsetX + CGFloat(c) * spacing
                        let distNorm = hypot(x - cx, y - cy) / maxR
                        let fade = max(0.0, 1.0 - pow(distNorm, 1.6))
                        guard fade > 0.04 else { continue }
                        let rect = CGRect(x: x - 0.65, y: y - 0.65, width: 1.3, height: 1.3)
                        context.fill(
                            Path(ellipseIn: rect),
                            with: .color(Color(hex: 0x262930).opacity(Double(fade) * 0.60))
                        )
                    }
                }
            }
            .allowsHitTesting(false)

            HStack(spacing: 18) {
                VStack(spacing: 6) {
                    AnatomicalFigureCanvasView(
                        side: .front,
                        selections: frontMap,
                        showDotGrid: false,
                        showOrientationMarkers: false,
                        interactive: false
                    )
                    .frame(height: 256)

                    Text("FRONT")
                        .font(CorosFonts.microAxis)
                        .tracking(1.3)
                        .foregroundStyle(CorosColors.mutedLabel)
                }

                VStack(spacing: 6) {
                    AnatomicalFigureCanvasView(
                        side: .back,
                        selections: backMap,
                        showDotGrid: false,
                        showOrientationMarkers: false,
                        interactive: false
                    )
                    .frame(height: 256)

                    Text("BACK")
                        .font(CorosFonts.microAxis)
                        .tracking(1.3)
                        .foregroundStyle(CorosColors.mutedLabel)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 8)
        }
        .frame(height: 294)
        .accessibilityIdentifier("body_summary_dual_figures")
    }

    // MARK: - Marked Regions or All-Clear Strip

    @ViewBuilder
    private var markedRegionsStrip: some View {
        if allSelections.isEmpty {
            HStack(spacing: 8) {
                Circle()
                    .fill(CorosColors.mint)
                    .frame(width: 7, height: 7)
                    .shadow(color: CorosColors.mint.opacity(0.65), radius: 5)
                Text("ALL CLEAR · ZERO SORENESS MARKED")
                    .font(CorosFonts.microLabel)
                    .tracking(1.1)
                    .foregroundStyle(CorosColors.mint)
                Spacer()
            }
            .padding(.vertical, 4)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(allSelections) { sel in
                        let isSharp = sel.severity >= 2
                        let accent = isSharp ? CorosColors.bodyPadSharpEdge : CorosColors.bodyPadSoreCore
                        let label = BodySilhouetteGeometry.pad(for: sel.regionId)?.sidedLabel
                            ?? sel.baseGroup.replacingOccurrences(of: "_", with: " ").uppercased()

                        HStack(spacing: 5) {
                            Circle()
                                .fill(accent)
                                .frame(width: 5.5, height: 5.5)
                            Text(label)
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .tracking(0.6)
                                .foregroundStyle(CorosColors.primaryText)
                            if isSharp {
                                Text("SHARP")
                                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(accent)
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(accent.opacity(0.10))
                                .overlay(Capsule().stroke(accent.opacity(0.5), lineWidth: 0.7))
                        )
                    }
                }
            }
            .workoutFlowSwipeExcluded()
        }
    }

    // MARK: - OLED Spinner State

    private var diagnosingSpinnerSection: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(CorosColors.mint)
                .scaleEffect(1.08)

            Text("SPORTS DOCTOR · REVIEWING SESSION")
                .font(CorosFonts.microLabel)
                .tracking(1.3)
                .foregroundStyle(CorosColors.primaryText)

            Text("CORRELATING BODY MAP WITH 1-HZ TELEMETRY")
                .font(CorosFonts.microAxis)
                .tracking(1.0)
                .foregroundStyle(CorosColors.mutedLabel)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 54)
        .accessibilityIdentifier("body_summary_loading")
    }

    // MARK: - Sports Doctor Clinical Readout

    private func clinicalDiagnosisSection(_ diag: SportsDoctorDiagnosis) -> some View {
        let riskColor = riskTierColor(diag.overallRiskTier)
        let riskLabel = riskTierLabel(diag.overallRiskTier)

        return VStack(alignment: .leading, spacing: 18) {
            // 1. Header + Overall Clinical Risk Tier
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("SPORTS DOCTOR")
                        .font(CorosFonts.microLabel)
                        .tracking(1.3)
                        .foregroundStyle(CorosColors.primaryText)

                    Spacer()

                    HStack(spacing: 6) {
                        Circle()
                            .fill(riskColor)
                            .frame(width: 6.5, height: 6.5)
                            .shadow(color: riskColor.opacity(0.6), radius: 4)
                        Text(riskLabel)
                            .font(CorosFonts.microAxis)
                            .tracking(1.1)
                            .foregroundStyle(riskColor)
                    }
                }

                Text(diag.headline)
                    .font(.system(size: 17.5, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(diag.clinicalSummary)
                    .font(CorosFonts.bodyNarrative)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.8)
                    .fixedSize(horizontal: false, vertical: true)

                if !diag.telemetryEvidenceTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(diag.telemetryEvidenceTags, id: \.self) { tag in
                                Text(tag.uppercased())
                                    .font(.system(size: 9.0, weight: .medium, design: .monospaced))
                                    .tracking(0.6)
                                    .foregroundStyle(CorosColors.secondaryText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .overlay(
                                        Capsule()
                                            .stroke(CorosColors.hairline, lineWidth: 0.75)
                                    )
                            }
                        }
                    }
                    .workoutFlowSwipeExcluded()
                    .padding(.top, 2)
                }
            }

            HairlineDivider()

            // 2. Primary Physiological Mechanism + Asymmetry / Recurrence Context
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("WHAT THIS MEANS")
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.primaryText)

                    if diag.primaryFinding.isUnilateral {
                        flagPill(text: "ONE-SIDED", color: CorosColors.amber)
                    }
                    if diag.primaryFinding.isRecurring {
                        flagPill(text: "RECURRING 14D", color: CorosColors.coral)
                    }
                    Spacer()
                }

                Text(diag.primaryFinding.mechanism)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.primaryText.opacity(0.90))
                    .lineSpacing(2.6)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // 3. Differential Check (Normal Load vs Caution)
            VStack(alignment: .leading, spacing: 6) {
                Text("NORMAL LOAD VS CAUTION")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)

                Text(diag.primaryFinding.differentialCheck)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // 4. Secondary Regions (if multi-region selections triggered additional rules)
            if !diag.secondaryFindings.isEmpty {
                HairlineDivider()

                VStack(alignment: .leading, spacing: 10) {
                    Text("ADDITIONAL REGIONS")
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.mutedLabel)

                    ForEach(diag.secondaryFindings) { finding in
                        let col = riskTierColor(finding.riskTier)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Circle().fill(col).frame(width: 5.5, height: 5.5)
                                Text(finding.headline)
                                    .font(.system(size: 13.5, weight: .semibold, design: .default))
                                    .foregroundStyle(CorosColors.primaryText)
                            }
                            Text(finding.mechanism)
                                .font(CorosFonts.bodySecondary)
                                .foregroundStyle(CorosColors.secondaryText)
                                .lineSpacing(2.2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            HairlineDivider()

            // 5. Recovery Protocol Bullets
            if !diag.recoveryProtocol.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("RECOVERY PROTOCOL")
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.primaryText)

                    ForEach(Array(diag.recoveryProtocol.enumerated()), id: \.offset) { idx, step in
                        HStack(alignment: .top, spacing: 9) {
                            Text(String(format: "%02d", idx + 1))
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundStyle(CorosColors.mint)
                                .padding(.top, 2)

                            Text(step)
                                .font(CorosFonts.bodySecondary)
                                .foregroundStyle(CorosColors.primaryText.opacity(0.90))
                                .lineSpacing(2.4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            // 6. Next-Session Adjustment (hairline left-accent callout, zero gray card)
            HStack(alignment: .top, spacing: 11) {
                Rectangle()
                    .fill(riskColor)
                    .frame(width: 1.8)

                VStack(alignment: .leading, spacing: 4) {
                    Text("NEXT SESSION ADJUSTMENT")
                        .font(CorosFonts.microAxis)
                        .tracking(1.1)
                        .foregroundStyle(riskColor)

                    Text(diag.nextSessionAdjustment)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                        .lineSpacing(2.4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 2)

            // 7. Red-Flag Watch Callout (only when clinically relevant)
            if let redFlag = diag.redFlagWatch, !redFlag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(alignment: .top, spacing: 11) {
                    Rectangle()
                        .fill(CorosColors.coral)
                        .frame(width: 1.8)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(CorosColors.coral)
                            Text("RED-FLAG WATCH")
                                .font(CorosFonts.microAxis)
                                .tracking(1.1)
                                .foregroundStyle(CorosColors.coral)
                        }

                        Text(redFlag)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.secondaryText)
                            .lineSpacing(2.3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 2)
            }

            HairlineDivider()

            // 8. Quiet Hairline Edit Affordance
            Button {
                CorosHaptics.light()
                onEditBodyMap()
            } label: {
                HStack(spacing: 6) {
                    Text("EDIT BODY MAP")
                        .font(CorosFonts.microLabel)
                        .tracking(1.2)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(CorosColors.secondaryText)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("body_summary_edit_map")
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .accessibilityIdentifier("body_summary_diagnosis")
    }

    private func flagPill(text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .tracking(0.8)
            .foregroundStyle(color)
            .padding(.horizontal, 6.5)
            .padding(.vertical, 2.5)
            .overlay(
                Capsule().stroke(color.opacity(0.60), lineWidth: 0.7)
            )
    }

    private func riskTierColor(_ tier: ClinicalRiskTier) -> Color {
        switch tier {
        case .green: return CorosColors.mint
        case .amber: return CorosColors.amber
        case .coral: return CorosColors.coral
        }
    }

    private func riskTierLabel(_ tier: ClinicalRiskTier) -> String {
        switch tier {
        case .green: return "CLEAR"
        case .amber: return "MONITOR"
        case .coral: return "CAUTION"
        }
    }
}
