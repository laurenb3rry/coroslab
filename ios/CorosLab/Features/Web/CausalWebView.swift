import CorosLabCore
import SwiftUI

/// `02 WEB` (v2.0) — Structured 4-Column Left-to-Right Layered Neural Network.
/// - `LIVE`: Traces `3–7 DAYS` -> `1–2 DAYS` -> `LAST NIGHT` -> `TODAY` (works cleanly for both crashing & Peak Rested!).
/// - `SIMULATE`: Forward choice network starting from `NOW` on the far left -> `TONIGHT` -> `1–3 DAYS` -> `PROJECTED` outcomes.
public struct CausalWebView: View {
    @Bindable var store: AppStore

    @State private var selectedNodeId: String?
    @State private var expandedNodeId: String?
    @State private var pressingNodeId: String?
    @State private var didApplyInitialNode: Bool = false

    public init(store: AppStore) {
        self.store = store
    }

    private var activeEvaluation: CausalGraphEvaluation? {
        store.webSubTab == .simulate ? store.causalGraphSimulated : store.causalGraphLive
    }

    public var body: some View {
        ZStack {
            VStack(spacing: 0) {
                InstrumentHeaderBar(
                    indexLabel: "02",
                    title: "WEB",
                    rightItems: [
                        (id: WebSubTab.live.rawValue, title: "LIVE"),
                        (id: WebSubTab.simulate.rawValue, title: "SIMULATE"),
                    ],
                    selectedRightId: store.webSubTab.rawValue,
                    onSelectRight: { id in
                        if let next = WebSubTab(rawValue: id) {
                            CorosHaptics.selection()
                            withAnimation(.easeInOut(duration: 0.22)) {
                                store.webSubTab = next
                                selectedNodeId = nil
                                expandedNodeId = nil
                            }
                        }
                    }
                )

                // Clean mode subtitle directly on OLED black
                topFramingBar
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 6)

                if let eval = activeEvaluation {
                    // 4-Column Layer Headers (strictly aligned with layerXs)
                    layerHeaderRow(headers: eval.layerHeaders)
                        .padding(.horizontal, 12)
                        .padding(.top, 4)
                        .padding(.bottom, 4)

                    // Structured 4-Column Layered Neural Network Canvas
                    ZStack {
                        LayeredNeuralNetCanvas(
                            evaluation: eval,
                            isSimulateMode: store.webSubTab == .simulate,
                            selectedNodeId: selectedNodeId,
                            pressingNodeId: pressingNodeId,
                            onTapNode: { node in
                                handleNodeTap(node)
                            },
                            onPressingNode: { nodeId in
                                pressingNodeId = nodeId
                            },
                            onHoldNode: { node in
                                pressingNodeId = nil
                                CorosHaptics.medium()
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                                    expandedNodeId = node.id
                                    selectedNodeId = node.id
                                }
                            },
                            onTapEmpty: {
                                selectedNodeId = nil
                            }
                        )
                        .opacity(expandedNodeId == nil ? 1.0 : 0.12)
                        .scaleEffect(expandedNodeId == nil ? 1.0 : 0.97)
                        .animation(.easeInOut(duration: 0.22), value: expandedNodeId)

                        if let expId = expandedNodeId,
                           let node = eval.nodes.first(where: { $0.id == expId }) {
                            let dossier = PersonalResearchEngine.causalNodeDossier(
                                node: node,
                                evaluation: eval,
                                snapshot: store.currentSnapshot
                            )
                            expandedCoachCard(dossier: dossier)
                                .transition(.scale(scale: 0.90).combined(with: .opacity))
                                .zIndex(20)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 6)
                } else {
                    Spacer()
                    Text("Network unavailable.")
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.mutedLabel)
                    Spacer()
                }

                // Bottom projection strip (SIMULATE) + crisp coach summary
                bottomBar
            }
            .background(CorosColors.background)
        }
        .onAppear {
            applyInitialExpandedNodeIfNeeded()
        }
    }

    // MARK: - Top Framing & Layer Headers

    private var topFramingBar: some View {
        HStack(alignment: .center, spacing: 10) {
            if store.webSubTab == .simulate {
                Text("Explore how tonight's choices steer your next 3 days.")
                    .font(.system(size: 12.5, weight: .regular, design: .default))
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 6)
                Button {
                    CorosHaptics.light()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        store.resetCounterfactualToLive()
                    }
                } label: {
                    Text("RESET")
                        .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(CorosColors.secondaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .overlay(
                            Capsule().stroke(CorosColors.hairline, lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("button_sim_reset")
            } else {
                Text("How your week stacked into today.")
                    .font(.system(size: 12.5, weight: .regular, design: .default))
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 6)
                HStack(spacing: 8) {
                    legendMini(color: CorosColors.coral, label: "STRAIN")
                    legendMini(color: CorosColors.mint, label: "BOOST")
                }
            }
        }
    }

    private func legendMini(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 5.5, height: 5.5)
            Text(label)
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .tracking(0.7)
                .foregroundStyle(CorosColors.mutedLabel)
        }
    }

    private func layerHeaderRow(headers: [String]) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(headers.prefix(4).enumerated()), id: \.offset) { idx, title in
                Text(title)
                    .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(idx == 3 ? CorosColors.primaryText.opacity(0.9) : CorosColors.mutedLabel)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Node Interaction (Tap = Toggle in SIMULATE / Open Coach Card in LIVE; Hold = Coach Card in both)

    private func handleNodeTap(_ node: CausalGraphNodeState) {
        CorosHaptics.light()

        if store.webSubTab == .simulate && node.isInteractiveLever {
            var req = store.counterfactualRequest
            let isCalmStart = (store.currentSnapshot?.equilibrium.zone == .calm) && (req.baseOnsetStress < 32.0)

            switch node.id {
            case "sim_calm_bed":
                if isCalmStart {
                    req.onsetStress = (req.onsetStress >= 38.0) ? min(26.0, req.baseOnsetStress) : 46.0
                } else {
                    req.onsetStress = (req.onsetStress < 30.0) ? max(42.0, req.baseOnsetStress) : 24.0
                }
            case "sim_full_sleep":
                if isCalmStart {
                    req.sleepDurationHr = (req.sleepDurationHr < 6.0) ? max(7.6, req.baseSleepDurationHr) : 5.0
                } else {
                    req.sleepDurationHr = (req.sleepDurationHr >= 7.5) ? min(6.1, req.baseSleepDurationHr) : 7.8
                }
            case "sim_dim_lights":
                req.dimLights10PM.toggle()
            case "sim_bay_swim":
                req.morningBaySwim.toggle()
            case "sim_easy_rides":
                if isCalmStart {
                    req.cyclingTrimp = (req.cyclingTrimp >= 180.0) ? 0.0 : 210.0
                } else {
                    req.cyclingTrimp = (req.cyclingTrimp < 130.0) ? max(185.0, req.baseCyclingTrimp) : 95.0
                }
            case "sim_protect_weekend":
                req.protectWeekendWake.toggle()
            default:
                break
            }

            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                store.updateCounterfactual(req)
                selectedNodeId = node.id
            }
            return
        }

        // In LIVE mode (or non-lever nodes in SIMULATE): clean single tap opens coach card directly!
        CorosHaptics.medium()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            selectedNodeId = node.id
            expandedNodeId = node.id
        }
    }

    // MARK: - Bottom Projection & Coach Takeaway Bar

    private var bottomBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HairlineDivider()
                .padding(.horizontal, 20)

            if store.webSubTab == .simulate, let res = store.counterfactualResponse {
                HStack(spacing: 14) {
                    projectionReadout(
                        label: "SLEEPING FLOOR",
                        value: String(format: "%.1f bpm (%+.1f)", res.predictedNnHrBpm, res.deltaNnHrBpm),
                        color: res.predictedNnHrBpm < 50.0 ? CorosColors.mint : CorosColors.amber
                    )
                    projectionReadout(
                        label: "CRASH RISK",
                        value: String(format: "%.0f%% (%+.0f%%)", res.pStrain3d * 100.0, res.deltaPStrain3dPp),
                        color: res.pStrain3d < 0.28 ? CorosColors.mint : (res.pStrain3d < 0.48 ? CorosColors.amber : CorosColors.coral)
                    )
                    if abs(res.projectedPdlmoShiftMin) >= 5.0 {
                        projectionReadout(
                            label: "CLOCK SHIFT",
                            value: String(format: "%+.0fm", res.projectedPdlmoShiftMin),
                            color: CorosColors.bayCyan
                        )
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 2)
            }

            if let eval = activeEvaluation {
                Text(eval.activeChainSummary)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.primaryText.opacity(0.90))
                    .lineSpacing(2.2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
            }
        }
    }

    private func projectionReadout(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 8.2, weight: .regular, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(CorosColors.mutedLabel)
            Text(value)
                .font(.system(size: 11.2, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }

    // MARK: - Expanded Coach Card (Warm, Clean, Zero Clutter)

    private func expandedCoachCard(dossier: CausalNodeDossier) -> some View {
        let accent = CorosColors.accent(for: dossier.tone)

        return ZStack {
            Color.black.opacity(0.55)
                .contentShape(Rectangle())
                .onTapGesture {
                    CorosHaptics.light()
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                        expandedNodeId = nil
                    }
                }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Text(dossier.categoryBadge)
                            .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                            .tracking(1.0)
                            .foregroundStyle(accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(accent.opacity(0.15)))

                        Spacer()

                        Button {
                            CorosHaptics.light()
                            withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                                expandedNodeId = nil
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(CorosColors.mutedLabel)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(Color.white.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                    }

                    Text(dossier.title)
                        .font(.system(size: 19, weight: .semibold, design: .default))
                        .foregroundStyle(CorosColors.primaryText)

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("RIGHT NOW")
                                .font(.system(size: 8.2, weight: .regular, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(CorosColors.mutedLabel)
                            Text(dossier.liveReading)
                                .font(.system(size: 13.0, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(accent)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("YOUR LINE")
                                .font(.system(size: 8.2, weight: .regular, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(CorosColors.mutedLabel)
                            Text(dossier.personalThreshold)
                                .font(.system(size: 11.2, weight: .medium, design: .monospaced))
                                .foregroundStyle(CorosColors.primaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.04))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(accent.opacity(0.26), lineWidth: 0.6))
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text("WHAT'S SPECIAL ABOUT YOUR BODY")
                            .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                            .tracking(1.0)
                            .foregroundStyle(accent)
                        Text(dossier.personalResearchProof)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.primaryText.opacity(0.90))
                            .lineSpacing(2.4)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("WHY YOU SHOULD CARE")
                            .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                            .tracking(1.0)
                            .foregroundStyle(CorosColors.mutedLabel)
                        Text(dossier.whyYouCare)
                            .font(.system(size: 13.5, weight: .medium, design: .default))
                            .foregroundStyle(CorosColors.primaryText)
                            .lineSpacing(2.2)
                    }
                }
                .padding(18)
            }
            .frame(maxHeight: 375)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x0E1117).opacity(0.98), Color(hex: 0x050609).opacity(0.99)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(accent.opacity(0.65), lineWidth: 1.0)
                    )
                    .shadow(color: accent.opacity(0.24), radius: 22)
            )
            .padding(.horizontal, 18)
            .accessibilityIdentifier("expanded_causal_node_card")
        }
    }

    private func applyInitialExpandedNodeIfNeeded() {
        guard !didApplyInitialNode, let nodeId = store.initialExpandNode else { return }
        didApplyInitialNode = true
        expandedNodeId = nodeId
        selectedNodeId = nodeId
    }
}

// MARK: - 4-Column Left-to-Right Layered Neural Network Canvas

private struct LayeredNeuralNetCanvas: View {
    let evaluation: CausalGraphEvaluation
    let isSimulateMode: Bool
    let selectedNodeId: String?
    let pressingNodeId: String?
    let onTapNode: (CausalGraphNodeState) -> Void
    let onPressingNode: (String?) -> Void
    let onHoldNode: (CausalGraphNodeState) -> Void
    let onTapEmpty: () -> Void

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let positions = computePositions(in: size)

            ZStack {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { onTapEmpty() }

                // 1. Crisp Layered Cubic Bezier Neural Connections (Strict Left -> Right)
                Canvas { context, canvasSize in
                    guard canvasSize.width > 40, canvasSize.height > 80 else { return }
                    let posMap = computePositions(in: canvasSize)
                    let nodeById = Dictionary(uniqueKeysWithValues: evaluation.nodes.map { ($0.id, $0) })

                    // Subtle vertical layer guide rails
                    for xNorm in CausalGraphEngine.layerXs {
                        let gx = mapX(xNorm, width: canvasSize.width)
                        var guide = Path()
                        guide.move(to: CGPoint(x: gx, y: 8))
                        guide.addLine(to: CGPoint(x: gx, y: canvasSize.height - 8))
                        context.stroke(
                            guide,
                            with: .color(Color(hex: 0x12151C)),
                            style: StrokeStyle(lineWidth: 0.6, dash: [2, 4])
                        )
                    }

                    let colW = cardWidth(for: canvasSize.width)
                    let portOffset: CGFloat = isSimulateMode ? (colW * 0.5) : 0.0

                    // Dormant scaffolding first
                    let dormant = evaluation.edges.filter { !$0.isActive && !$0.isProtective }
                    let lit = evaluation.edges.filter { $0.isActive || $0.isProtective }

                    for edge in dormant {
                        guard let raw0 = posMap[edge.source], let raw1 = posMap[edge.target] else { continue }
                        let p0 = CGPoint(x: raw0.x + portOffset, y: raw0.y)
                        let p1 = CGPoint(x: raw1.x - portOffset, y: raw1.y)
                        let path = neuralCurve(from: p0, to: p1)
                        context.stroke(path, with: .color(Color(hex: 0x1A1E27)), lineWidth: 0.85)
                    }

                    // Active glowing left-to-right neural paths
                    for edge in lit {
                        guard let raw0 = posMap[edge.source], let raw1 = posMap[edge.target] else { continue }
                        let p0 = CGPoint(x: raw0.x + portOffset, y: raw0.y)
                        let p1 = CGPoint(x: raw1.x - portOffset, y: raw1.y)
                        let path = neuralCurve(from: p0, to: p1)
                        let sCol = edge.isProtective ? CorosColors.mint : nodeAccentColor(nodeById[edge.source])
                        let eCol = edge.isProtective ? CorosColors.mint : nodeAccentColor(nodeById[edge.target])

                        context.drawLayer { layer in
                            layer.addFilter(.blur(radius: 4.0))
                            layer.stroke(
                                path,
                                with: .linearGradient(
                                    Gradient(colors: [sCol.opacity(0.62), eCol.opacity(0.62)]),
                                    startPoint: p0,
                                    endPoint: p1
                                ),
                                lineWidth: 3.8
                            )
                        }
                        context.stroke(
                            path,
                            with: .linearGradient(
                                Gradient(colors: [sCol, eCol]),
                                startPoint: p0,
                                endPoint: p1
                            ),
                            style: StrokeStyle(lineWidth: 1.85, lineCap: .round)
                        )
                    }
                }
                .allowsHitTesting(false)

                // 2. Clean Opaque-Backed Hardware Nodes (Zero text collisions, crisp left->right alignment)
                ForEach(evaluation.nodes) { node in
                    if let pt = positions[node.id] {
                        neuralNodeView(node: node, canvasWidth: size.width)
                            .position(pt)
                    }
                }

                // 3. LIVE Mode: Today's Workout Readout Chips neatly tucked below TODAY output node
                if !isSimulateMode, let outlook = evaluation.workoutOutlook, let outPt = positions["today_output"] {
                    VStack(spacing: 6) {
                        workoutMicroChip(title: "RUN / SWIM", status: outlook.runSwimStatus, caution: outlook.runSwimCaution)
                        workoutMicroChip(title: "TRACK LEGS", status: outlook.trackStatus, caution: outlook.trackCaution)
                    }
                    .frame(width: min(86, size.width * 0.23))
                    .position(x: outPt.x, y: min(size.height - 46, outPt.y + 92))
                    .allowsHitTesting(false)
                }
            }
        }
    }

    // MARK: - Structured Node Pill / Orb View

    private func neuralNodeView(node: CausalGraphNodeState, canvasWidth: CGFloat) -> some View {
        let isHeroOutput = (node.id == "today_output" || node.id == "sim_now")
        let isOutcomeCol = (node.layerIndex == 3)
        let isLit = node.isActiveAlert || node.isProtectiveActive
        let accent = nodeAccentColor(node)
        let isPressing = (pressingNodeId == node.id)
        let isSelected = (selectedNodeId == node.id)
        let colWidth = cardWidth(for: canvasWidth)

        return VStack(spacing: 4) {
            if isSimulateMode && node.isInteractiveLever {
                // Interactive Tappable Neural Switch Pill (Columns 1 & 2 in SIMULATE)
                VStack(spacing: 3) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(node.isToggleOn ? accent : Color(hex: 0x262B35))
                            .frame(width: 7, height: 7)
                            .shadow(color: node.isToggleOn ? accent.opacity(0.85) : .clear, radius: 4)

                        Text(node.isToggleOn ? "ON" : "OFF")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(node.isToggleOn ? accent : CorosColors.mutedLabel)
                    }

                    Text(node.displayLabel)
                        .font(.system(size: 8.6, weight: .semibold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .lineSpacing(1)
                        .foregroundStyle(node.isToggleOn ? CorosColors.primaryText : CorosColors.secondaryText)
                        .lineLimit(2)
                        .minimumScaleFactor(0.76)

                    Text(node.valueSubtitle)
                        .font(.system(size: 7.8, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(node.isToggleOn ? accent : CorosColors.mutedLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 7)
                .frame(width: colWidth)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(hex: 0x080B10))
                        if node.isToggleOn {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(accent.opacity(0.15))
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                node.isToggleOn ? accent.opacity(0.85) : Color(hex: 0x252A34),
                                lineWidth: node.isToggleOn ? 1.15 : 0.7
                            )
                    )
                    .shadow(color: node.isToggleOn ? accent.opacity(0.28) : .clear, radius: 8)
                )
            } else if isHeroOutput || (isSimulateMode && isOutcomeCol) {
                // Hero Output / Starting State Node (Opaque OLED capsule so edges cleanly terminate behind)
                VStack(spacing: 4) {
                    ZStack {
                        if isLit {
                            Circle()
                                .fill(accent.opacity(0.26))
                                .frame(width: 24, height: 24)
                        }
                        Circle()
                            .fill(isLit ? accent : Color(hex: 0x171A21))
                            .frame(width: 11, height: 11)
                            .overlay(
                                Circle().stroke(isLit ? Color.white.opacity(0.55) : Color(hex: 0x353A45), lineWidth: 0.8)
                            )
                    }

                    Text(node.displayLabel)
                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .lineSpacing(1)
                        .foregroundStyle(isLit ? CorosColors.primaryText : CorosColors.mutedLabel)
                        .lineLimit(2)
                        .minimumScaleFactor(0.74)

                    Text(node.valueSubtitle)
                        .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isLit ? accent : CorosColors.mutedLabel.opacity(0.75))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 8)
                .frame(width: colWidth)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isLit ? Color(hex: 0x0E1117) : Color(hex: 0x07080B))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(
                                    isLit ? accent.opacity(0.85) : Color(hex: 0x1E222B),
                                    lineWidth: isLit ? 1.25 : 0.7
                                )
                        )
                        .shadow(color: isLit ? accent.opacity(0.35) : .clear, radius: 10)
                )
            } else {
                // Clean LIVE Neural Node: Luminous Core Dot + Opaque-backed Crisp Micro-Label
                VStack(spacing: 3) {
                    ZStack {
                        if isLit {
                            Circle()
                                .fill(accent.opacity(0.28))
                                .frame(width: 22, height: 22)
                        }
                        Circle()
                            .fill(isLit ? accent : Color(hex: 0x15181F))
                            .frame(width: isLit ? 10 : 8, height: isLit ? 10 : 8)
                            .overlay(
                                Circle()
                                    .stroke(
                                        isSelected ? Color.white : (isLit ? accent.opacity(0.85) : Color(hex: 0x323743)),
                                        lineWidth: isSelected ? 1.2 : 0.8
                                    )
                            )
                    }

                    VStack(spacing: 1) {
                        Text(node.displayLabel)
                            .font(.system(size: 8.0, weight: isLit ? .semibold : .regular, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .lineSpacing(0.5)
                            .foregroundStyle(isLit ? CorosColors.primaryText : CorosColors.mutedLabel.opacity(0.82))
                            .lineLimit(2)
                            .minimumScaleFactor(0.74)

                        if isLit && !node.valueSubtitle.isEmpty && node.valueSubtitle != "--" {
                            Text(node.valueSubtitle)
                                .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(accent)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.black.opacity(0.86))
                    )
                }
                .frame(width: colWidth)
            }
        }
        .scaleEffect(isPressing ? 1.08 : 1.0)
        .animation(.easeOut(duration: 0.14), value: isPressing)
        .contentShape(Rectangle())
        .onTapGesture {
            onTapNode(node)
        }
        .onLongPressGesture(
            minimumDuration: 0.28,
            maximumDistance: 20,
            pressing: { pressing in
                if pressing {
                    onPressingNode(node.id)
                    CorosHaptics.soft()
                } else if pressingNodeId == node.id {
                    onPressingNode(nil)
                }
            },
            perform: {
                onHoldNode(node)
            }
        )
        .accessibilityIdentifier("causal_node_\(node.id)")
        .accessibilityLabel("\(node.displayLabel.replacingOccurrences(of: "\n", with: " ")), \(node.valueSubtitle)")
    }

    private func workoutMicroChip(title: String, status: String, caution: Bool) -> some View {
        let col = caution ? CorosColors.amber : CorosColors.mint
        return VStack(spacing: 1.5) {
            Text(title)
                .font(.system(size: 7.0, weight: .medium, design: .monospaced))
                .foregroundStyle(CorosColors.mutedLabel)
            Text(status)
                .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                .foregroundStyle(col)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(col.opacity(0.08))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(col.opacity(0.30), lineWidth: 0.6))
        )
    }

    // MARK: - Geometry & Cubic Neural Curves

    private func cardWidth(for canvasWidth: CGFloat) -> CGFloat {
        isSimulateMode
            ? min(82, max(66, (canvasWidth - 36) / 4.65))
            : max(68, (canvasWidth - 20) / 4.25)
    }

    private func mapX(_ xNorm: Double, width: CGFloat) -> CGFloat {
        let pad: CGFloat = isSimulateMode ? 10.0 : 14.0
        return pad + CGFloat(xNorm) * max(1, width - pad * 2)
    }

    private func computePositions(in size: CGSize) -> [String: CGPoint] {
        let padTop: CGFloat = 24
        let padBot: CGFloat = 24
        let usableH = max(1, size.height - padTop - padBot)

        var map: [String: CGPoint] = [:]
        for node in evaluation.nodes {
            let x = mapX(node.layoutPos.x, width: size.width)
            let y = padTop + CGFloat(node.layoutPos.y) * usableH
            map[node.id] = CGPoint(x: x, y: y)
        }
        return map
    }

    private func neuralCurve(from p0: CGPoint, to p1: CGPoint) -> Path {
        var path = Path()
        path.move(to: p0)
        let dx = (p1.x - p0.x) * 0.52
        path.addCurve(
            to: p1,
            control1: CGPoint(x: p0.x + dx, y: p0.y),
            control2: CGPoint(x: p1.x - dx, y: p1.y)
        )
        return path
    }

    private func nodeAccentColor(_ node: CausalGraphNodeState?) -> Color {
        guard let n = node else { return CorosColors.mutedLabel }
        if n.isActiveAlert {
            switch n.id {
            case "cooling_3h_slowed", "big_bike_load", "sleep_debt_3d", "clock_drifted_late", "late_night_rem", "hr_bottom_timing", "outcome_recovering":
                return CorosColors.amber
            default:
                return CorosColors.coral
            }
        }
        if n.isProtectiveActive {
            if n.id == "morning_bay_swim" || n.id == "sim_bay_swim" {
                return CorosColors.bayCyan
            }
            return CorosColors.mint
        }
        return CorosColors.mutedLabel
    }
}
