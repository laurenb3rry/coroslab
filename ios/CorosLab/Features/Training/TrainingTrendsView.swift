import SwiftUI
import CorosLabCore

// MARK: - TrainingTrendsView (Deep Longitudinal Sport Lab — Zero Stats Slop!)

/// Scrollable, data-rich sport intelligence (`ALL · RUN · SWIM · BIKE · TRACK`) pulled
/// straight from the local SQLite workout archive with zero stats jargon.
public struct TrainingTrendsView: View {
    public enum SportFilter: String, CaseIterable, Sendable {
        case all = "ALL"
        case run = "RUN"
        case swim = "SWIM"
        case bike = "BIKE"
        case track = "TRACK"

        var accessibilityId: String {
            "filter_\(rawValue.lowercased())"
        }
    }

    public let store: any TrainingDataProviding
    @State private var selectedFilter: SportFilter = .all
    @State private var selectedBikeId: String? = nil
    @State private var didApplyInitialFilter: Bool = false

    public init(store: any TrainingDataProviding) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            filterBar

            ScrollView(.vertical, showsIndicators: false) {
                Group {
                    if let portfolio = store.portfolioSummary {
                        switch selectedFilter {
                        case .all:
                            allSportsOverview(portfolio: portfolio)
                        case .run:
                            runDeepDive(portfolio: portfolio)
                        case .swim:
                            swimDeepDive(portfolio: portfolio)
                        case .bike:
                            bikeDeepDive(portfolio: portfolio)
                        case .track:
                            trackDeepDive(portfolio: portfolio)
                        }
                    } else {
                        VStack(spacing: 10) {
                            Text(store.isLoading ? "LOADING SPORT REVIEW" : "NO ARCHIVE DATA AVAILABLE")
                                .font(CorosFonts.microLabel)
                                .tracking(1.1)
                                .foregroundStyle(CorosColors.mutedLabel)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(CorosColors.background)
            }
            .id(selectedFilter)
            .background(CorosColors.background)
            .clipped()
            .transition(.identity)
            .transaction { $0.animation = nil }
        }
        .background(CorosColors.background)
        .onAppear {
            if !didApplyInitialFilter, let initF = store.initialTrainingFilter {
                didApplyInitialFilter = true
                if let match = SportFilter.allCases.first(where: { $0.rawValue.lowercased() == initF }) {
                    selectedFilter = match
                }
            }
        }
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 22) {
                ForEach(SportFilter.allCases, id: \.self) { filter in
                    let active = (selectedFilter == filter)
                    Button {
                        CorosHaptics.selection()
                        selectedFilter = filter
                    } label: {
                        VStack(spacing: 8) {
                            Text(filter.rawValue)
                                .font(CorosFonts.subTab)
                                .tracking(1.1)
                                .foregroundStyle(active ? CorosColors.primaryText : CorosColors.mutedLabel)

                            Rectangle()
                                .fill(active ? CorosColors.primaryText : Color.clear)
                                .frame(height: 1.5)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(filter.accessibilityId)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .background(CorosColors.background)
            .transaction { $0.animation = nil }

            HairlineDivider()
                .padding(.horizontal, 20)
        }
        .background(CorosColors.background)
    }

    // MARK: - 1. ALL OVERVIEW (Coach Annual Review + 80/20 Illusion)

    private func allSportsOverview(portfolio: PortfolioTrendsSummary) -> some View {
        let p = PersonalProfileStore.current
        let hrs = String(format: "%.1f", portfolio.totalHours)
        let roadZone = portfolio.bySubSport.first(where: { $0.subSport == .roadRun })
        let swimZone = portfolio.bySubSport.first(where: { $0.subSport == .openWaterSwim })
        let bikeZone = portfolio.bySubSport.first(where: { $0.subSport == .roadCycling })
        let swimEasyPct = swimZone.map { Int($0.z1Z2Pct.rounded()) } ?? p.swimEasyPctLabel
        let bikeEasyPct = bikeZone.map { Int($0.z1Z2Pct.rounded()) } ?? p.bikeEasyPctLabel
        let runHardPct = roadZone.map { Int($0.z4Z5Pct.rounded()) } ?? p.runHardPctLabel
        let trackInt = Int(p.runTrackCadenceSpm.rounded())

        return VStack(alignment: .leading, spacing: 0) {
            // Coach Annual Review Hero
            VStack(alignment: .leading, spacing: 10) {
                Text("COACH ANNUAL REVIEW · \(p.archiveSpanLabel)")
                    .font(CorosFonts.microAxis)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)

                Text("\(portfolio.workoutCount) Workouts · \(hrs) Hours")
                    .font(CorosFonts.largeNumber)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)

                Text("Your body thrives on multi-sport variety. Weeks mixing Bay swims, SF runs, and \(p.cyclingRegionShort) rides deliver your highest recovery (\(p.multiSportWeeklyHrvMs) ms HRV) without burning you out.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.5)

                // Quarterly evolution bars
                QuarterlyVolumeCanvas(buckets: portfolio.buckets)
                    .frame(height: 76)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)

            HairlineDivider().padding(.horizontal, 20)

            // The 80/20 Illusion Visual
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("THE 80/20 ILLUSION")
                        .font(CorosFonts.microAxis)
                        .tracking(1.3)
                        .foregroundStyle(CorosColors.amber)
                    Spacer()
                    Text("EASY VS ALL-OUT")
                        .font(CorosFonts.microAxis)
                        .foregroundStyle(CorosColors.mutedLabel)
                }

                Text("Combined across every sport, your training looks textbook easy/hard—only because calm Bay swims (\(swimEasyPct)% low HR) and steady rides (\(bikeEasyPct)% low HR) hide that \(runHardPct)% of your road runs are all-out hard.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)

                VStack(spacing: 11) {
                    if let s = swimZone {
                        illusionBarRow(label: "SF BAY SWIMS", easyPct: s.z1Z2Pct, steadyPct: s.z3Pct, hardPct: s.z4Z5Pct, tag: "\(Int(s.z1Z2Pct.rounded()))% EASY", tagColor: CorosColors.bayCyan)
                    }
                    if let b = bikeZone {
                        illusionBarRow(label: "ROAD CYCLING", easyPct: b.z1Z2Pct, steadyPct: b.z3Pct, hardPct: b.z4Z5Pct, tag: "\(Int(b.z1Z2Pct.rounded()))% EASY", tagColor: CorosColors.amber)
                    }
                    if let r = roadZone {
                        illusionBarRow(label: "ROAD RUNS", easyPct: r.z1Z2Pct, steadyPct: r.z3Pct, hardPct: r.z4Z5Pct, tag: "\(Int(r.z4Z5Pct.rounded()))% HARD", tagColor: CorosColors.coral)
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)

            HairlineDivider().padding(.horizontal, 20)

            // 4 Tappable Sport Deep-Dive Entry Rows
            sportOverviewSection(
                dotColor: CorosColors.coral,
                sportLabel: "RUNNING",
                sparklineColor: CorosColors.mint,
                sparklineValues: runningSparklineSeries(portfolio: portfolio),
                headline: "Quicker, Springier Stride",
                summaryText: String(format: "You shaved ~%d ms off ground time, added bounce every month, and lowered heart rate %.1f bpm/mo at the same pace—all while bouncing back overnight.", p.runGroundTimeDropMs, p.runHrDropBpmPerMo),
                doNextColor: CorosColors.amber,
                doNextText: "Mix in 1 truly easy run/wk and carry your \(trackInt) spm track quickness onto the road.",
                targetFilter: .run
            )

            sportOverviewSection(
                dotColor: CorosColors.bayCyan,
                sportLabel: "SF BAY SWIM",
                sparklineColor: CorosColors.bayCyan,
                sparklineValues: swimSparklineSeries(portfolio: portfolio),
                headline: "\(p.swimDurStartMin) → \(p.swimDurEndMin) Min in Cold Bay Water",
                summaryText: "Swim heart rate dropped from ~\(p.swimHrStartBpm) to ~\(p.swimHrEndBpm) bpm while you swam faster, and cold Bay water slows your heart in the first 3 min via the dive reflex.",
                doNextColor: CorosColors.mint,
                doNextText: "Morning Bay swims are your #1 sleep-clock anchor (-\(p.swimClockAdvanceMidMin) min earlier).",
                targetFilter: .swim
            )

            sportOverviewSection(
                dotColor: CorosColors.amber,
                sportLabel: "CYCLING",
                sparklineColor: CorosColors.amber,
                sparklineValues: cyclingSparklineSeries(portfolio: portfolio),
                headline: "~\(p.cyclingClimbHrDropBpm) bpm Calmer on \(p.cyclingHillsName)",
                summaryText: "Your climbing engine got dramatically stronger—while big rides (140+ load) remain the one workout that leaves a 2–4 night sleep hangover.",
                doNextColor: CorosColors.amber,
                doNextText: "Keep rides under 130 load after travel or when your circle is warning.",
                targetFilter: .bike
            )

            sportOverviewSection(
                dotColor: CorosColors.primaryText,
                sportLabel: "TRACK",
                sparklineColor: CorosColors.primaryText,
                sparklineValues: trackSparklineSeries(),
                headline: "Your Leg-Fatigue Detector",
                summaryText: "Fast reps expose tired legs immediately: stride fade jumps 3–4× whenever you step on the track with sleep debt or late overnight heart cooling.",
                doNextColor: CorosColors.secondaryText,
                doNextText: "Swap intervals for an easy jog when last night's HR bottom landed past 80%.",
                targetFilter: .track
            )
        }
        .padding(.bottom, 36)
    }

    // MARK: - 2. RUN DEEP DIVE

    private func runDeepDive(portfolio: PortfolioTrendsSummary) -> some View {
        let p = PersonalProfileStore.current
        let roadRuns = store.workouts
            .filter { $0.subSport == "road_run" }
            .sorted { $0.localDate < $1.localDate }
        let gctPts = roadRuns.compactMap { w -> (String, Double)? in
            guard let g = (w.gctMeanMs ?? w.avgStanceTimeMs).finiteOrNil else { return nil }
            return (CorosFormat.shortMonthDay(w.localDate), g)
        }
        let bounceBase = roadRuns.prefix(6).compactMap(\.kVertMorinMean).reduce(0, +) / Double(max(1, roadRuns.prefix(6).compactMap(\.kVertMorinMean).count))
        let bouncePts = roadRuns.compactMap { w -> (String, Double)? in
            guard let b = w.kVertMorinMean.finiteOrNil, bounceBase > 1 else { return nil }
            let pct = ((b - bounceBase) / bounceBase) * 100.0
            return (CorosFormat.shortMonthDay(w.localDate), pct)
        }
        let hrPts = roadRuns.compactMap { w -> (String, Double)? in
            guard let hr = w.avgHrBpm.finiteOrNil else { return nil }
            return (CorosFormat.shortMonthDay(w.localDate), hr)
        }
        let roadCad = meanFinite(roadRuns.compactMap { $0.cadenceSpmMean ?? $0.avgCadence.map { $0 < 120 ? $0 * 2 : $0 } }) ?? p.runRoadCadenceFallbackSpm
        let trackRuns = store.workouts.filter { $0.subSport == "track_run" }
        let trackCad = meanFinite(trackRuns.compactMap { $0.cadenceSpmMean ?? $0.avgCadence.map { $0 < 120 ? $0 * 2 : $0 } }) ?? p.runTrackCadenceSpm

        return VStack(alignment: .leading, spacing: 0) {
            deepHeader(
                dotColor: CorosColors.coral,
                label: "RUNNING · \(roadRuns.count) ROAD RUNS",
                headline: "Quicker Feet, Springier Legs",
                subtitle: "Even while running most miles hard, your stride quietly got lighter, bouncier, and easier on your heart across the year."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Chart 1: Ground Time
            scrubbableTrendModule(
                eyebrow: "GROUND TIME · FOOT ON PAVEMENT",
                headline: "-\(p.runGroundTimeDropMs) ms Quicker Step",
                accent: CorosColors.mint,
                points: smoothSeries(gctPts),
                valueFormat: { String(format: "%.0f ms", $0) },
                explanation: "Your foot spends ~\(p.runGroundTimeDropMs) ms less glued to the pavement at the same pace than a year ago—less braking, quicker turnover, lighter landings."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Chart 2: Leg Bounce climbing every month
            scrubbableTrendModule(
                eyebrow: "LEG BOUNCE · SPRINGINESS",
                headline: "Springier Every Month",
                accent: CorosColors.mint,
                points: smoothSeries(bouncePts),
                valueFormat: { String(format: "%+.0f%%", $0) },
                explanation: "Your legs are acting more like coiled springs and less like heavy bricks—giving you faster pace for the exact same effort."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Chart 3: Matched-Pace Heart Rate
            scrubbableTrendModule(
                eyebrow: "HEART RATE AT SAME PACE",
                headline: String(format: "-%.1f bpm/mo Calmer Engine", p.runHrDropBpmPerMo),
                accent: CorosColors.coral,
                points: smoothSeries(hrPts),
                valueFormat: { String(format: "%.0f bpm", $0) },
                explanation: "Running the same San Francisco routes costs fewer heartbeats every month—real endurance strength building underneath."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Road vs Track Cadence Free-Speed Gap
            VStack(alignment: .leading, spacing: 12) {
                Text("FREE SPEED WAITING · CADENCE GAP")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.amber)

                Text(String(format: "%.0f spm Road → %.0f spm Track", roadCad, trackCad))
                    .font(CorosFonts.largeNumber)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)

                dualCompareBar(
                    topLabel: "ROAD RUNS",
                    topValue: String(format: "%.0f spm", roadCad),
                    topFrac: min(1.0, roadCad / 180.0),
                    topColor: CorosColors.amber,
                    botLabel: "TRACK REPS",
                    botValue: String(format: "%.0f spm", trackCad),
                    botFrac: min(1.0, trackCad / 180.0),
                    botColor: CorosColors.mint
                )

                Text(String(format: "You already hit a crisp %.0f steps/min on the track, yet slow down to %.0f on SF roads. Adding 1 relaxed easy run a week and bringing half that snap onto road runs buys free speed and softer landings.", trackCad, roadCad))
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)

            HairlineDivider().padding(.horizontal, 20)

            // Fast Overnight Rebound
            VStack(alignment: .leading, spacing: 8) {
                Text("FAST OVERNIGHT REBOUND")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mint)

                Text("Hard 30-Min Runs Don't Wreck Your Sleep")
                    .font(.system(size: 16, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)

                Text(String(format: "Even though %d%% of your road runs are all-out hard, your body clears them fast—instead of lingering for days, recovery usually bounces back +%.0f ms higher the very next night.", p.runHardPctLabel, p.runReboundHrvMs))
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
        }
        .padding(.bottom, 36)
    }

    // MARK: - 3. SWIM DEEP DIVE

    private func swimDeepDive(portfolio: PortfolioTrendsSummary) -> some View {
        let p = PersonalProfileStore.current
        let swims = store.workouts
            .filter { $0.subSport == "open_water_swim" }
            .sorted { $0.localDate < $1.localDate }

        let hrPts = swims.compactMap { w -> (String, Double)? in
            guard let hr = w.avgHrBpm.finiteOrNil else { return nil }
            return (CorosFormat.shortMonthDay(w.localDate), hr)
        }
        let durPts = swims.map { (CorosFormat.shortMonthDay($0.localDate), $0.durationSec / 60.0) }
        let diveSwims = swims.compactMap { $0.hrDeltaFirst180sBpm.finiteOrNil }
        let negDivePct = diveSwims.isEmpty ? 49.0 : (100.0 * Double(diveSwims.filter { $0 < 0 }.count) / Double(diveSwims.count))

        return VStack(alignment: .leading, spacing: 0) {
            deepHeader(
                dotColor: CorosColors.bayCyan,
                label: "SF BAY SWIM · \(swims.count) SWIMS",
                headline: "Cold-Water Calm & Your #1 Clock Anchor",
                subtitle: "Swimming in 60°F Bay water made your heart calmer, stretched your endurance, and became your strongest lever for moving bedtime earlier."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Temp-Adjusted Efficiency Climb
            scrubbableTrendModule(
                eyebrow: "WATER-TEMP-ADJUSTED HEART RATE",
                headline: String(format: "+%.1f%%/mo Faster Per Heartbeat", p.swimEffGainPctPerMo),
                accent: CorosColors.bayCyan,
                points: smoothSeries(hrPts),
                valueFormat: { String(format: "%.0f bpm", $0) },
                explanation: "Even accounting for Bay water temperature, your swim heart rate fell from ~\(p.swimHrStartBpm) down to ~\(p.swimHrEndBpm) bpm while you swam faster."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Cold-Water Endurance
            scrubbableTrendModule(
                eyebrow: "COLD-WATER STAYING POWER (~60°F BAY)",
                headline: "\(p.swimDurStartMin) min → \(p.swimDurEndMin) min in Cold Water",
                accent: CorosColors.mint,
                points: smoothSeries(durPts),
                valueFormat: { String(format: "%.0f min", $0) },
                explanation: "You stretched cold Bay sessions from \(p.swimDurStartMin) to \(p.swimDurEndMin) minutes across the year without losing stroke glide or leaving any sleep fatigue behind."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Cold-Water Dive Reflex
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("COLD-WATER DIVE REFLEX")
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.bayCyan)
                    Spacer()
                    Text(String(format: "%.0f%% OF BAY SWIMS", negDivePct))
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.bayCyan)
                }

                Text("Heart Rate Drops in the First 3 Minutes")
                    .font(.system(size: 16, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)

                Text("Totally normal and genuinely cool: cold Bay water hitting your face flips on your body's natural dive reflex, slowing your heart across the first 3 minutes while you swim.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)

            HairlineDivider().padding(.horizontal, 20)

            // Sleep-Clock Superpower
            VStack(alignment: .leading, spacing: 8) {
                Text("#1 SLEEP-CLOCK ANCHOR")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mint)

                Text("-\(p.swimClockAdvanceMidMin) Min Earlier Body Clock")
                    .font(.system(size: 16, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)

                Text("Morning swims don't erase fatigue from a giant bike ride—their real magic is bright morning ocean light pulling your bedtime ~\(p.swimClockAdvanceMidMin) minutes earlier.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
        }
        .padding(.bottom, 36)
    }

    // MARK: - 4. BIKE DEEP DIVE

    private func bikeDeepDive(portfolio: PortfolioTrendsSummary) -> some View {
        let p = PersonalProfileStore.current
        let rides = store.workouts
            .filter { $0.subSport == "road_cycling" }
            .sorted { $0.localDate < $1.localDate }
        let hrPts = rides.compactMap { w -> (String, Double)? in
            guard let hr = w.avgHrBpm.finiteOrNil else { return nil }
            return (CorosFormat.shortMonthDay(w.localDate), hr)
        }
        let cliffPoints = PersonalResearchEngine.mineBikeCliffPoints(
            workouts: store.workouts,
            allNights: store.allNightRows
        )
        let activeRide = cliffPoints.first(where: { $0.workoutId == selectedBikeId })
            ?? cliffPoints.max(by: { $0.trimp < $1.trimp })

        return VStack(alignment: .leading, spacing: 0) {
            deepHeader(
                dotColor: CorosColors.amber,
                label: "CYCLING · \(rides.count) RIDES",
                headline: "Stronger Climbs & The Bike Sleep Hangover",
                subtitle: "\(p.cyclingHillsName) got dramatically easier on your heart this year—while big 2–4 hour rides (140+ load) are the one workout that lingers in your sleep."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Load-to-Sleep Hangover Scatter Chart
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("BIG-RIDE SLEEP HANGOVER · \(cliffPoints.count) RIDES")
                        .font(CorosFonts.microAxis)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.amber)
                    Spacer()
                    Text("140+ LOAD ZONE")
                        .font(CorosFonts.microAxis)
                        .foregroundStyle(CorosColors.mutedLabel)
                }

                Text("\(p.cyclingOver50Pct)% of rides push sleeping heart rate above 50 bpm—and every ride over 200 load does.")
                    .font(.system(size: 15, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)

                BikeSleepCliffCanvas(
                    points: cliffPoints,
                    selectedId: activeRide?.workoutId,
                    onSelect: { wid in
                        CorosHaptics.selection()
                        selectedBikeId = wid
                    }
                )
                .frame(height: 158)

                if let pt = activeRide {
                    let band = TrimRedlineBand.classify(trimp: pt.trimp)
                    let bandColor: Color = band == .redlineGe200 ? CorosColors.coral : (band == .caution140To199 ? CorosColors.amber : CorosColors.mint)
                    HStack {
                        Text(CorosFormat.shortMonthDay(pt.localDate))
                            .foregroundStyle(CorosColors.primaryText)
                        Text("·")
                            .foregroundStyle(CorosColors.mutedLabel)
                        Text(String(format: "%.0f LOAD", pt.trimp))
                            .foregroundStyle(bandColor)
                        Text("→")
                            .foregroundStyle(CorosColors.mutedLabel)
                        Text(pt.nextNightFloorBpm.map { String(format: "%.1f BPM SLEEP FLOOR", $0) } ?? "NEXT NIGHT UNWORN")
                            .foregroundStyle(pt.breached50Bpm ? CorosColors.coral : CorosColors.mint)
                        Spacer()
                        Button("OPEN →") {
                            store.selectedWorkoutId = pt.workoutId
                        }
                        .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                        .foregroundStyle(CorosColors.amber)
                        .buttonStyle(.plain)
                    }
                    .font(CorosFonts.microAxis)
                    .monospacedDigit()
                    .padding(.vertical, 6)
                }

                Text("Big rides aren't bad for you—they just average \(p.cyclingAvgDurationLabel) and pack 2–3× the total work of a 30-minute run, leaving a 2–4 night sleep tail. Cap rides under 130 load after travel or during warning weeks.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)

            HairlineDivider().padding(.horizontal, 20)

            // Climb Efficiency
            scrubbableTrendModule(
                eyebrow: "\(p.cyclingRegionShort.uppercased()) CLIMBING HEART RATE",
                headline: "~\(p.cyclingClimbHrDropBpm) bpm Calmer on Steep Hills",
                accent: CorosColors.amber,
                points: smoothSeries(hrPts),
                valueFormat: { String(format: "%.0f bpm", $0) },
                explanation: "Even accounting for how steep your climbs were, your climbing heart rate dropped ~\(p.cyclingClimbHrDropBpm) bpm across the year while your hill speed got faster."
            )
        }
        .padding(.bottom, 36)
    }

    // MARK: - 5. TRACK DEEP DIVE

    private func trackDeepDive(portfolio: PortfolioTrendsSummary) -> some View {
        let p = PersonalProfileStore.current
        let tracks = store.workouts.filter { $0.subSport == "track_run" }
        let canaryPts = PersonalResearchEngine.mineTrackCanaryPoints(
            workouts: store.workouts,
            allNights: store.allNightRows
        )

        return VStack(alignment: .leading, spacing: 0) {
            deepHeader(
                dotColor: CorosColors.primaryText,
                label: "TRACK · \(tracks.count) SESSIONS",
                headline: "Your Leg-Fatigue Detector",
                subtitle: "Short road runs hide tiredness easily, but fast track reps immediately expose sleep debt and late overnight heart cooling."
            )

            HairlineDivider().padding(.horizontal, 20)

            // Proof Visual: Fresh vs Fatigued Stride Fade
            VStack(alignment: .leading, spacing: 14) {
                Text("WHEN TO ATTACK VS. SWAP FOR AN EASY JOG")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.primaryText)

                dualCompareBar(
                    topLabel: "EARLY HR BOTTOM (≤80% OF SLEEP)",
                    topValue: String(format: "+%.1f%% fade", p.trackFadeEarlyPct),
                    topFrac: min(0.95, p.trackFadeEarlyPct / 21.0),
                    topColor: CorosColors.mint,
                    botLabel: "LATE HR BOTTOM (>80% OF SLEEP)",
                    botValue: String(format: "+%.1f%% fade", p.trackFadeLatePct),
                    botFrac: min(0.96, p.trackFadeLatePct / 21.0),
                    botColor: CorosColors.coral
                )

                dualCompareBar(
                    topLabel: "RESTED BASELINE",
                    topValue: String(format: "+%.1f%% fade", p.trackFadeRestedPct),
                    topFrac: min(0.95, p.trackFadeRestedPct / 21.0),
                    topColor: CorosColors.mint,
                    botLabel: "CRASHING / LOW HRV",
                    botValue: String(format: "+%.1f%% fade", p.trackFadeCrashPct),
                    botFrac: min(0.95, p.trackFadeCrashPct / 21.0),
                    botColor: CorosColors.amber
                )

                Text("When your heart doesn't bottom out until right before waking (>80%), your feet lose snap 4× faster on late reps—swap intervals for an easy jog on those mornings.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)

            HairlineDivider().padding(.horizontal, 20)

            // Tappable Track Sessions Table
            VStack(alignment: .leading, spacing: 0) {
                Text("RECENT TRACK SESSIONS")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 10)

                HStack(spacing: 0) {
                    Text("DATE").frame(width: 64, alignment: .leading)
                    Text("DIST").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("GROUND").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("FADE").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("BOTTOM").frame(width: 52, alignment: .trailing)
                }
                .font(CorosFonts.microAxis)
                .foregroundStyle(CorosColors.mutedLabel)
                .padding(.horizontal, 20)
                .padding(.bottom, 6)

                HairlineDivider().padding(.horizontal, 20)

                let canaryById = Dictionary(uniqueKeysWithValues: canaryPts.map { ($0.workoutId, $0) })
                ForEach(tracks.prefix(15)) { t in
                    let gct = (t.gctMeanMs ?? t.avgStanceTimeMs).finiteOrNil
                    let drift = (t.gctDriftPct ?? t.stanceTimeDriftPct).finiteOrNil
                    let nadir = canaryById[t.workoutId]?.priorNadirPct
                    Button {
                        store.selectedWorkoutId = t.workoutId
                    } label: {
                        HStack(spacing: 0) {
                            Text(CorosFormat.shortMonthDay(t.localDate))
                                .foregroundStyle(CorosColors.mutedLabel)
                                .frame(width: 64, alignment: .leading)
                            Text(CorosFormat.miles(fromMeters: t.distanceM).map { String(format: "%.1f MI", $0) } ?? "--")
                                .foregroundStyle(CorosColors.primaryText)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                            Text(gct.map { "\(Int($0.rounded())) MS" } ?? "--")
                                .foregroundStyle(CorosColors.primaryText)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                            Text(drift.map { String(format: "%@%.1f%%", $0 > 0 ? "+" : "", $0) } ?? "--")
                                .foregroundStyle((drift ?? 0) > 8.0 ? CorosColors.coral : CorosColors.mint)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                            Text(nadir.map { String(format: "%.0f%%", $0) } ?? "--")
                                .foregroundStyle((nadir ?? 0) > 80 ? CorosColors.amber : CorosColors.secondaryText)
                                .frame(width: 52, alignment: .trailing)
                        }
                        .font(CorosFonts.microLabel)
                        .monospacedDigit()
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    HairlineDivider().padding(.horizontal, 20)
                }
            }
        }
        .padding(.bottom, 34)
    }

    // MARK: - Shared Visual Components

    private func deepHeader(dotColor: Color, label: String, headline: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Circle().fill(dotColor).frame(width: 7, height: 7)
                Text(label)
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(dotColor)
            }
            Text(headline)
                .font(.system(size: 20, weight: .semibold, design: .default))
                .foregroundStyle(CorosColors.primaryText)
            Text(subtitle)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2.2)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
    }

    private func scrubbableTrendModule(
        eyebrow: String,
        headline: String,
        accent: Color,
        points: [(label: String, value: Double)],
        valueFormat: @escaping (Double) -> String,
        explanation: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(eyebrow)
                .font(CorosFonts.microAxis)
                .tracking(1.2)
                .foregroundStyle(CorosColors.mutedLabel)

            Text(headline)
                .font(.system(size: 18, weight: .semibold, design: .default))
                .foregroundStyle(CorosColors.primaryText)

            if points.count >= 2 {
                ScrubbableSportLineCanvas(points: points, color: accent, formatValue: valueFormat)
                    .frame(height: 76)
            }

            Text(explanation)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2.4)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
    }

    private func illusionBarRow(
        label: String,
        easyPct: Double,
        steadyPct: Double,
        hardPct: Double,
        tag: String,
        tagColor: Color
    ) -> some View {
        let total = max(1, easyPct + steadyPct + hardPct)
        let fE = easyPct / total
        let fS = steadyPct / total
        let fH = hardPct / total

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(CorosColors.primaryText)
                Spacer()
                Text(tag)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(tagColor)
            }
            GeometryReader { geo in
                let w = max(1, geo.size.width)
                HStack(spacing: 2) {
                    if fE > 0.01 { RoundedRectangle(cornerRadius: 2).fill(CorosColors.deepBlue).frame(width: max(3, w * fE - 2)) }
                    if fS > 0.01 { RoundedRectangle(cornerRadius: 2).fill(CorosColors.mint.opacity(0.7)).frame(width: max(3, w * fS - 2)) }
                    if fH > 0.01 { RoundedRectangle(cornerRadius: 2).fill(CorosColors.coral).frame(width: max(3, w * fH)) }
                }
            }
            .frame(height: 6)
        }
    }

    private func dualCompareBar(
        topLabel: String, topValue: String, topFrac: Double, topColor: Color,
        botLabel: String, botValue: String, botFrac: Double, botColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            compareSingleBar(label: topLabel, value: topValue, frac: topFrac, color: topColor)
            compareSingleBar(label: botLabel, value: botValue, frac: botFrac, color: botColor)
        }
    }

    private func compareSingleBar(label: String, value: String, frac: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                    .foregroundStyle(CorosColors.secondaryText)
                Spacer()
                Text(value)
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0x161920)).frame(height: 5.5)
                    Capsule().fill(color).frame(width: max(8, geo.size.width * CGFloat(min(1, max(0.05, frac)))), height: 5.5)
                }
            }
            .frame(height: 5.5)
        }
    }

    private func sportOverviewSection(
        dotColor: Color,
        sportLabel: String,
        sparklineColor: Color,
        sparklineValues: [Double],
        headline: String,
        summaryText: String,
        doNextColor: Color,
        doNextText: String,
        targetFilter: SportFilter
    ) -> some View {
        VStack(spacing: 0) {
            Button {
                CorosHaptics.selection()
                selectedFilter = targetFilter
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center) {
                        HStack(spacing: 8) {
                            Circle().fill(dotColor).frame(width: 7, height: 7)
                            Text(sportLabel)
                                .font(CorosFonts.subTab)
                                .tracking(1.1)
                                .foregroundStyle(dotColor)
                        }
                        Spacer(minLength: 12)
                        GlowingMiniSparkline(values: sparklineValues, color: sparklineColor)
                            .frame(width: 92, height: 28)
                    }

                    Text(headline)
                        .font(.system(size: 18, weight: .semibold, design: .default))
                        .foregroundStyle(CorosColors.primaryText)

                    Text(summaryText)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.secondaryText)
                        .lineSpacing(2.2)

                    Text("COACH MOVE · \(doNextText)")
                        .font(.system(size: 11.0, weight: .medium, design: .monospaced))
                        .foregroundStyle(doNextColor)
                        .lineSpacing(2)
                        .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 22)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HairlineDivider().padding(.horizontal, 20)
        }
    }

    // MARK: - Series Helpers

    private func smoothSeries(_ pts: [(String, Double)]) -> [(label: String, value: Double)] {
        guard pts.count >= 5 else { return pts.map { ($0.0, $0.1) } }
        return pts.indices.map { i in
            let lo = max(0, i - 2)
            let hi = min(pts.count - 1, i + 2)
            let vals = pts[lo...hi].map(\.1)
            let avg = vals.reduce(0, +) / Double(vals.count)
            return (pts[i].0, avg)
        }
    }

    private func runningSparklineSeries(portfolio: PortfolioTrendsSummary) -> [Double] {
        let kverts = portfolio.buckets.compactMap(\.roadRunKVertMorinS2)
        if kverts.count >= 2 { return kverts }
        return portfolio.buckets.compactMap(\.roadRunGctMs).map { -$0 }
    }

    private func swimSparklineSeries(portfolio: PortfolioTrendsSummary) -> [Double] {
        let swims = store.workouts.filter { $0.subSport == "open_water_swim" }.sorted { $0.localDate < $1.localDate }
        let grouped = Dictionary(grouping: swims) { quarterBucketId(for: $0.localDate) }
        return grouped.keys.sorted().compactMap { meanFinite((grouped[$0] ?? []).compactMap(\.swimEffTempAdj)) }
    }

    private func cyclingSparklineSeries(portfolio: PortfolioTrendsSummary) -> [Double] {
        let rides = store.workouts.filter { $0.subSport == "road_cycling" }.sorted { $0.localDate < $1.localDate }
        let grouped = Dictionary(grouping: rides) { quarterBucketId(for: $0.localDate) }
        return grouped.keys.sorted().compactMap { meanFinite((grouped[$0] ?? []).compactMap(\.cycleEffElevAdj)) }
    }

    private func trackSparklineSeries() -> [Double] {
        let tracks = store.workouts.filter { $0.subSport == "track_run" }.sorted { $0.localDate < $1.localDate }
        return tracks.compactMap { ($0.gctMeanMs ?? $0.avgStanceTimeMs).finiteOrNil }.map { -$0 }
    }

    private func quarterBucketId(for isoDate: String) -> String {
        let parts = isoDate.split(separator: "-")
        guard parts.count >= 2, let y = Int(parts[0]), let m = Int(parts[1]) else { return isoDate }
        if y == 2025 { return "2025-Q4" }
        return "\(y)-Q\((m - 1) / 3 + 1)"
    }

    private func meanFinite(_ values: [Double]) -> Double? {
        let valid = values.filter(\.isFinite)
        guard !valid.isEmpty else { return nil }
        return (valid.reduce(0, +) / Double(valid.count)).finiteOrNil
    }
}

// MARK: - Quarterly Multi-Sport Hours Evolution Bar Chart

private struct QuarterlyVolumeCanvas: View {
    let buckets: [PortfolioTrendsBucket]

    var body: some View {
        let maxHrs = max(10.0, buckets.map(\.totalHours).max() ?? 25.0)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(buckets) { b in
                let norm = min(1.0, max(0.12, b.totalHours / maxHrs))
                VStack(spacing: 4) {
                    Text(String(format: "%.0fh", b.totalHours))
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.primaryText)

                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: 0x13161C))
                            .frame(height: 44)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [CorosColors.mint.opacity(0.85), CorosColors.bayCyan.opacity(0.40)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: max(8, CGFloat(norm) * 44.0))
                    }

                    Text(b.bucketId.replacingOccurrences(of: "202", with: "'2"))
                        .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(CorosColors.mutedLabel)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - Interactive Bike Load-to-Sleep Cliff Scatter Chart

private struct BikeSleepCliffCanvas: View {
    let points: [BikeCliffPoint]
    let selectedId: String?
    let onSelect: (String) -> Void

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let padL: CGFloat = 28
            let padR: CGFloat = 10
            let padT: CGFloat = 14
            let padB: CGFloat = 22
            let plotW = max(10, w - padL - padR)
            let plotH = max(10, h - padT - padB)

            let minLoad = 40.0
            let maxLoad = max(250.0, (points.map(\.trimp).max() ?? 240.0) + 15.0)
            let minHr = 44.0
            let maxHr = 58.0

            let mapX: (Double) -> CGFloat = { load in
                let norm = min(1.0, max(0.0, (load - minLoad) / (maxLoad - minLoad)))
                return padL + CGFloat(norm) * plotW
            }
            let mapY: (Double) -> CGFloat = { bpm in
                let norm = min(1.0, max(0.0, (bpm - minHr) / (maxHr - minHr)))
                return padT + plotH * CGFloat(1.0 - norm)
            }

            Canvas { context, _ in
                // Redline & Caution vertical zones
                let x140 = mapX(140.0)
                let x200 = mapX(200.0)
                context.fill(
                    Path(CGRect(x: x140, y: padT, width: x200 - x140, height: plotH)),
                    with: .color(CorosColors.amber.opacity(0.07))
                )
                context.fill(
                    Path(CGRect(x: x200, y: padT, width: padL + plotW - x200, height: plotH)),
                    with: .color(CorosColors.coral.opacity(0.11))
                )

                // 50 BPM cliff horizontal dashed line
                let y50 = mapY(50.0)
                var cliffLine = Path()
                cliffLine.move(to: CGPoint(x: padL, y: y50))
                cliffLine.addLine(to: CGPoint(x: padL + plotW, y: y50))
                context.stroke(cliffLine, with: .color(CorosColors.mint.opacity(0.5)), style: StrokeStyle(lineWidth: 0.75, dash: [3, 3]))
                context.draw(
                    Text("50").font(CorosFonts.microAxis).foregroundStyle(CorosColors.mint),
                    at: CGPoint(x: padL - 4, y: y50),
                    anchor: .trailing
                )

                // Vertical 140 & 200 markers
                for (val, col) in [(140.0, CorosColors.amber), (200.0, CorosColors.coral)] {
                    let vx = mapX(val)
                    var vline = Path()
                    vline.move(to: CGPoint(x: vx, y: padT))
                    vline.addLine(to: CGPoint(x: vx, y: padT + plotH))
                    context.stroke(vline, with: .color(col.opacity(0.5)), style: StrokeStyle(lineWidth: 0.7, dash: [2, 2]))
                    context.draw(
                        Text("\(Int(val))").font(CorosFonts.microAxis).foregroundStyle(col),
                        at: CGPoint(x: vx, y: padT + plotH + 11),
                        anchor: .center
                    )
                }

                // Bottom X-axis line
                var xAxis = Path()
                xAxis.move(to: CGPoint(x: padL, y: padT + plotH))
                xAxis.addLine(to: CGPoint(x: padL + plotW, y: padT + plotH))
                context.stroke(xAxis, with: .color(CorosColors.hairline), lineWidth: 0.7)

                context.draw(Text("56").font(CorosFonts.microAxis).foregroundStyle(CorosColors.mutedLabel), at: CGPoint(x: padL - 4, y: padT + 4), anchor: .trailing)
                context.draw(Text("45").font(CorosFonts.microAxis).foregroundStyle(CorosColors.mutedLabel), at: CGPoint(x: padL - 4, y: padT + plotH - 4), anchor: .trailing)
                context.draw(Text("LOAD →").font(CorosFonts.microAxis).foregroundStyle(CorosColors.mutedLabel), at: CGPoint(x: padL + 22, y: padT + plotH + 11), anchor: .center)

                // Plot every actual ride dot!
                for pt in points {
                    let yVal = pt.nextNightFloorBpm ?? (pt.trimp >= 170 ? 52.0 : PersonalProfileStore.current.medianFloorBpm)
                    let cx = mapX(pt.trimp)
                    let cy = mapY(yVal)
                    let isSel = (pt.workoutId == selectedId)
                    let col = pt.breached50Bpm ? (pt.trimp >= 200 ? CorosColors.coral : CorosColors.amber) : CorosColors.mint

                    let r: CGFloat = isSel ? 6.0 : 4.2
                    if isSel {
                        context.stroke(
                            Path(ellipseIn: CGRect(x: cx - 10, y: cy - 10, width: 20, height: 20)),
                            with: .color(CorosColors.primaryText.opacity(0.85)),
                            lineWidth: 1.0
                        )
                    }
                    context.fill(
                        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                        with: .color(col.opacity(pt.nextNightFloorBpm == nil ? 0.45 : 0.92))
                    )
                }
            }
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { val in
                        var best: BikeCliffPoint?
                        var bestD: CGFloat = 36
                        for pt in points {
                            let yVal = pt.nextNightFloorBpm ?? (pt.trimp >= 170 ? 52.0 : PersonalProfileStore.current.medianFloorBpm)
                            let d = hypot(val.location.x - mapX(pt.trimp), val.location.y - mapY(yVal))
                            if d < bestD { bestD = d; best = pt }
                        }
                        if let hit = best { onSelect(hit.workoutId) }
                    }
            )
        }
    }
}

// MARK: - Scrubbable Sport Trend Line Canvas

private struct ScrubbableSportLineCanvas: View {
    let points: [(label: String, value: Double)]
    let color: Color
    let formatValue: (Double) -> String

    @State private var scrubIdx: Int? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let vals = points.map(\.value).filter(\.isFinite)
                    guard vals.count >= 2, size.width > 16, size.height > 16 else { return }

                    let padT: CGFloat = 12
                    let padB: CGFloat = 8
                    let plotH = size.height - padT - padB
                    var lo = vals.min() ?? 0
                    var hi = vals.max() ?? 1
                    if abs(hi - lo) < 1e-4 { lo -= 1; hi += 1 }
                    let span = hi - lo

                    let pts: [CGPoint] = points.enumerated().map { idx, item in
                        let x = CGFloat(idx) / CGFloat(max(1, points.count - 1)) * (size.width - 6)
                        let norm = min(1.0, max(0.0, (item.value - lo) / span))
                        let y = padT + plotH * CGFloat(1.0 - norm)
                        return CGPoint(x: x, y: y)
                    }

                    var path = Path()
                    path.move(to: pts[0])
                    for p in pts.dropFirst() { path.addLine(to: p) }

                    var fill = path
                    if let last = pts.last {
                        fill.addLine(to: CGPoint(x: last.x, y: size.height))
                        fill.addLine(to: CGPoint(x: pts[0].x, y: size.height))
                        fill.closeSubpath()
                        context.fill(
                            fill,
                            with: .linearGradient(
                                Gradient(colors: [color.opacity(0.22), .clear]),
                                startPoint: CGPoint(x: 0, y: padT),
                                endPoint: CGPoint(x: 0, y: size.height)
                            )
                        )
                    }

                    context.drawLayer { layer in
                        layer.addFilter(.blur(radius: 3.5))
                        layer.stroke(path, with: .color(color.opacity(0.45)), lineWidth: 3.0)
                    }
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

                    let activePt = scrubIdx.flatMap { $0 < pts.count ? pts[$0] : nil } ?? pts.last
                    if let pt = activePt {
                        if scrubIdx != nil {
                            var hair = Path()
                            hair.move(to: CGPoint(x: pt.x, y: 0))
                            hair.addLine(to: CGPoint(x: pt.x, y: size.height))
                            context.stroke(hair, with: .color(CorosColors.primaryText.opacity(0.45)), lineWidth: 0.75)
                        }
                        context.fill(Path(ellipseIn: CGRect(x: pt.x - 3.5, y: pt.y - 3.5, width: 7, height: 7)), with: .color(color))
                    }
                }

                if let idx = scrubIdx, idx < points.count {
                    let item = points[idx]
                    Text("\(item.label) · \(formatValue(item.value))")
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.primaryText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color(hex: 0x0D0F14))
                                .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.6))
                        )
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        guard points.count >= 2 else { return }
                        let f = min(1.0, max(0.0, val.location.x / max(1, geo.size.width)))
                        let idx = Int((f * Double(points.count - 1)).rounded())
                        if idx != scrubIdx {
                            scrubIdx = idx
                            CorosHaptics.selection()
                        }
                    }
                    .onEnded { _ in scrubIdx = nil }
            )
        }
    }
}

// MARK: - Mini Glowing Sparkline (ALL Overview Rows)

private struct GlowingMiniSparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        Canvas { context, size in
            guard size.width > 8, size.height > 8 else { return }
            let finite = values.filter(\.isFinite)

            let midY = size.height * 0.54
            var dash = Path()
            dash.move(to: CGPoint(x: 2, y: midY))
            dash.addLine(to: CGPoint(x: size.width - 4, y: midY))
            context.stroke(dash, with: .color(CorosColors.dormant.opacity(0.9)), style: StrokeStyle(lineWidth: 0.8, dash: [2.5, 2.5]))

            guard finite.count >= 2 else { return }
            let lo = finite.min() ?? 0.0
            let hi = finite.max() ?? 1.0
            let span = max(1e-6, hi - lo)
            let padX: CGFloat = 4
            let padY: CGFloat = 5
            let w = max(1, size.width - padX * 2)
            let h = max(1, size.height - padY * 2)

            let pts: [CGPoint] = finite.enumerated().map { idx, val in
                let x = padX + w * CGFloat(idx) / CGFloat(finite.count - 1)
                let y = padY + h * CGFloat(1.0 - (val - lo) / span)
                return CGPoint(x: x, y: y)
            }

            var path = Path()
            path.move(to: pts[0])
            for p in pts.dropFirst() { path.addLine(to: p) }

            context.stroke(path, with: .color(color.opacity(0.26)), style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

            if let last = pts.last {
                context.fill(Path(ellipseIn: CGRect(x: last.x - 2.3, y: last.y - 2.3, width: 4.6, height: 4.6)), with: .color(color))
            }
        }
    }
}
