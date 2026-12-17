import SwiftUI
import CorosLabCore

// MARK: - 3D Projected Topo Path Data (Sendable, Off-Main-Thread Precomputed)

struct TopoVertex3D: Sendable, Equatable {
    let x: Double
    let y: Double
    let z: Double
    let rawValue: Double?
}

struct TopoPathModel: Sendable, Equatable {
    enum Mode: Sendable, Equatable {
        case elevation3D(minAltM: Double, maxAltM: Double, minIndex: Int, maxIndex: Int)
        case flatOpenWater(waterTempC: Double?, apexIndex: Int)
        case flatTrack(repCount: Int, apexIndex: Int)
        case flatRoute(apexIndex: Int)
        case indoorHrRibbon(minHrBpm: Double, maxHrBpm: Double, maxIndex: Int)
        case empty
    }

    let vertices: [TopoVertex3D]
    let mode: Mode

    /// Builds a finite-guarded 3D geometry model off the main thread.
    /// Water temp is strictly ignored unless `subSport == "open_water_swim"`.
    static func build(
        gpsPoints: [GPSPoint],
        telemetry: Telemetry1HzSeries?,
        subSport: String,
        waterTempC: Double?,
        trackRepCount: Int = 0,
        maxVertices: Int = 220
    ) -> TopoPathModel {
        let validGps = gpsPoints.filter {
            $0.lat.isFinite && $0.lon.isFinite
                && abs($0.lat) <= 90.0 && abs($0.lon) <= 180.0
                && !($0.lat == 0.0 && $0.lon == 0.0)
        }

        let safeWaterTemp = (subSport == "open_water_swim") ? waterTempC.finiteOrNil : nil

        if validGps.count >= 2 {
            return buildGPSModel(
                validGps: validGps,
                telemetry: telemetry,
                subSport: subSport,
                waterTempC: safeWaterTemp,
                trackRepCount: trackRepCount,
                maxVertices: maxVertices
            )
        }

        return buildIndoorHRModel(telemetry: telemetry, maxVertices: maxVertices)
    }

    private static func buildGPSModel(
        validGps: [GPSPoint],
        telemetry: Telemetry1HzSeries?,
        subSport: String,
        waterTempC: Double?,
        trackRepCount: Int,
        maxVertices: Int
    ) -> TopoPathModel {
        let sampledGps = downsample(validGps, targetCount: maxVertices)
        let n = sampledGps.count
        guard n >= 2 else { return TopoPathModel(vertices: [], mode: .empty) }

        var meanLat = 0.0
        for p in sampledGps { meanLat += p.lat }
        meanLat /= Double(n)
        let cosLat = max(0.05, cos(meanLat * Double.pi / 180.0))

        var xs = [Double](repeating: 0.0, count: n)
        var ys = [Double](repeating: 0.0, count: n)
        var minX = Double.greatestFiniteMagnitude
        var maxX = -Double.greatestFiniteMagnitude
        var minY = Double.greatestFiniteMagnitude
        var maxY = -Double.greatestFiniteMagnitude

        for i in 0..<n {
            let xm = sampledGps[i].lon * cosLat * 111_320.0
            let ym = sampledGps[i].lat * 111_320.0
            xs[i] = xm
            ys[i] = ym
            if xm < minX { minX = xm }
            if xm > maxX { maxX = xm }
            if ym < minY { minY = ym }
            if ym > maxY { maxY = ym }
        }

        let cx = (minX + maxX) * 0.5
        let cy = (minY + maxY) * 0.5
        let span = max(maxX - minX, maxY - minY, 1.0)
        let invHalfSpan = 2.0 / span

        var alts = [Double?](repeating: nil, count: n)
        if subSport != "open_water_swim" && subSport != "track_run",
           let tAlt = telemetry?.altitudeM, !tAlt.isEmpty {
            let finiteIndices = tAlt.indices.filter { tAlt[$0].finiteOrNil != nil }
            if finiteIndices.count >= 2 {
                let rawAlts = finiteIndices.compactMap { tAlt[$0].finiteOrNil }
                let m = rawAlts.count
                for i in 0..<n {
                    let frac = Double(i) / Double(max(1, n - 1))
                    let pos = frac * Double(m - 1)
                    let lo = max(0, min(m - 1, Int(floor(pos))))
                    let hi = max(0, min(m - 1, Int(ceil(pos))))
                    let t = pos - Double(lo)
                    let val = rawAlts[lo] * (1.0 - t) + rawAlts[hi] * t
                    alts[i] = val.finiteOrNil
                }
                alts = smoothOptionalSeries(alts, radius: 2)
            }
        }

        let finiteAlts = alts.compactMap { $0.finiteOrNil }
        let minAlt = finiteAlts.min()
        let maxAlt = finiteAlts.max()
        let altSpan = (minAlt != nil && maxAlt != nil) ? (maxAlt! - minAlt!) : 0.0

        let isFlatRibbon = (subSport == "open_water_swim") || (subSport == "track_run") || (altSpan < 2.0)

        var vertices: [TopoVertex3D] = []
        vertices.reserveCapacity(n)

        if !isFlatRibbon, let lo = minAlt, let hi = maxAlt, altSpan >= 2.0 {
            var minIdx = 0
            var maxIdx = 0
            var bestMin = Double.greatestFiniteMagnitude
            var bestMax = -Double.greatestFiniteMagnitude

            for i in 0..<n {
                let nx = ((xs[i] - cx) * invHalfSpan).finiteOrNil ?? 0.0
                let ny = (-((ys[i] - cy) * invHalfSpan)).finiteOrNil ?? 0.0
                let rawA = alts[i].finiteOrNil ?? lo
                let normA = max(0.0, min(1.0, (rawA - lo) / altSpan))
                let z = 0.09 + normA * 0.36

                if rawA < bestMin {
                    bestMin = rawA
                    minIdx = i
                }
                if rawA > bestMax {
                    bestMax = rawA
                    maxIdx = i
                }

                vertices.append(TopoVertex3D(x: nx, y: ny, z: z, rawValue: rawA - lo))
            }

            return TopoPathModel(
                vertices: vertices,
                mode: .elevation3D(minAltM: lo, maxAltM: hi, minIndex: minIdx, maxIndex: maxIdx)
            )
        } else {
            var apexIdx = 0
            var bestTopY = Double.greatestFiniteMagnitude
            for i in 0..<n {
                let nx = ((xs[i] - cx) * invHalfSpan).finiteOrNil ?? 0.0
                let ny = (-((ys[i] - cy) * invHalfSpan)).finiteOrNil ?? 0.0
                if ny < bestTopY {
                    bestTopY = ny
                    apexIdx = i
                }
                vertices.append(TopoVertex3D(x: nx, y: ny, z: 0.14, rawValue: waterTempC))
            }

            if subSport == "open_water_swim" {
                return TopoPathModel(
                    vertices: vertices,
                    mode: .flatOpenWater(waterTempC: waterTempC, apexIndex: apexIdx)
                )
            } else if subSport == "track_run" {
                return TopoPathModel(
                    vertices: vertices,
                    mode: .flatTrack(repCount: trackRepCount, apexIndex: apexIdx)
                )
            } else {
                return TopoPathModel(
                    vertices: vertices,
                    mode: .flatRoute(apexIndex: apexIdx)
                )
            }
        }
    }

    private static func buildIndoorHRModel(
        telemetry: Telemetry1HzSeries?,
        maxVertices: Int
    ) -> TopoPathModel {
        guard let hrRaw = telemetry?.heartRateBpm else {
            return TopoPathModel(vertices: [], mode: .empty)
        }
        let validHr = hrRaw.compactMap { v -> Double? in
            guard let x = v.finiteOrNil, x >= 35.0, x <= 220.0 else { return nil }
            return x
        }
        guard validHr.count >= 4 else {
            return TopoPathModel(vertices: [], mode: .empty)
        }

        let target = min(maxVertices, max(24, min(validHr.count, 140)))
        var binned = [Double](repeating: 0.0, count: target)
        for i in 0..<target {
            let lo = i * validHr.count / target
            let hi = max(lo + 1, (i + 1) * validHr.count / target)
            var sum = 0.0
            for j in lo..<min(hi, validHr.count) { sum += validHr[j] }
            binned[i] = sum / Double(max(1, min(hi, validHr.count) - lo))
        }

        let minHr = binned.min() ?? 60.0
        let maxHr = binned.max() ?? 160.0
        let span = max(10.0, maxHr - minHr)

        var maxIdx = 0
        var peakVal = -Double.greatestFiniteMagnitude
        var vertices: [TopoVertex3D] = []
        vertices.reserveCapacity(target)

        for i in 0..<target {
            let frac = Double(i) / Double(max(1, target - 1))
            let nx = -0.92 + frac * 1.84
            let ny = sin(frac * Double.pi * 1.5) * 0.22
            let hr = binned[i]
            let z = 0.08 + max(0.0, min(1.0, (hr - minHr) / span)) * 0.36
            if hr > peakVal {
                peakVal = hr
                maxIdx = i
            }
            vertices.append(TopoVertex3D(x: nx, y: ny, z: z, rawValue: hr))
        }

        return TopoPathModel(
            vertices: vertices,
            mode: .indoorHrRibbon(minHrBpm: minHr, maxHrBpm: maxHr, maxIndex: maxIdx)
        )
    }

    private static func downsample(_ points: [GPSPoint], targetCount: Int) -> [GPSPoint] {
        guard points.count > targetCount, targetCount >= 2 else { return points }
        var out: [GPSPoint] = []
        out.reserveCapacity(targetCount)
        let lastIdx = points.count - 1
        for i in 0..<targetCount {
            let idx = Int((Double(i) * Double(lastIdx) / Double(targetCount - 1)).rounded())
            out.append(points[max(0, min(lastIdx, idx))])
        }
        return out
    }

    private static func smoothOptionalSeries(_ arr: [Double?], radius: Int) -> [Double?] {
        let n = arr.count
        guard n > 2, radius > 0 else { return arr }
        var out = [Double?](repeating: nil, count: n)
        for i in 0..<n {
            var sum = 0.0
            var count = 0
            let lo = max(0, i - radius)
            let hi = min(n - 1, i + radius)
            for j in lo...hi {
                if let v = arr[j].finiteOrNil {
                    sum += v
                    count += 1
                }
            }
            out[i] = count > 0 ? (sum / Double(count)).finiteOrNil : arr[i]
        }
        return out
    }
}

// MARK: - Floating 3D Extruded Route Path View

public struct FloatingTopoPathView: View {
    let model: TopoPathModel
    let subSport: String

    @State private var azimuthRad: Double = -0.45
    @State private var tiltRad: Double = 0.58
    @State private var dragStartAzimuth: Double = -0.45
    @State private var dragStartTilt: Double = 0.58
    @State private var isDragging: Bool = false

    private static let defaultAzimuth: Double = -0.45
    private static let defaultTilt: Double = 0.58

    init(model: TopoPathModel, subSport: String) {
        self.model = model
        self.subSport = subSport
    }

    public var body: some View {
        Canvas { context, size in
            guard size.width > 10, size.height > 10 else { return }

            drawDotGrid(in: &context, size: size)

            guard model.vertices.count >= 2 else {
                drawEmptyPlaceholder(in: &context, size: size)
                return
            }

            let az = azimuthRad.finiteOrNil ?? Self.defaultAzimuth
            let tilt = max(0.24, min(1.18, tiltRad.finiteOrNil ?? Self.defaultTilt))

            let cosAz = cos(az)
            let sinAz = sin(az)
            let sinTilt = sin(tilt)
            let cosTilt = cos(tilt)

            struct ProjectedVertex {
                let rawX: Double
                let rawYTop: Double
                let rawYBase: Double
                let depth: Double
            }

            var rawProj: [ProjectedVertex] = []
            rawProj.reserveCapacity(model.vertices.count)

            var minPX = Double.greatestFiniteMagnitude
            var maxPX = -Double.greatestFiniteMagnitude
            var minPY = Double.greatestFiniteMagnitude
            var maxPY = -Double.greatestFiniteMagnitude

            for v in model.vertices {
                let rx = v.x * cosAz - v.y * sinAz
                let ry = v.x * sinAz + v.y * cosAz
                let yBase = ry * sinTilt
                let yTop = yBase - v.z * cosTilt * 1.55

                guard rx.isFinite, yBase.isFinite, yTop.isFinite, ry.isFinite else { continue }
                rawProj.append(ProjectedVertex(rawX: rx, rawYTop: yTop, rawYBase: yBase, depth: ry))

                if rx < minPX { minPX = rx }
                if rx > maxPX { maxPX = rx }
                if yTop < minPY { minPY = yTop }
                if yBase > maxPY { maxPY = yBase }
                if yTop > maxPY { maxPY = yTop }
                if yBase < minPY { minPY = yBase }
            }

            guard rawProj.count >= 2 else { return }

            let spanX = max(0.35, maxPX - minPX)
            let spanY = max(0.35, maxPY - minPY)

            let padX = size.width * 0.14
            let padTop = size.height * 0.22
            let padBottom = size.height * 0.12
            let availW = max(10.0, size.width - padX * 2.0)
            let availH = max(10.0, size.height - padTop - padBottom)
            let scale = min(availW / spanX, availH / spanY)
            guard scale.isFinite, scale > 0 else { return }

            let midRawX = (minPX + maxPX) * 0.5
            let midRawY = (minPY + maxPY) * 0.5
            let centerX = size.width * 0.5
            let centerY = padTop + availH * 0.52

            struct ScreenVertex {
                let top: CGPoint
                let base: CGPoint
                let depth: Double
            }

            let screenVerts: [ScreenVertex] = rawProj.map { p in
                let sx = centerX + (p.rawX - midRawX) * scale
                let syTop = centerY + (p.rawYTop - midRawY) * scale
                let syBase = centerY + (p.rawYBase - midRawY) * scale
                return ScreenVertex(
                    top: CGPoint(x: sx, y: syTop),
                    base: CGPoint(x: sx, y: syBase),
                    depth: p.depth
                )
            }

            let isBaySwim: Bool
            if case .flatOpenWater = model.mode, subSport == "open_water_swim" {
                isBaySwim = true
            } else {
                isBaySwim = false
            }

            let ribbonColor = isBaySwim ? CorosColors.bayCyan : Color.white
            let minDepth = screenVerts.map(\.depth).min() ?? -1.0
            let maxDepth = screenVerts.map(\.depth).max() ?? 1.0
            let depthSpan = max(0.001, maxDepth - minDepth)

            var segmentIndices = Array(0..<(screenVerts.count - 1))
            segmentIndices.sort { lhs, rhs in
                let dl = (screenVerts[lhs].depth + screenVerts[lhs + 1].depth) * 0.5
                let dr = (screenVerts[rhs].depth + screenVerts[rhs + 1].depth) * 0.5
                return dl < dr
            }

            for idx in segmentIndices {
                let a = screenVerts[idx]
                let b = screenVerts[idx + 1]

                var quad = Path()
                quad.move(to: a.top)
                quad.addLine(to: b.top)
                quad.addLine(to: b.base)
                quad.addLine(to: a.base)
                quad.closeSubpath()

                let avgDepth = (a.depth + b.depth) * 0.5
                let depthNorm = max(0.0, min(1.0, (avgDepth - minDepth) / depthSpan))
                let topAlpha = (isBaySwim ? 0.24 : 0.34) * (0.55 + 0.45 * depthNorm)
                let midAlpha = topAlpha * 0.42

                let minY = min(a.top.y, b.top.y)
                let maxY = max(a.base.y, b.base.y)
                guard minY.isFinite, maxY.isFinite, maxY > minY + 0.5 else { continue }

                let gradient = Gradient(stops: [
                    .init(color: ribbonColor.opacity(topAlpha), location: 0.0),
                    .init(color: ribbonColor.opacity(midAlpha), location: 0.48),
                    .init(color: Color.black.opacity(0.0), location: 1.0),
                ])

                context.fill(
                    quad,
                    with: .linearGradient(
                        gradient,
                        startPoint: CGPoint(x: 0, y: minY),
                        endPoint: CGPoint(x: 0, y: maxY)
                    )
                )
            }

            var topPath = Path()
            topPath.move(to: screenVerts[0].top)
            for i in 1..<screenVerts.count {
                topPath.addLine(to: screenVerts[i].top)
            }

            let strokeStyleGlow = StrokeStyle(lineWidth: 6.0, lineCap: .round, lineJoin: .round)
            context.stroke(
                topPath,
                with: .color((isBaySwim ? CorosColors.bayCyan : Color.white).opacity(0.20)),
                style: strokeStyleGlow
            )

            let strokeStyleCore = StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
            context.stroke(topPath, with: .color(.white), style: strokeStyleCore)

            // Sport-accurate callouts via PersonalResearchEngine.classifyTopoCallout (ZERO Bay temp on tracks, ZERO negative GPS noise!)
            switch model.mode {
            case let .elevation3D(minAltM, maxAltM, minIndex, maxIndex):
                let callout = PersonalResearchEngine.classifyTopoCallout(
                    subSport: subSport,
                    waterTempC: nil,
                    minAltM: minAltM,
                    maxAltM: maxAltM
                )
                let clampedMax = max(0, min(screenVerts.count - 1, maxIndex))
                let clampedMin = max(0, min(screenVerts.count - 1, minIndex))
                let pMax = screenVerts[clampedMax].top
                let pMin = screenVerts[clampedMin].top

                drawCallout(
                    in: &context,
                    anchor: pMax,
                    text: callout.primaryLabel,
                    leaderLength: 28,
                    size: size,
                    accentColor: .white
                )

                let dist = hypot(pMax.x - pMin.x, pMax.y - pMin.y)
                if dist > 48, let sec = callout.secondaryLabel {
                    drawCallout(
                        in: &context,
                        anchor: pMin,
                        text: sec,
                        leaderLength: 22,
                        size: size,
                        accentColor: CorosColors.secondaryText
                    )
                }

            case let .flatOpenWater(waterTempC, apexIndex):
                let callout = PersonalResearchEngine.classifyTopoCallout(
                    subSport: "open_water_swim",
                    waterTempC: waterTempC,
                    minAltM: nil,
                    maxAltM: nil
                )
                let clampedApex = max(0, min(screenVerts.count - 1, apexIndex))
                drawCallout(
                    in: &context,
                    anchor: screenVerts[clampedApex].top,
                    text: callout.primaryLabel,
                    leaderLength: 26,
                    size: size,
                    accentColor: CorosColors.bayCyan
                )

            case let .flatTrack(repCount, apexIndex):
                let callout = PersonalResearchEngine.classifyTopoCallout(
                    subSport: "track_run",
                    waterTempC: nil,
                    minAltM: nil,
                    maxAltM: nil,
                    trackRepCount: repCount
                )
                let clampedApex = max(0, min(screenVerts.count - 1, apexIndex))
                drawCallout(
                    in: &context,
                    anchor: screenVerts[clampedApex].top,
                    text: callout.primaryLabel,
                    leaderLength: 26,
                    size: size,
                    accentColor: CorosColors.primaryText
                )

            case let .flatRoute(apexIndex):
                let clampedApex = max(0, min(screenVerts.count - 1, apexIndex))
                drawCallout(
                    in: &context,
                    anchor: screenVerts[clampedApex].top,
                    text: "FLAT ROUTE",
                    leaderLength: 26,
                    size: size,
                    accentColor: CorosColors.secondaryText
                )

            case let .indoorHrRibbon(_, maxHrBpm, maxIndex):
                let clampedPeak = max(0, min(screenVerts.count - 1, maxIndex))
                drawCallout(
                    in: &context,
                    anchor: screenVerts[clampedPeak].top,
                    text: "▲ \(Int(maxHrBpm.rounded())) BPM · INDOOR",
                    leaderLength: 26,
                    size: size,
                    accentColor: CorosColors.coral
                )

            case .empty:
                break
            }
        }
        .background(CorosColors.background)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    if !isDragging {
                        isDragging = true
                        dragStartAzimuth = azimuthRad
                        dragStartTilt = tiltRad
                    }
                    let dAz = Double(value.translation.width) * 0.0085
                    let dTilt = Double(value.translation.height) * 0.0055
                    if let nextAz = (dragStartAzimuth + dAz).finiteOrNil {
                        azimuthRad = nextAz
                    }
                    if let nextTilt = (dragStartTilt + dTilt).finiteOrNil {
                        tiltRad = max(0.24, min(1.18, nextTilt))
                    }
                }
                .onEnded { _ in
                    isDragging = false
                }
        )
        .onTapGesture(count: 2) {
            withAnimation(.easeOut(duration: 0.25)) {
                azimuthRad = Self.defaultAzimuth
                tiltRad = Self.defaultTilt
            }
        }
        .accessibilityLabel("3D floating elevation path")
        .accessibilityHint("Drag to rotate route elevation profile. Double tap to reset angle.")
    }

    private func drawDotGrid(in context: inout GraphicsContext, size: CGSize) {
        let spacing: CGFloat = 11.0
        let cx = size.width * 0.5
        let cy = size.height * 0.52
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
                let fade = max(0.0, 1.0 - pow(distNorm, 1.65))
                guard fade > 0.05 else { continue }
                let rect = CGRect(x: x - 0.75, y: y - 0.75, width: 1.5, height: 1.5)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color(hex: 0x262930).opacity(Double(fade) * 0.72))
                )
            }
        }
    }

    private func drawCallout(
        in context: inout GraphicsContext,
        anchor: CGPoint,
        text: String,
        leaderLength: CGFloat,
        size: CGSize,
        accentColor: Color
    ) {
        guard anchor.x.isFinite, anchor.y.isFinite else { return }
        let topY = max(20.0, anchor.y - leaderLength)

        var leader = Path()
        leader.move(to: anchor)
        leader.addLine(to: CGPoint(x: anchor.x, y: topY))
        context.stroke(leader, with: .color(Color.white.opacity(0.45)), lineWidth: 0.8)

        let dotRect = CGRect(x: anchor.x - 2.0, y: anchor.y - 2.0, width: 4.0, height: 4.0)
        context.fill(Path(ellipseIn: dotRect), with: .color(.white))

        let label = Text(text)
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .foregroundColor(accentColor)

        let clampedX = max(68.0, min(size.width - 68.0, anchor.x))
        let labelPoint = CGPoint(x: clampedX, y: max(12.0, topY - 10.0))

        // Subtle OLED pill backdrop ensures razor-sharp legibility even over bright elevation strokes
        let estW = max(56.0, CGFloat(text.count) * 7.2 + 12.0)
        let bgRect = CGRect(x: labelPoint.x - estW * 0.5, y: labelPoint.y - 8.5, width: estW, height: 17.0)
        context.fill(Path(roundedRect: bgRect, cornerRadius: 3.5), with: .color(Color.black.opacity(0.78)))
        context.draw(label, at: labelPoint, anchor: .center)
    }

    private func drawEmptyPlaceholder(in context: inout GraphicsContext, size: CGSize) {
        let msg = Text("NO GPS OR 1-HZ TRACE")
            .font(CorosFonts.microLabel)
            .foregroundColor(CorosColors.mutedLabel)
        context.draw(msg, at: CGPoint(x: size.width * 0.5, y: size.height * 0.5), anchor: .center)
    }
}
