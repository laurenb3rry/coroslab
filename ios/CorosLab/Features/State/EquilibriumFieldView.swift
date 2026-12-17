import CorosLabCore
import SwiftUI

/// Interactive OLED radar/oscilloscope dial visualizing the 2D Equilibrium Field vector
/// along the 4 real crash drivers (`BED STRESS`, `HRV LOCK`, `3H COOLING`, `TRAVEL / LOAD`)
/// with a scrubbable 7-day motion trail and bespoke press-and-hold spatial morph lenses.
public struct EquilibriumFieldView: View {
    public enum ActiveLensTarget: Equatable {
        case orb
        case driver(String)
    }

    public let snapshot: DailyStateSnapshot
    public let vector: EquilibriumVector
    public let trail7Days: [EquilibriumVector]
    public let latestBioDate: String
    public let initialExpandedLens: String?
    public let onSelectBioDate: (String) -> Void

    @State private var isScrubbing: Bool = false
    @State private var lastHapticDate: String = ""
    @State private var activeLens: ActiveLensTarget? = nil
    @State private var pressingTarget: ActiveLensTarget? = nil
    @State private var didApplyInitialLens: Bool = false

    public init(
        snapshot: DailyStateSnapshot,
        trail7Days: [EquilibriumVector],
        latestBioDate: String,
        initialExpandedLens: String? = nil,
        onSelectBioDate: @escaping (String) -> Void
    ) {
        self.snapshot = snapshot
        self.vector = snapshot.equilibrium
        self.trail7Days = trail7Days
        self.latestBioDate = latestBioDate
        self.initialExpandedLens = initialExpandedLens
        self.onSelectBioDate = onSelectBioDate
    }

    public var body: some View {
        VStack(spacing: 4) {
            // Dedicated status & date strip ABOVE the compass (zero chance of orb/label collision)
            topStatusStrip
                .padding(.horizontal, 20)
                .frame(height: 22)

            GeometryReader { geo in
                let size = geo.size
                let center = CGPoint(x: size.width / 2.0, y: size.height / 2.0)
                let ringRadius = computeRingRadius(for: size)
                let orbPt = pointForVector(vector, center: center, radius: ringRadius)
                let lensDiameter = min(size.width - 24.0, size.height - 6.0, 336.0)

                ZStack {
                    // 1. Base Equilibrium Compass + Trail + Orb + Dedicated Layered Hit Targets
                    ZStack {
                        Canvas { context, canvasSize in
                            let c = CGPoint(x: canvasSize.width / 2.0, y: canvasSize.height / 2.0)
                            let r = computeRingRadius(for: canvasSize)
                            guard r > 20, r.isFinite else { return }

                            drawConcentricGuides(in: &context, center: c, radius: r)
                            drawCalibrationTicksAndArc(in: &context, center: c, radius: r)
                            drawDriverPressArc(in: &context, center: c, radius: r)
                            drawTrailAndOrb(in: &context, center: c, radius: r)
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 12)
                                .onChanged { value in
                                    guard activeLens == nil, pressingTarget == nil else { return }
                                    handleScrub(location: value.location, center: center, radius: ringRadius)
                                }
                                .onEnded { _ in
                                    isScrubbing = false
                                }
                        )

                        // Dedicated compact press-and-hold hit target strictly around HER ORB (~28pt radius)
                        orbTouchTarget(orbPt: orbPt)
                            .zIndex(2)

                        // 4 High-Priority Cardinal Perimeter Drivers layered ABOVE the orb target (generous >=48x48pt area)
                        cardinalLabels(center: center, radius: ringRadius)
                            .zIndex(6)
                    }
                    .opacity(activeLens == nil ? 1.0 : 0.14)
                    .scaleEffect(activeLens == nil ? 1.0 : 0.96)

                    // 2. Signature Spatial Expansion: Expanded Circular Obsidian Lens overtaking the circle
                    if let target = activeLens {
                        let content = lensContent(for: target)
                        expandedCircularLens(content: content, diameter: lensDiameter)
                            .position(center)
                            .transition(
                                .asymmetric(
                                    insertion: .scale(scale: 0.18).combined(with: .opacity),
                                    removal: .scale(scale: 0.22).combined(with: .opacity)
                                )
                            )
                            .zIndex(10)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    if activeLens != nil {
                        CorosHaptics.light()
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                            activeLens = nil
                        }
                    }
                }
            }
            .frame(height: 344)
        }
        .onAppear {
            applyInitialLensIfNeeded()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Equilibrium field, \(zoneAccessibilityDescription), dominant driver \(vector.dominantDriver)")
    }

    // MARK: - Top Status Strip (Strictly Separate from Compass Geometry)

    private var topStatusStrip: some View {
        HStack(spacing: 8) {
            if let badge = zoneStatusBadge {
                HStack(spacing: 6) {
                    Circle()
                        .fill(badge.color)
                        .frame(width: 6, height: 6)
                        .shadow(color: badge.color.opacity(0.75), radius: 3)
                    Text(badge.label)
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(badge.color)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(badge.color.opacity(0.10))
                        .overlay(Capsule().stroke(badge.color.opacity(0.35), lineWidth: 0.6))
                )
            } else {
                HStack(spacing: 6) {
                    Circle()
                        .fill(CorosColors.mint)
                        .frame(width: 5.5, height: 5.5)
                    Text("IN EQUILIBRIUM")
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.mint.opacity(0.88))
                }
            }

            Spacer(minLength: 8)

            if isScrubbing || (!latestBioDate.isEmpty && vector.bioDate != latestBioDate) {
                HStack(spacing: 8) {
                    Text(CorosFormat.shortMonthDay(vector.bioDate))
                        .font(CorosFonts.microAxis)
                        .tracking(1.1)
                        .foregroundStyle(CorosColors.primaryText)

                    if vector.bioDate != latestBioDate {
                        Button {
                            onSelectBioDate(latestBioDate)
                        } label: {
                            Text("LATEST")
                                .font(CorosFonts.microAxis)
                                .tracking(1.0)
                                .foregroundStyle(CorosColors.mint)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(Color(hex: 0x0D0F12))
                        .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.5))
                )
            }
        }
    }

    private var zoneStatusBadge: (label: String, color: Color)? {
        switch vector.zone {
        case .activeCrash:
            return ("OUTSIDE EQUILIBRIUM", CorosColors.coral)
        case .perimeterWarning:
            return ("PERIMETER WARNING", Color(hex: 0xF27446))
        case .driftWatch:
            return ("DRIFT WATCH", CorosColors.amber)
        case .calm:
            return nil
        }
    }

    // MARK: - Orb Press-and-Hold Touch Target + Tactile Swell

    private func orbTouchTarget(orbPt: CGPoint) -> some View {
        let isPressingOrb = (pressingTarget == .orb)
        let swellColor = orbAccentColor

        return ZStack {
            Circle()
                .stroke(swellColor.opacity(isPressingOrb ? 0.90 : 0.0), lineWidth: 1.5)
                .frame(width: isPressingOrb ? 48 : 22, height: isPressingOrb ? 48 : 22)
                .animation(.easeOut(duration: 0.26), value: isPressingOrb)

            Circle()
                .fill(swellColor.opacity(isPressingOrb ? 0.22 : 0.001))
                .frame(width: 54, height: 54)
        }
        .frame(width: 54, height: 54)
        .contentShape(Circle())
        .onLongPressGesture(
            minimumDuration: 0.28,
            maximumDistance: 18,
            pressing: { isPressing in
                if isPressing {
                    pressingTarget = .orb
                    CorosHaptics.soft()
                } else if pressingTarget == .orb {
                    pressingTarget = nil
                }
            },
            perform: {
                pressingTarget = nil
                CorosHaptics.medium()
                withAnimation(.spring(response: 0.42, dampingFraction: 0.80)) {
                    activeLens = .orb
                }
            }
        )
        .onTapGesture {
            CorosHaptics.medium()
            withAnimation(.spring(response: 0.42, dampingFraction: 0.80)) {
                activeLens = .orb
            }
        }
        .position(orbPt)
        .accessibilityLabel("Current state orb")
        .accessibilityIdentifier("equilibrium_orb_target")
    }

    // MARK: - Expanded Circular Spatial Lens (Overtakes Equilibrium Circle)

    private func expandedCircularLens(content: SpatialLensContent, diameter: CGFloat) -> some View {
        let accent = CorosColors.accent(for: content.tone)
        let innerWide = diameter * 0.80
        let innerNarrow = diameter * 0.66

        return ZStack {
            // Deep tinted obsidian circular glass
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            accent.opacity(0.24),
                            Color(hex: 0x0B0D12).opacity(0.97),
                            Color(hex: 0x040507).opacity(0.99),
                        ],
                        center: .top,
                        startRadius: 12,
                        endRadius: diameter * 0.56
                    )
                )
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [accent.opacity(0.88), accent.opacity(0.32), accent.opacity(0.65)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.25
                        )
                )
                .shadow(color: accent.opacity(0.28), radius: 20, x: 0, y: 0)

            // Carefully chord-fitted typography so nothing ever clips the circular boundary
            VStack(spacing: 5.5) {
                Text(content.eyebrow)
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(accent)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .frame(maxWidth: innerNarrow)

                Text(content.headline)
                    .font(.system(size: 15.0, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: innerNarrow + 12)

                // Crisp live contrast rows vs personal baseline
                if !content.contrastPoints.isEmpty {
                    VStack(spacing: 3.5) {
                        ForEach(content.contrastPoints.prefix(3)) { pt in
                            HStack(spacing: 6) {
                                Text(pt.label)
                                    .font(.system(size: 8.8, weight: .medium, design: .monospaced))
                                    .tracking(0.8)
                                    .foregroundStyle(CorosColors.mutedLabel)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(pt.value)
                                    .font(.system(size: 10.6, weight: .medium, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(CorosColors.accent(for: pt.tone))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.white.opacity(0.045))
                            )
                        }
                    }
                    .frame(maxWidth: innerWide - 4)
                    .padding(.top, 1)
                }

                // Deep personal research note in the widest equatorial zone
                Text(content.researchNote)
                    .font(.system(size: 11.2, weight: .regular, design: .default))
                    .foregroundStyle(CorosColors.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(1.6)
                    .lineLimit(5)
                    .minimumScaleFactor(0.80)
                    .frame(maxWidth: innerWide + 6)

                Rectangle()
                    .fill(accent.opacity(0.32))
                    .frame(width: diameter * 0.42, height: 0.6)
                    .padding(.vertical, 1)

                // Single highest-leverage move tonight
                Text(content.tonightMove)
                    .font(.system(size: 11.0, weight: .medium, design: .default))
                    .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .lineSpacing(1.4)
                    .lineLimit(4)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: innerWide - 10)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 14)
        }
        .frame(width: diameter, height: diameter)
        .clipShape(Circle())
        .accessibilityIdentifier("expanded_equilibrium_lens")
    }

    private func lensContent(for target: ActiveLensTarget) -> SpatialLensContent {
        switch target {
        case .orb:
            return PersonalResearchEngine.orbLens(snapshot: snapshot)
        case .driver(let name):
            return PersonalResearchEngine.driverLens(driverId: name, snapshot: snapshot)
        }
    }

    // MARK: - Geometry (Generous Outer Margin — Fixes Priority 0 Bug #3)

    private func computeRingRadius(for size: CGSize) -> CGFloat {
        let maxRx = max(40.0, (size.width - 182.0) / 2.0)
        let maxRy = max(40.0, (size.height - 104.0) / 2.0)
        let candidate = min(maxRx, maxRy)
        return candidate.isFinite ? candidate : 104.0
    }

    private func pointForVector(_ v: EquilibriumVector, center: CGPoint, radius: CGFloat) -> CGPoint {
        let safeR = v.radius.finiteOrNil ?? 0.25
        let safeA = v.angleRadians.finiteOrNil ?? 0.0
        let clampedNormR: Double
        if v.zone == .activeCrash {
            clampedNormR = min(1.08, max(1.05, safeR))
        } else {
            clampedNormR = min(0.98, max(0.05, safeR))
        }
        let rPx = CGFloat(clampedNormR) * radius
        let x = center.x + CGFloat(sin(safeA)) * rPx
        let y = center.y - CGFloat(cos(safeA)) * rPx
        return CGPoint(x: x.isFinite ? x : center.x, y: y.isFinite ? y : center.y)
    }

    // MARK: - Canvas Drawing Layers

    private func drawConcentricGuides(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let isWarningOrCrash = (vector.zone == .perimeterWarning || vector.zone == .activeCrash)

        // Subtle cardinal crosshairs
        var cross = Path()
        cross.move(to: CGPoint(x: center.x, y: center.y - radius + 11))
        cross.addLine(to: CGPoint(x: center.x, y: center.y + radius - 11))
        cross.move(to: CGPoint(x: center.x - radius + 11, y: center.y))
        cross.addLine(to: CGPoint(x: center.x + radius - 11, y: center.y))
        context.stroke(cross, with: .color(Color(hex: 0x16191E)), lineWidth: 0.5)

        // Inner ring 1 (34%)
        let r1 = radius * 0.34
        let inner1 = Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2))
        context.stroke(inner1, with: .color(Color(hex: 0x1C2027)), lineWidth: 0.6)

        // Inner ring 2 (68% perimeter threshold)
        let r2 = radius * 0.68
        let inner2 = Path(ellipseIn: CGRect(x: center.x - r2, y: center.y - r2, width: r2 * 2, height: r2 * 2))
        if isWarningOrCrash {
            context.stroke(
                inner2,
                with: .color(Color(hex: 0x262B33)),
                style: StrokeStyle(lineWidth: 0.65, dash: [3, 3])
            )
        } else {
            context.stroke(inner2, with: .color(Color(hex: 0x1A1E24)), lineWidth: 0.6)
        }

        // Inner tick rail ring (R - 11)
        let rTickIn = radius - 11.0
        let tickRail = Path(
            ellipseIn: CGRect(x: center.x - rTickIn, y: center.y - rTickIn, width: rTickIn * 2, height: rTickIn * 2)
        )
        context.stroke(tickRail, with: .color(Color(hex: 0x22262E)), lineWidth: 0.5)

        // Center calibration +
        var plus = Path()
        let pLen: CGFloat = 6.5
        plus.move(to: CGPoint(x: center.x - pLen, y: center.y))
        plus.addLine(to: CGPoint(x: center.x + pLen, y: center.y))
        plus.move(to: CGPoint(x: center.x, y: center.y - pLen))
        plus.addLine(to: CGPoint(x: center.x, y: center.y + pLen))
        context.stroke(plus, with: .color(Color(hex: 0x3A3F4A)), lineWidth: 0.8)
    }

    private func drawCalibrationTicksAndArc(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let orbAngle = vector.angleRadians.finiteOrNil ?? 0.0
        let threatHalfSpan: Double
        let threatColor: Color
        switch vector.zone {
        case .activeCrash:
            threatHalfSpan = .pi * 0.30
            threatColor = CorosColors.coral
        case .perimeterWarning:
            threatHalfSpan = .pi * 0.27
            threatColor = Color(hex: 0xF27446)
        case .driftWatch:
            threatHalfSpan = .pi * 0.16
            threatColor = CorosColors.amber
        case .calm:
            threatHalfSpan = 0.0
            threatColor = CorosColors.mint
        }

        // Outer perimeter ring
        let outerRing = Path(
            ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        )
        context.stroke(outerRing, with: .color(Color(hex: 0x3C414C)), lineWidth: 0.75)

        // 120 fine radial calibration ticks
        let tickCount = 120
        for i in 0..<tickCount {
            let theta = (Double(i) / Double(tickCount)) * 2.0 * Double.pi
            let isCardinal = (i % 30 == 0)
            let isMajor = (i % 10 == 0)
            let innerLen: CGFloat = isCardinal ? 11.0 : (isMajor ? 9.5 : 5.5)
            let outerExt: CGFloat = isCardinal ? 6.0 : 0.0

            let sinT = CGFloat(sin(theta))
            let cosT = CGFloat(cos(theta))
            let p0 = CGPoint(x: center.x + sinT * (radius - innerLen), y: center.y - cosT * (radius - innerLen))
            let p1 = CGPoint(x: center.x + sinT * (radius + outerExt), y: center.y - cosT * (radius + outerExt))

            var tickPath = Path()
            tickPath.move(to: p0)
            tickPath.addLine(to: p1)

            let angularDiff = abs(shortestAngleDelta(theta, orbAngle))
            let inThreatArc = threatHalfSpan > 0.0 && angularDiff <= threatHalfSpan

            if inThreatArc {
                let falloff = max(0.35, 1.0 - (angularDiff / threatHalfSpan) * 0.65)
                context.stroke(
                    tickPath,
                    with: .color(threatColor.opacity(falloff)),
                    lineWidth: isCardinal ? 1.3 : (isMajor ? 1.0 : 0.7)
                )
            } else {
                let color = isCardinal ? Color(hex: 0x565C68) : (isMajor ? Color(hex: 0x3F444F) : Color(hex: 0x2B2F37))
                context.stroke(tickPath, with: .color(color), lineWidth: isCardinal ? 0.9 : 0.6)
            }
        }

        // Glowing perimeter threat arc
        if threatHalfSpan > 0.0 {
            let startA = Angle(radians: orbAngle - threatHalfSpan - Double.pi / 2.0)
            let endA = Angle(radians: orbAngle + threatHalfSpan - Double.pi / 2.0)

            var arcPath = Path()
            arcPath.addArc(center: center, radius: radius, startAngle: startA, endAngle: endA, clockwise: false)

            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 6))
                layer.stroke(
                    arcPath,
                    with: .color(threatColor.opacity(vector.zone == .driftWatch ? 0.45 : 0.80)),
                    style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                )
            }
            context.stroke(
                arcPath,
                with: .color(threatColor),
                style: StrokeStyle(lineWidth: vector.zone == .driftWatch ? 1.4 : 2.0, lineCap: .round)
            )
        }
    }

    private func drawDriverPressArc(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        guard case .driver(let name) = pressingTarget else { return }
        let driverCenterAngle: Double
        switch name {
        case "BED STRESS": driverCenterAngle = 0.0
        case "HRV LOCK": driverCenterAngle = Double.pi * 0.5
        case "3H COOLING": driverCenterAngle = Double.pi
        default: driverCenterAngle = -Double.pi * 0.5
        }
        let halfSpan = Double.pi * 0.22
        let startA = Angle(radians: driverCenterAngle - halfSpan - Double.pi / 2.0)
        let endA = Angle(radians: driverCenterAngle + halfSpan - Double.pi / 2.0)

        var arc = Path()
        arc.addArc(center: center, radius: radius, startAngle: startA, endAngle: endA, clockwise: false)
        let glowColor = CorosColors.mint
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 7))
            layer.stroke(arc, with: .color(glowColor.opacity(0.85)), style: StrokeStyle(lineWidth: 5.0, lineCap: .round))
        }
        context.stroke(arc, with: .color(CorosColors.primaryText), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }

    private func drawTrailAndOrb(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        let trail = trail7Days.isEmpty ? [vector] : trail7Days
        let isWarm = (vector.zone == .perimeterWarning || vector.zone == .activeCrash)
        let isDrift = (vector.zone == .driftWatch)

        let orbPt = pointForVector(vector, center: center, radius: radius)
        if vector.zone == .activeCrash {
            var tether = Path()
            tether.move(to: center)
            tether.addLine(to: orbPt)
            context.stroke(
                tether,
                with: .color(CorosColors.coral.opacity(0.45)),
                style: StrokeStyle(lineWidth: 0.75, dash: [2, 3])
            )
        }

        let count = trail.count
        if count > 1 {
            for idx in 0..<(count - 1) {
                let pt = pointForVector(trail[idx], center: center, radius: radius)
                let progress = Double(idx + 1) / Double(count)
                let dotR = CGFloat(1.3 + 1.5 * progress)
                let opacity = 0.14 + 0.58 * progress
                let dotColor: Color
                if isWarm {
                    dotColor = Color(hex: 0xF27649).opacity(opacity)
                } else if isDrift {
                    dotColor = CorosColors.amber.opacity(opacity)
                } else {
                    dotColor = Color(hex: 0x8CA8A0).opacity(opacity)
                }
                let dotRect = CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)
                context.fill(Path(ellipseIn: dotRect), with: .color(dotColor))
            }
        }

        let swellScale: CGFloat = (pressingTarget == .orb) ? 1.24 : 1.0
        switch vector.zone {
        case .calm:
            let bloomR: CGFloat = 24 * swellScale
            let bloomRect = CGRect(x: orbPt.x - bloomR, y: orbPt.y - bloomR, width: bloomR * 2, height: bloomR * 2)
            context.fill(
                Path(ellipseIn: bloomRect),
                with: .radialGradient(
                    Gradient(colors: [CorosColors.mint.opacity(0.40), CorosColors.mint.opacity(0.08), .clear]),
                    center: orbPt,
                    startRadius: 4,
                    endRadius: bloomR
                )
            )
            let haloR: CGFloat = 13.0 * swellScale
            let haloRect = CGRect(x: orbPt.x - haloR, y: orbPt.y - haloR, width: haloR * 2, height: haloR * 2)
            context.stroke(Path(ellipseIn: haloRect), with: .color(CorosColors.mint.opacity(0.42)), lineWidth: 1.0)

            let coreR: CGFloat = 8.5 * swellScale
            let coreRect = CGRect(x: orbPt.x - coreR, y: orbPt.y - coreR, width: coreR * 2, height: coreR * 2)
            context.fill(
                Path(ellipseIn: coreRect),
                with: .radialGradient(
                    Gradient(colors: [Color(hex: 0xE6FFF5), Color(hex: 0xA8F2D6)]),
                    center: orbPt,
                    startRadius: 0,
                    endRadius: coreR
                )
            )

        case .driftWatch:
            let bloomR: CGFloat = 24 * swellScale
            let bloomRect = CGRect(x: orbPt.x - bloomR, y: orbPt.y - bloomR, width: bloomR * 2, height: bloomR * 2)
            context.fill(
                Path(ellipseIn: bloomRect),
                with: .radialGradient(
                    Gradient(colors: [CorosColors.amber.opacity(0.42), .clear]),
                    center: orbPt,
                    startRadius: 3,
                    endRadius: bloomR
                )
            )
            let haloR: CGFloat = 13.0 * swellScale
            let haloRect = CGRect(x: orbPt.x - haloR, y: orbPt.y - haloR, width: haloR * 2, height: haloR * 2)
            context.stroke(Path(ellipseIn: haloRect), with: .color(CorosColors.amber.opacity(0.65)), lineWidth: 1.1)

            let coreR: CGFloat = 8.5 * swellScale
            let coreRect = CGRect(x: orbPt.x - coreR, y: orbPt.y - coreR, width: coreR * 2, height: coreR * 2)
            context.fill(Path(ellipseIn: coreRect), with: .color(CorosColors.amber))

        case .perimeterWarning:
            let warnColor = Color(hex: 0xF27244)
            let bloomR: CGFloat = 26 * swellScale
            let bloomRect = CGRect(x: orbPt.x - bloomR, y: orbPt.y - bloomR, width: bloomR * 2, height: bloomR * 2)
            context.fill(
                Path(ellipseIn: bloomRect),
                with: .radialGradient(
                    Gradient(colors: [warnColor.opacity(0.55), warnColor.opacity(0.14), .clear]),
                    center: orbPt,
                    startRadius: 4,
                    endRadius: bloomR
                )
            )
            let contractedR: CGFloat = 13.5 * swellScale
            let contractedRect = CGRect(
                x: orbPt.x - contractedR,
                y: orbPt.y - contractedR,
                width: contractedR * 2,
                height: contractedR * 2
            )
            context.stroke(Path(ellipseIn: contractedRect), with: .color(Color(hex: 0xFF9F7A).opacity(0.85)), lineWidth: 1.2)

            let coreR: CGFloat = 8.5 * swellScale
            let coreRect = CGRect(x: orbPt.x - coreR, y: orbPt.y - coreR, width: coreR * 2, height: coreR * 2)
            context.fill(
                Path(ellipseIn: coreRect),
                with: .radialGradient(
                    Gradient(colors: [Color(hex: 0xFF9B6A), warnColor]),
                    center: orbPt,
                    startRadius: 0,
                    endRadius: coreR
                )
            )

        case .activeCrash:
            let bloomR: CGFloat = 26 * swellScale
            let bloomRect = CGRect(x: orbPt.x - bloomR, y: orbPt.y - bloomR, width: bloomR * 2, height: bloomR * 2)
            context.fill(
                Path(ellipseIn: bloomRect),
                with: .radialGradient(
                    Gradient(colors: [CorosColors.coral.opacity(0.65), CorosColors.coral.opacity(0.16), .clear]),
                    center: orbPt,
                    startRadius: 4,
                    endRadius: bloomR
                )
            )
            let contractedR: CGFloat = 13.0 * swellScale
            let contractedRect = CGRect(
                x: orbPt.x - contractedR,
                y: orbPt.y - contractedR,
                width: contractedR * 2,
                height: contractedR * 2
            )
            context.stroke(Path(ellipseIn: contractedRect), with: .color(CorosColors.coral), lineWidth: 1.3)

            let coreR: CGFloat = 8.2 * swellScale
            let coreRect = CGRect(x: orbPt.x - coreR, y: orbPt.y - coreR, width: coreR * 2, height: coreR * 2)
            context.fill(Path(ellipseIn: coreRect), with: .color(CorosColors.coral))
        }
    }

    // MARK: - 4 Interactive Cardinal Perimeter Drivers (High-Priority >=48pt Hit Targets Above Orb)

    @ViewBuilder
    private func cardinalLabels(center: CGPoint, radius: CGFloat) -> some View {
        // 12 o'clock: BED STRESS (comfortably clears 12-o'clock crash orb halo)
        driverChip(
            driverId: "BED STRESS",
            accessibilityId: "driver_bed_stress",
            displayText: "BED STRESS",
            alignment: .center,
            width: 112
        )
        .position(x: center.x, y: center.y - radius - 42)

        // 6 o'clock: 3H COOLING
        driverChip(
            driverId: "3H COOLING",
            accessibilityId: "driver_3h_cooling",
            displayText: "3H COOLING",
            alignment: .center,
            width: 112
        )
        .position(x: center.x, y: center.y + radius + 42)

        // 3 o'clock: HRV LOCK
        driverChip(
            driverId: "HRV LOCK",
            accessibilityId: "driver_hrv_lock",
            displayText: "HRV\nLOCK",
            alignment: .leading,
            width: 68
        )
        .position(x: center.x + radius + 58, y: center.y)

        // 9 o'clock: TRAVEL / LOAD
        driverChip(
            driverId: "TRAVEL / LOAD",
            accessibilityId: "driver_travel_load",
            displayText: "TRAVEL\n/ LOAD",
            alignment: .trailing,
            width: 72
        )
        .position(x: center.x - radius - 60, y: center.y)
    }

    private func driverChip(
        driverId: String,
        accessibilityId: String,
        displayText: String,
        alignment: TextAlignment,
        width: CGFloat
    ) -> some View {
        let isHot = isDriverHighlighted(driverId)
        let isPressing = (pressingTarget == .driver(driverId))
        let color: Color = isPressing ? CorosColors.primaryText : (isHot ? highlightColor : CorosColors.mutedLabel)

        return Text(displayText)
            .font(CorosFonts.microAxis)
            .tracking(1.1)
            .multilineTextAlignment(alignment)
            .foregroundStyle(color)
            .frame(
                minWidth: max(54, width),
                minHeight: 48,
                alignment: alignment == .leading ? .leading : (alignment == .trailing ? .trailing : .center)
            )
            .scaleEffect(isPressing ? 1.08 : 1.0)
            .animation(.easeOut(duration: 0.16), value: isPressing)
            .contentShape(Rectangle())
            .highPriorityGesture(
                LongPressGesture(minimumDuration: 0.24, maximumDistance: 22)
                    .onChanged { _ in
                        pressingTarget = .driver(driverId)
                        CorosHaptics.soft()
                    }
                    .onEnded { _ in
                        pressingTarget = nil
                        CorosHaptics.medium()
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.80)) {
                            activeLens = .driver(driverId)
                        }
                    }
            )
            .simultaneousGesture(
                TapGesture()
                    .onEnded {
                        pressingTarget = nil
                        CorosHaptics.medium()
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.80)) {
                            activeLens = .driver(driverId)
                        }
                    }
            )
            .accessibilityIdentifier(accessibilityId)
            .accessibilityLabel(driverId)
    }

    private func isDriverHighlighted(_ name: String) -> Bool {
        guard vector.zone != .calm else { return false }
        return vector.dominantDriver == name
    }

    private var highlightColor: Color {
        switch vector.zone {
        case .activeCrash: return CorosColors.coral
        case .perimeterWarning: return Color(hex: 0xF27446)
        case .driftWatch: return CorosColors.amber
        case .calm: return CorosColors.mutedLabel
        }
    }

    private var orbAccentColor: Color {
        switch vector.zone {
        case .calm: return CorosColors.mint
        case .driftWatch: return CorosColors.amber
        case .perimeterWarning: return Color(hex: 0xF27244)
        case .activeCrash: return CorosColors.coral
        }
    }

    // MARK: - Launch Arg Deterministic Initial Lens

    private func applyInitialLensIfNeeded() {
        guard !didApplyInitialLens, let raw = initialExpandedLens else { return }
        didApplyInitialLens = true
        switch raw {
        case "orb": activeLens = .orb
        case "bed_stress": activeLens = .driver("BED STRESS")
        case "hrv_lock": activeLens = .driver("HRV LOCK")
        case "3h_cooling": activeLens = .driver("3H COOLING")
        case "travel_load": activeLens = .driver("TRAVEL / LOAD")
        default: break
        }
    }

    // MARK: - 7-Day Trail Scrubbing + Light Haptics

    private func handleScrub(location: CGPoint, center: CGPoint, radius: CGFloat) {
        guard trail7Days.count > 1 else { return }
        var bestMatch: EquilibriumVector?
        var bestDist: CGFloat = 44.0

        for item in trail7Days {
            let pt = pointForVector(item, center: center, radius: radius)
            let d = hypot(location.x - pt.x, location.y - pt.y)
            if d < bestDist {
                bestDist = d
                bestMatch = item
            }
        }

        if let matched = bestMatch {
            isScrubbing = true
            if matched.bioDate != vector.bioDate {
                if matched.bioDate != lastHapticDate {
                    lastHapticDate = matched.bioDate
                    CorosHaptics.light()
                }
                onSelectBioDate(matched.bioDate)
            }
        }
    }

    private func shortestAngleDelta(_ a: Double, _ b: Double) -> Double {
        var diff = (a - b).truncatingRemainder(dividingBy: 2.0 * Double.pi)
        if diff > Double.pi { diff -= 2.0 * Double.pi }
        if diff < -Double.pi { diff += 2.0 * Double.pi }
        return diff
    }

    private var zoneAccessibilityDescription: String {
        switch vector.zone {
        case .calm: return "calm recovery circle"
        case .driftWatch: return "early drift watch"
        case .perimeterWarning: return "edge early warning"
        case .activeCrash: return "outside recovery circle"
        }
    }
}
