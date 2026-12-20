import SwiftUI
import MapKit
#if canImport(UIKit)
import UIKit
#endif
import CorosLabCore

// MARK: - Batched Multi-Polyline Sport Layers

private enum AtlasSportLayer: Int, CaseIterable, Sendable {
    case other = 0
    case cycling = 1
    case run = 2
    case swim = 3
    case track = 4

    static func classify(subSport: String) -> AtlasSportLayer {
        switch subSport {
        case "road_cycling": return .cycling
        case "road_run", "trail_run": return .run
        case "open_water_swim": return .swim
        case "track_run": return .track
        default: return .other
        }
    }

    var lineWidth: CGFloat {
        switch self {
        case .track, .swim: return 1.9
        case .cycling, .run: return 1.6
        case .other: return 1.35
        }
    }

    #if canImport(UIKit)
    var strokeUIColor: UIColor {
        switch self {
        case .swim:
            return UIColor(red: 56.0 / 255.0, green: 217.0 / 255.0, blue: 232.0 / 255.0, alpha: 0.88)
        case .run:
            return UIColor(red: 240.0 / 255.0, green: 90.0 / 255.0, blue: 79.0 / 255.0, alpha: 0.80)
        case .cycling:
            return UIColor(red: 245.0 / 255.0, green: 166.0 / 255.0, blue: 35.0 / 255.0, alpha: 0.85)
        case .track:
            return UIColor(white: 1.0, alpha: 0.94)
        case .other:
            return UIColor(red: 180.0 / 255.0, green: 184.0 / 255.0, blue: 192.0 / 255.0, alpha: 0.55)
        }
    }
    #endif
}

private struct DecodedLayerGroup: Sendable {
    let layer: AtlasSportLayer
    let tracks: [[GPSPoint]]
}

#if canImport(UIKit)
private final class StyledMultiPolyline: MKMultiPolyline {
    var sportLayer: AtlasSportLayer = .other
}

@MainActor
private final class SFAtlasOverlayCache {
    static let shared = SFAtlasOverlayCache()
    var signature: String = ""
    var overlays: [StyledMultiPolyline] = []
}

private struct SFAtlasMKMapView: UIViewRepresentable {
    let overlays: [StyledMultiPolyline]
    let signature: String

    private static let defaultSFRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.795, longitude: -122.445),
        span: MKCoordinateSpan(latitudeDelta: 0.115, longitudeDelta: 0.115)
    )

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        mapView.delegate = context.coordinator
        mapView.overrideUserInterfaceStyle = .dark
        mapView.backgroundColor = .black

        let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        config.pointOfInterestFilter = .excludingAll
        config.showsTraffic = false
        mapView.preferredConfiguration = config

        mapView.isPitchEnabled = false
        mapView.isRotateEnabled = false
        mapView.showsCompass = false
        mapView.showsScale = false
        mapView.showsUserLocation = false
        mapView.setRegion(Self.defaultSFRegion, animated: false)

        if !overlays.isEmpty {
            mapView.addOverlays(overlays, level: .aboveRoads)
            context.coordinator.appliedSignature = signature
        }
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        guard context.coordinator.appliedSignature != signature else { return }
        if !mapView.overlays.isEmpty {
            mapView.removeOverlays(mapView.overlays)
        }
        if !overlays.isEmpty {
            mapView.addOverlays(overlays, level: .aboveRoads)
        }
        context.coordinator.appliedSignature = signature
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var appliedSignature: String = ""

        func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
            if let multi = overlay as? StyledMultiPolyline {
                let renderer = MKMultiPolylineRenderer(multiPolyline: multi)
                renderer.strokeColor = multi.sportLayer.strokeUIColor
                renderer.lineWidth = multi.sportLayer.lineWidth
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
#endif

// MARK: - TrainingAtlasView with Interactive Sport Filter Pills

public struct TrainingAtlasView: View {
    public enum AtlasSportFilter: String, CaseIterable, Sendable {
        case all = "ALL"
        case run = "RUN"
        case swim = "SWIM"
        case bike = "BIKE"
        case track = "TRACK"

        var dotColor: Color {
            switch self {
            case .all: return CorosColors.primaryText
            case .run: return CorosColors.coral
            case .swim: return CorosColors.bayCyan
            case .bike: return CorosColors.amber
            case .track: return CorosColors.primaryText
            }
        }

        func matches(subSport: String) -> Bool {
            switch self {
            case .all: return true
            case .run: return subSport == "road_run" || subSport == "trail_run"
            case .swim: return subSport == "open_water_swim"
            case .bike: return subSport == "road_cycling"
            case .track: return subSport == "track_run"
            }
        }

        fileprivate func matches(layer: AtlasSportLayer) -> Bool {
            switch self {
            case .all: return true
            case .run: return layer == .run
            case .swim: return layer == .swim
            case .bike: return layer == .cycling
            case .track: return layer == .track
            }
        }
    }

    public let store: any TrainingDataProviding

    @State private var selectedFilter: AtlasSportFilter = .all
    #if canImport(UIKit)
    @State private var allBatchedOverlays: [StyledMultiPolyline] = SFAtlasOverlayCache.shared.overlays
    @State private var loadedBaseSignature: String = SFAtlasOverlayCache.shared.signature
    #endif

    public init(store: any TrainingDataProviding) {
        self.store = store
    }

    private var workoutsSignature: String {
        "\(store.workouts.count)_\(store.workouts.first?.workoutId ?? "")"
    }

    private var filteredWorkouts: [WorkoutSummaryRow] {
        store.workouts.filter { selectedFilter.matches(subSport: $0.subSport) }
    }

    #if canImport(UIKit)
    private var visibleOverlays: [StyledMultiPolyline] {
        allBatchedOverlays.filter { selectedFilter.matches(layer: $0.sportLayer) }
    }

    private var visibleMapSignature: String {
        "\(loadedBaseSignature)_\(selectedFilter.rawValue)"
    }
    #endif

    public var body: some View {
        GeometryReader { geo in
            let mapHeight = min(max(geo.size.height * 0.46, 270), 390)

            VStack(spacing: 0) {
                // 1. Dark Monochrome SF Atlas Map + Overlaid Micro-Legend & Sport Filter Pills
                ZStack {
                    #if canImport(UIKit)
                    SFAtlasMKMapView(overlays: visibleOverlays, signature: visibleMapSignature)
                    #else
                    CorosColors.background
                    #endif

                    LinearGradient(
                        stops: [
                            .init(color: Color.black.opacity(0.84), location: 0.0),
                            .init(color: Color.black.opacity(0.22), location: 0.18),
                            .init(color: Color.black.opacity(0.20), location: 0.78),
                            .init(color: Color.black.opacity(0.95), location: 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .allowsHitTesting(false)

                    VStack(spacing: 0) {
                        atlasMicroLegendBar
                            .padding(.horizontal, 16)
                            .padding(.top, 10)
                            .allowsHitTesting(false)

                        Spacer()

                        // Interactive Sport Filter Pills directly on the Atlas!
                        sportFilterPillsBar
                            .padding(.horizontal, 16)
                            .padding(.bottom, 10)
                    }
                }
                .frame(height: mapHeight)
                .clipped()

                // 2. Conditional Thin Amber Cycling Recovery Strip (ONLY when active)
                if let recovery = store.activeCyclingRecovery, recovery.isRecoveryActive {
                    cyclingRecoveryStrip(recovery: recovery)
                }

                // 3. Boxless Hairline-Separated Filtered Workout Feed
                workoutFeedList
            }
        }
        .background(CorosColors.background)
        .task(id: workoutsSignature) {
            #if canImport(UIKit)
            let sig = workoutsSignature
            if SFAtlasOverlayCache.shared.signature == sig, !SFAtlasOverlayCache.shared.overlays.isEmpty {
                allBatchedOverlays = SFAtlasOverlayCache.shared.overlays
                loadedBaseSignature = sig
                return
            }
            guard !store.workouts.isEmpty else { return }

            let snapshot = store.workouts.compactMap { w -> (String, String, GPSBoundingBox?)? in
                guard let poly = w.polyline5, !poly.isEmpty else { return nil }
                return (w.subSport, poly, w.gpsBbox)
            }

            let grouped: [DecodedLayerGroup] = await Task.detached(priority: .userInitiated) {
                var byLayer: [AtlasSportLayer: [[GPSPoint]]] = [:]
                for (subSport, poly, bbox) in snapshot {
                    if let box = bbox {
                        let inBayArea = box.maxLat >= 37.55 && box.minLat <= 38.10
                            && box.maxLon >= -122.75 && box.minLon <= -122.15
                        if !inBayArea { continue }
                    }
                    let pts = Polyline5.decode(poly).filter {
                        $0.lat.isFinite && $0.lon.isFinite
                            && abs($0.lat) <= 90.0 && abs($0.lon) <= 180.0
                    }
                    guard pts.count >= 2 else { continue }
                    let layer = AtlasSportLayer.classify(subSport: subSport)
                    byLayer[layer, default: []].append(pts)
                }

                return AtlasSportLayer.allCases.compactMap { layer in
                    guard let tracks = byLayer[layer], !tracks.isEmpty else { return nil }
                    return DecodedLayerGroup(layer: layer, tracks: tracks)
                }
            }.value

            if !Task.isCancelled {
                let built: [StyledMultiPolyline] = grouped.map { group in
                    let polylines: [MKPolyline] = group.tracks.map { pts in
                        var coords = pts.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
                        return MKPolyline(coordinates: &coords, count: coords.count)
                    }
                    let multi = StyledMultiPolyline(polylines)
                    multi.sportLayer = group.layer
                    return multi
                }
                SFAtlasOverlayCache.shared.signature = sig
                SFAtlasOverlayCache.shared.overlays = built
                allBatchedOverlays = built
                loadedBaseSignature = sig
            }
            #endif
        }
    }

    // MARK: - Sport Filter Pills Bar (Isolates Both Map Tracks & Feed)

    private var sportFilterPillsBar: some View {
        HStack(spacing: 7) {
            ForEach(AtlasSportFilter.allCases, id: \.self) { filter in
                let active = (selectedFilter == filter)
                let count = store.workouts.filter { filter.matches(subSport: $0.subSport) }.count
                Button {
                    CorosHaptics.selection()
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedFilter = filter
                    }
                } label: {
                    HStack(spacing: 5) {
                        if filter != .all {
                            Circle()
                                .fill(filter.dotColor)
                                .frame(width: 5.5, height: 5.5)
                        }
                        Text(filter.rawValue)
                            .font(.system(size: 9.5, weight: active ? .semibold : .regular, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(active ? CorosColors.primaryText : CorosColors.secondaryText)
                        if active {
                            Text("\(count)")
                                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(filter.dotColor)
                        }
                    }
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 5.5)
                    .background(
                        Capsule()
                            .fill(active ? Color(hex: 0x151820).opacity(0.95) : Color.black.opacity(0.76))
                            .overlay(
                                Capsule().stroke(
                                    active ? filter.dotColor.opacity(0.80) : CorosColors.hairline,
                                    lineWidth: active ? 0.9 : 0.6
                                )
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("atlas_filter_\(filter.rawValue.lowercased())")
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Micro-Legend Overlay

    private var atlasMicroLegendBar: some View {
        HStack(spacing: 14) {
            legendChip(color: CorosColors.bayCyan, text: swimLegendText)
            legendChip(color: CorosColors.coral, text: runLegendText)
            legendChip(color: CorosColors.amber, text: rideLegendText)
            Spacer(minLength: 0)
        }
    }

    private func legendChip(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6.5, height: 6.5)
            Text(text)
                .font(CorosFonts.microAxis)
                .tracking(0.6)
                .monospacedDigit()
                .foregroundStyle(CorosColors.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private var swimLegendText: String {
        if let pct = monthlyPercentGain(
            metricId: "swim_eff_temp_adj",
            meanBaseline: meanFinite(store.workouts.filter { $0.subSport == "open_water_swim" }.compactMap(\.swimEffTempAdj))
        ) {
            let sign = pct > 0 ? "+" : ""
            return String(format: "SWIM %@%.1f%%/MO", sign, pct)
        }
        let n = store.workouts.filter { $0.subSport == "open_water_swim" }.count
        return "SWIM \(n)"
    }

    private var runLegendText: String {
        if let slope = trendSlope(metricId: "road_gct_adj"), slope < -0.5 {
            let totalDrop = Int(abs(slope * PersonalProfileStore.current.archiveMonths).rounded())
            return "RUN -\(totalDrop)MS STEP"
        }
        let n = store.workouts.filter { $0.subSport == "road_run" || $0.subSport == "trail_run" }.count
        return "RUN \(n)"
    }

    private var rideLegendText: String {
        if let pct = monthlyPercentGain(
            metricId: "cycle_eff_elev_adj",
            meanBaseline: meanFinite(store.workouts.filter { $0.subSport == "road_cycling" }.compactMap(\.cycleEffElevAdj))
        ) {
            let sign = pct > 0 ? "+" : ""
            return String(format: "RIDE %@%.1f%%/MO", sign, pct)
        }
        let n = store.workouts.filter { $0.subSport == "road_cycling" }.count
        return "RIDE \(n)"
    }

    // MARK: - Conditional Cycling Recovery Strip

    private func cyclingRecoveryStrip(recovery: CyclingRecoveryResult) -> some View {
        let hrsLeft = max(1, Int(recovery.remainingHr.rounded(.up)))
        return VStack(spacing: 0) {
            HairlineDivider(color: CorosColors.amber.opacity(0.45))

            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(CorosColors.amber)

                Text("BIKE RECOVERY · \(hrsLeft)H LEFT · CAP NEXT RIDE UNDER 130 LOAD")
                    .font(CorosFonts.microAxis)
                    .tracking(0.6)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.amber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(CorosColors.amber.opacity(0.10))

            HairlineDivider(color: CorosColors.amber.opacity(0.45))
        }
        .accessibilityIdentifier("cycling_recovery_banner")
    }

    // MARK: - Boxless Hairline Workout Feed

    private var workoutFeedList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            if filteredWorkouts.isEmpty {
                VStack(spacing: 8) {
                    Text(store.isLoading ? "LOADING WORKOUTS" : "NO \(selectedFilter.rawValue) SESSIONS")
                        .font(CorosFonts.microLabel)
                        .tracking(1.1)
                        .foregroundStyle(CorosColors.mutedLabel)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 48)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(filteredWorkouts) { workout in
                        workoutRow(workout)
                    }
                }
                .padding(.bottom, 20)
            }
        }
    }

    private func workoutRow(_ w: WorkoutSummaryRow) -> some View {
        Button {
            store.selectedWorkoutId = w.workoutId
        } label: {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .center, spacing: 10) {
                        Circle()
                            .fill(CorosColors.sportColor(for: w.subSport))
                            .frame(width: 7, height: 7)

                        Text(rowTitle(for: w))
                            .font(.system(size: 13.5, weight: .medium, design: .monospaced))
                            .tracking(0.7)
                            .foregroundStyle(CorosColors.primaryText)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        if store.reviewedWorkoutIds.contains(w.workoutId) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(CorosColors.mint)
                                    .frame(width: 5, height: 5)
                                Text("BODY")
                                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                    .tracking(0.7)
                                    .foregroundStyle(CorosColors.mint)
                            }
                            .accessibilityIdentifier("workout_row_reviewed_\(w.workoutId)")
                        } else if store.isWorkoutEligibleForBodyReview(w) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(CorosColors.amber)
                                    .frame(width: 5, height: 5)
                                Text("REVIEW")
                                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                    .tracking(0.7)
                                    .foregroundStyle(CorosColors.amber)
                            }
                            .accessibilityIdentifier("workout_row_review_pending_\(w.workoutId)")
                        }

                        Text(CorosFormat.shortMonthDay(w.localDate))
                            .font(CorosFonts.microLabel)
                            .tracking(0.8)
                            .monospacedDigit()
                            .foregroundStyle(CorosColors.mutedLabel)
                    }

                    Text(rowMetricsLine(for: w))
                        .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                        .tracking(0.5)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.mutedLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.leading, 17)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 13)
                .contentShape(Rectangle())

                HairlineDivider()
                    .padding(.horizontal, 20)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("workout_row_\(w.workoutId)")
    }

    // MARK: - Formatting Helpers (Strict US Imperial)

    private func rowTitle(for w: WorkoutSummaryRow) -> String {
        if let loc = w.locationName, !loc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return loc.uppercased()
        }
        return (SportSubType(rawValue: w.subSport)?.displayName ?? w.subSport).uppercased()
    }

    private func rowMetricsLine(for w: WorkoutSummaryRow) -> String {
        var parts: [String] = []

        switch w.subSport {
        case "open_water_swim":
            if let yd = CorosFormat.yards(fromMeters: w.distanceM), yd > 0 {
                parts.append("\(Int(yd.rounded())) YD")
            }
            if let tempF = CorosFormat.fahrenheit(fromCelsius: w.swimWaterTempC ?? w.avgTempC) {
                parts.append(String(format: "%.1f°F", tempF))
            }
            if let dive = w.hrDeltaFirst180sBpm.finiteOrNil, dive < 0 {
                parts.append(String(format: "%.0f BPM DIVE", dive))
            } else if let dpsYd = CorosFormat.yards(fromMeters: w.swimDpsMPerCycle) {
                parts.append(String(format: "%.2f YD/CYC", dpsYd))
            } else {
                parts.append(CorosFormat.durationHM(w.durationSec / 60.0).uppercased())
            }

        case "road_run":
            if let mi = CorosFormat.miles(fromMeters: w.distanceM), mi > 0 {
                parts.append(String(format: "%.1f MI", mi))
            }
            if let gct = (w.gctMeanMs ?? w.avgStanceTimeMs).finiteOrNil {
                parts.append("\(Int(gct.rounded()))MS STEP")
            }
            if let drift = w.aerobicDecouplingPct.finiteOrNil {
                let sign = drift > 0 ? "+" : ""
                parts.append(String(format: "%@%.1f%% Q4 DRIFT", sign, drift))
            } else if let hr = w.avgHrBpm.finiteOrNil {
                parts.append("\(Int(hr.rounded())) BPM")
            }

        case "trail_run":
            if let mi = CorosFormat.miles(fromMeters: w.distanceM), mi > 0 {
                parts.append(String(format: "%.1f MI", mi))
            }
            if let ascFt = CorosFormat.feet(fromMeters: w.totalAscentM) {
                parts.append("+\(Int(ascFt.rounded())) FT")
            }
            if let drift = w.aerobicDecouplingPct.finiteOrNil {
                let sign = drift > 0 ? "+" : ""
                parts.append(String(format: "%@%.1f%% DRIFT", sign, drift))
            } else if let hr = w.avgHrBpm.finiteOrNil {
                parts.append("\(Int(hr.rounded())) BPM")
            }

        case "road_cycling":
            if let mi = CorosFormat.miles(fromMeters: w.distanceM), mi > 0 {
                parts.append(String(format: "%.1f MI", mi))
            }
            if let trimp = w.trimpExp.finiteOrNil {
                parts.append("\(Int(trimp.rounded())) LOAD")
                let band = TrimRedlineBand.classify(trimp: trimp)
                switch band {
                case .redlineGe200: parts.append("REDLINE")
                case .caution140To199: parts.append("2-DAY DRAG")
                case .safeLt140:
                    if let ascFt = CorosFormat.feet(fromMeters: w.totalAscentM), ascFt >= 150 {
                        parts.append("+\(Int(ascFt.rounded())) FT")
                    }
                }
            } else if let ascFt = CorosFormat.feet(fromMeters: w.totalAscentM) {
                parts.append("+\(Int(ascFt.rounded())) FT")
            }

        case "track_run":
            if let mi = CorosFormat.miles(fromMeters: w.distanceM), mi > 0 {
                parts.append(String(format: "%.1f MI", mi))
            }
            if let gct = (w.gctMeanMs ?? w.avgStanceTimeMs).finiteOrNil {
                parts.append("\(Int(gct.rounded()))MS STEP")
            }
            if let gDrift = (w.gctDriftPct ?? w.stanceTimeDriftPct).finiteOrNil {
                let sign = gDrift > 0 ? "+" : ""
                parts.append(String(format: "%@%.1f%% STRIDE FADE", sign, gDrift))
            }

        default:
            parts.append(CorosFormat.durationHM(w.durationSec / 60.0).uppercased())
            if let mi = CorosFormat.miles(fromMeters: w.distanceM), mi >= 0.1 {
                parts.append(String(format: "%.1f MI", mi))
            }
            if let hr = w.avgHrBpm.finiteOrNil {
                parts.append("\(Int(hr.rounded())) BPM")
            }
            if let trimp = w.trimpExp.finiteOrNil {
                parts.append("\(Int(trimp.rounded())) LOAD")
            }
        }

        return parts.isEmpty ? CorosFormat.durationHM(w.durationSec / 60.0).uppercased() : parts.joined(separator: " · ")
    }

    private func trendSlope(metricId: String) -> Double? {
        store.portfolioSummary?.regressionTrends.first(where: { $0.metricId == metricId })?.slopePerMonth.finiteOrNil
    }

    private func monthlyPercentGain(metricId: String, meanBaseline: Double?) -> Double? {
        guard let slope = trendSlope(metricId: metricId),
              let mean = meanBaseline.finiteOrNil,
              abs(mean) > 1e-6 else {
            return nil
        }
        return ((slope / mean) * 100.0).finiteOrNil
    }

    private func meanFinite(_ values: [Double]) -> Double? {
        let valid = values.filter(\.isFinite)
        guard !valid.isEmpty else { return nil }
        return (valid.reduce(0, +) / Double(valid.count)).finiteOrNil
    }
}
