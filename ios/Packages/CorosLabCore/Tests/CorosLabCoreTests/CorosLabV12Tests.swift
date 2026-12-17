import Foundation
import XCTest
@testable import CorosLabCore

final class CorosLabV12Tests: XCTestCase {

    // MARK: - 1. Zero Leaked Stats/Engineering Slop Across All Generated Copy & Real Archive

    func testZeroBannedSlopTokensAcrossAllGeneratedCopyAndRealArchive() async throws {
        let reg = LockedModelRegistry.defaultLocked

        let scenarios: [DailyStateSnapshot] = [
            makeTestSnapshot(nnHr: 47.6, hrv: 98.0, stress: 22.0, diff7d: 12.1, slope3h: -1.4, antiphaseR: -0.10, nadirPct: 58.0, cycleTrimp: 0.0, postReturn: false, isTrough: false),
            makeTestSnapshot(nnHr: 50.4, hrv: 85.0, stress: 34.0, diff7d: 9.2, slope3h: -0.60, antiphaseR: -0.45, nadirPct: 76.0, cycleTrimp: 155.0, postReturn: false, isTrough: false),
            makeTestSnapshot(nnHr: 49.8, hrv: 82.0, stress: 41.0, diff7d: 5.1, slope3h: -0.20, antiphaseR: -0.58, nadirPct: 84.0, cycleTrimp: 180.0, postReturn: true, isTrough: false),
            makeTestSnapshot(nnHr: 54.2, hrv: 64.0, stress: 50.0, diff7d: 4.5, slope3h: 0.40, antiphaseR: -0.68, nadirPct: 88.0, cycleTrimp: 215.0, postReturn: true, isTrough: true),
        ]

        var allStrings: [(origin: String, text: String)] = []

        for (idx, snap) in scenarios.enumerated() {
            allStrings.append(("verdict[\(idx)]", snap.verdictLine))
            allStrings.append(("seesaw[\(idx)]", snap.seesawVerdictLine))

            allStrings.append(contentsOf: flattenLens("orb[\(idx)]", PersonalResearchEngine.orbLens(snapshot: snap)))
            for drv in ["BED STRESS", "HRV LOCK", "3H COOLING", "TRAVEL / LOAD"] {
                allStrings.append(contentsOf: flattenLens("driver_\(drv)[\(idx)]", PersonalResearchEngine.driverLens(driverId: drv, snapshot: snap)))
            }
            for met in ["asleep", "late_rem", "floor_bpm", "overnight_hrv"] {
                allStrings.append(contentsOf: flattenLens("metric_\(met)[\(idx)]", PersonalResearchEngine.metricLens(metricId: met, snapshot: snap)))
            }
            allStrings.append(contentsOf: flattenLens("seesawLens[\(idx)]", PersonalResearchEngine.seesawDiscoveryLens(snapshot: snap)))
            allStrings.append(("stagesTakeaway[\(idx)]", PersonalResearchEngine.sleepStagesTakeaway(snapshot: snap)))
            allStrings.append(("bedStressCap[\(idx)]", PersonalResearchEngine.bedtimeStressCaption(onsetStress: snap.onsetStress60mMean)))
            allStrings.append(("tonightCap[\(idx)]", PersonalResearchEngine.tonightForecastCaption(predictedBpm: snap.tonightFloorForecastBpm, bandBpm: 2.3)))

            let liveGraph = CausalGraphEngine.evaluate(snapshot: snap, hasMorningBaySwim: idx == 0, counterfactual: nil, registry: reg)
            let simReq = CounterfactualRequest(onsetStress: 25.0, cyclingTrimp: 100.0, sleepDurationHr: 7.8, morningBaySwim: true, dimLights10PM: true)
            let simGraph = CausalGraphEngine.evaluate(snapshot: snap, hasMorningBaySwim: true, counterfactual: simReq, registry: reg)

            for (modeLabel, g) in [("live", liveGraph), ("sim", simGraph)] {
                allStrings.append(("graph_\(modeLabel)_summary[\(idx)]", g.activeChainSummary))
                for edge in g.edges {
                    allStrings.append(("edge_\(edge.id)_evidence", edge.evidence))
                    allStrings.append(("edge_\(edge.id)_caveat", edge.caveat))
                }
                for node in g.nodes {
                    allStrings.append(("node_\(node.id)_label", node.displayLabel))
                    allStrings.append(("node_\(node.id)_sub", node.valueSubtitle))
                    allStrings.append(("node_\(node.id)_rule", node.activationRule))
                    let d = PersonalResearchEngine.causalNodeDossier(node: node, evaluation: g, snapshot: snap)
                    allStrings.append(("dossier_\(node.id)_title", d.title))
                    allStrings.append(("dossier_\(node.id)_tracks", d.whatItTracks))
                    allStrings.append(("dossier_\(node.id)_proof", d.personalResearchProof))
                    allStrings.append(("dossier_\(node.id)_why", d.whyYouCare))
                }
            }
        }

        // Also test against REAL seeded SQLite archive (all 8 crashes, weekly signature, fingerprint, workout briefs)
        if let repo = try openTempSeedRepo() {
            let nights = try await repo.fetchAllDailyNights()
            let workouts = try await repo.fetchWorkouts()

            let crashes = PersonalResearchEngine.mineCrashEpisodes(from: nights)
            XCTAssertEqual(crashes.count, 8, "Should mine exact 8 real crash episodes from archive")
            for c in crashes {
                allStrings.append(("crash_\(c.id)", "\(c.title) \(c.leadSummary) \(c.storyLine)"))
            }

            let weekly = PersonalResearchEngine.mineWeeklySignature(from: nights)
            XCTAssertEqual(weekly.count, 7)
            XCTAssertEqual(weekly[0].shortLabel, "MON")
            XCTAssertEqual(weekly[0].badge, "WEEKLY PEAK")
            for d in weekly {
                allStrings.append(("weekly_\(d.shortLabel)", d.insight))
            }

            let fp = PersonalResearchEngine.mineEnduranceFingerprint(from: nights, workouts: workouts)
            for item in fp {
                allStrings.append(("fp_\(item.id)", "\(item.title) \(item.yourValue) \(item.explanation)"))
            }

            let prior = PriorNightSleepJoin(
                bioDate: "2025-03-16",
                hoursSinceWake: 2.0,
                nnHrBpm: 52.8,
                isBelow50bpmSaturation: false,
                hrHrvAntiphaseR: -0.62,
                seesawState: .reactive,
                lemursNadirBinPct: 85.4,
                hrvZscore28d: -1.6,
                sleepDebt3dMin: 270.0,
                isPostReturnWindow: false
            )
            for sport in ["road_run", "trail_run", "open_water_swim", "road_cycling", "track_run"] {
                if let w = workouts.first(where: { $0.subSport == sport }) {
                    let brief = PersonalResearchEngine.buildWorkoutBrief(
                        summary: w, priorNight: prior, drift: nil, biomech: nil, baySwim: nil, cyclingRecovery: nil
                    )
                    allStrings.append(("brief_\(sport)_in", brief.sleepInSessionSentence))
                    allStrings.append(("brief_\(sport)_out", brief.tonightSleepSentence))
                    allStrings.append(("brief_\(sport)_head", brief.sportHeadline))
                    for item in brief.items {
                        allStrings.append(("brief_\(sport)_\(item.label)", "\(item.label) \(item.value) \(item.detail)"))
                    }
                }
            }
        }

        let coaching = PersonalResearchEngine.buildRhythmCoaching(rows: [], snapshot: scenarios[3])
        allStrings.append(("rhythm_head", coaching.headline))
        allStrings.append(("rhythm_sub", coaching.subheadline))
        for law in coaching.clockLaws {
            allStrings.append(("rhythm_law_\(law.id)", "\(law.headline) \(law.statPill) \(law.body)"))
        }

        // Also scan all SwiftUI view files in ios/CorosLab for leaked banned tokens / instructional clutter
        let thisFile = URL(fileURLWithPath: #filePath)
        let iosRoot = thisFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let appViewsDir = iosRoot.appendingPathComponent("CorosLab")
        let uiBannedTokens = [
            "vagal saturation",
            "generic wearables",
            "autonomic floor",
            "headroom",
            "lr2_",
            "p=",
            "s^-2",
            "HOLD ORB",
            "TAP ANY NIGHT ROW",
            "HOLD HEADER",
            "HOLD ANY NODE",
            "50 BPM CLIFF",
            "TAP ANY DAY",
            "TAP ANY RIDE DOT",
            "TAP TO INSPECT REPS",
        ]
        for fileURL in listSwiftFiles(under: appViewsDir) {
            let raw = try String(contentsOf: fileURL, encoding: .utf8)
            // Strip single-line comments so docstrings explaining what is banned don't false-positive
            let codeOnly = raw
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { line -> String in
                    let s = String(line)
                    if let range = s.range(of: "//") {
                        return String(s[..<range.lowerBound])
                    }
                    return s
                }
                .joined(separator: "\n")
            for token in uiBannedTokens {
                XCTAssertFalse(
                    codeOnly.localizedCaseInsensitiveContains(token),
                    "Banned UI token '\(token)' found in \(fileURL.lastPathComponent)"
                )
            }
        }

        // Verify ZERO banned tokens anywhere in engine-generated strings
        for (origin, text) in allStrings {
            for banned in PersonalResearchEngine.bannedSlopTokens {
                XCTAssertFalse(
                    text.localizedCaseInsensitiveContains(banned),
                    "Banned slop token '\(banned)' leaked in \(origin): \(text)"
                )
            }
        }
    }

    // MARK: - 2. Priority 0 Bug #1: Track Run Never Renders Bay Water Temp & Zero Negative Elevation

    func testTopoCalloutBlocksBayWaterTempOnTrackAndNormalizesNegativeElevation() {
        let trackCallout = PersonalResearchEngine.classifyTopoCallout(
            subSport: "track_run",
            waterTempC: 21.0,
            minAltM: -10.0,
            maxAltM: -9.5,
            trackRepCount: 8
        )
        XCTAssertFalse(trackCallout.isBayWater)
        XCTAssertEqual(trackCallout.primaryLabel, "400M TRACK · 8 REPS")
        XCTAssertFalse(trackCallout.primaryLabel.contains("BAY"))
        XCTAssertFalse(trackCallout.primaryLabel.contains("°F"))

        let swimCallout = PersonalResearchEngine.classifyTopoCallout(
            subSport: "open_water_swim",
            waterTempC: 15.8,
            minAltM: 0.0,
            maxAltM: 0.0,
            trackRepCount: 0
        )
        XCTAssertTrue(swimCallout.isBayWater)
        XCTAssertEqual(swimCallout.primaryLabel, "60.4°F BAY WATER")

        let bikeCallout = PersonalResearchEngine.classifyTopoCallout(
            subSport: "road_cycling",
            waterTempC: 18.0,
            minAltM: -14.63,
            maxAltM: 285.37,
            trackRepCount: 0
        )
        XCTAssertFalse(bikeCallout.isBayWater)
        XCTAssertEqual(bikeCallout.primaryLabel, "▲ +984 FT")
        XCTAssertEqual(bikeCallout.secondaryLabel, "▼ BASE 0 FT")
        XCTAssertFalse(bikeCallout.primaryLabel.contains("-"))
        XCTAssertFalse((bikeCallout.secondaryLabel ?? "").contains("-"))
    }

    // MARK: - 3. 02 Web LIVE: 4-Layer Left-to-Right Causality for BOTH Crashing & Peak Rested Nights

    func testWebLiveFourLayerCausalityForBothCrashingAndPeakRestedNights() {
        let reg = LockedModelRegistry.defaultLocked

        // A. Crashing night with travel + cooling stall + HRV lock + wired bed + low late REM
        let crashSnap = makeTestSnapshot(
            nnHr: 54.2,
            hrv: 64.0,
            stress: 50.0,
            diff7d: 4.5,
            slope3h: 0.4,
            antiphaseR: -0.68,
            nadirPct: 88.0,
            cycleTrimp: 195.0,
            postReturn: true,
            isTrough: true
        )
        let liveCrash = CausalGraphEngine.evaluate(
            snapshot: crashSnap,
            hasMorningBaySwim: false,
            counterfactual: nil,
            registry: reg
        )
        XCTAssertEqual(liveCrash.layerHeaders.count, 4)
        XCTAssertEqual(Set(liveCrash.nodes.map(\.layerIndex)), Set([0, 1, 2, 3]))
        // Every edge flows strictly left-to-right (no spiderweb cycles!)
        let crashNodesById = Dictionary(uniqueKeysWithValues: liveCrash.nodes.map { ($0.id, $0) })
        for edge in liveCrash.edges {
            let src = crashNodesById[edge.source]!
            let dst = crashNodesById[edge.target]!
            XCTAssertLessThan(src.layerIndex, dst.layerIndex, "LIVE edge \(edge.id) must flow left-to-right")
            XCTAssertLessThan(src.layoutPos.x, dst.layoutPos.x)
        }
        let crashOutput = try! XCTUnwrap(crashNodesById["today_output"])
        XCTAssertEqual(crashOutput.displayLabel, "CRASHING")
        XCTAssertTrue(crashOutput.isActiveAlert)
        XCTAssertTrue(crashNodesById["westward_travel"]?.isActiveAlert == true)
        XCTAssertTrue(crashNodesById["cooling_3h_slowed"]?.isActiveAlert == true)
        XCTAssertTrue(crashNodesById["hrv_froze_rigid"]?.isActiveAlert == true)
        XCTAssertTrue(crashNodesById["bedtime_tension"]?.isActiveAlert == true)
        XCTAssertNotNil(liveCrash.workoutOutlook)

        // B. Peak Rested night with morning Bay swim + calm bed + <50 floor + full late REM
        let peakEq = CrashAndForecastEngine.computeEquilibriumVector(
            bioDate: "2025-05-11",
            onsetStress60m: 22.0,
            inSleepStressMean: 14.0,
            hrvZscore28d: 0.9,
            hrvRmssdDiff7d: 12.2,
            hrDipSlopeFirst3h: -1.4,
            nnHrBpm: 47.4,
            isPostReturnWindow: false,
            cycleTrimpLag0: 0.0,
            cycleTrimp72hMax: 0.0,
            isStrainTrough: false
        )
        let peakSnap = DailyStateSnapshot(
            bioDate: "2025-05-11",
            hasMainSleep: true,
            mainStartUtcEpoch: 1778482800,
            mainEndUtcEpoch: 1778511600,
            tzOffsetMin: -420,
            asleepMin: 480.0,
            deepMin: 72.0,
            lightMin: 310.0,
            remMin: 98.0,
            awakeMin: 10.0,
            lateC3C5RemMin: 56.0,
            nnHrBpm: 47.4,
            isBelow50Floor: true,
            hrvMeanMs: 101.0,
            hrvZscore28d: 0.9,
            hrvRmssdDiff7d: 12.2,
            hrDipSlopeFirst3h: -1.4,
            hrHrvAntiphaseR: -0.10,
            lemursNadirBinPct: 58.0,
            onsetStress60mMean: 22.0,
            inSleepStressMean: 14.0,
            markovEntropyRate: 0.35,
            sleepDebt3dMin: 0.0,
            pdlmoHr: 22.5,
            absMistimingHr: 0.4,
            isTravelAway: false,
            isPostReturnWindow: false,
            daysSinceReturn: nil,
            isStrainTrough: false,
            hasNap: false,
            napTotalMin: nil,
            cycleTrimpLag0: 0.0,
            cycleTrimp72hMax: 0.0,
            lastHighTrimpCycleEndUtc: nil,
            tonightFloorForecastBpm: 47.2,
            tonightFloorBandBpm: 2.3,
            equilibrium: peakEq,
            verdictLine: "Peak rested",
            seesawVerdictLine: "Calm"
        )
        let livePeak = CausalGraphEngine.evaluate(
            snapshot: peakSnap,
            hasMorningBaySwim: true,
            counterfactual: nil,
            registry: reg
        )
        let peakNodesById = Dictionary(uniqueKeysWithValues: livePeak.nodes.map { ($0.id, $0) })
        let peakOutput = try! XCTUnwrap(peakNodesById["today_output"])
        XCTAssertEqual(peakOutput.displayLabel, "PEAK RESTED")
        XCTAssertTrue(peakOutput.isProtectiveActive)
        XCTAssertFalse(peakOutput.isActiveAlert)
        XCTAssertTrue(peakNodesById["morning_bay_swim"]?.isProtectiveActive == true)
        XCTAssertTrue(peakNodesById["steady_recovery"]?.isProtectiveActive == true)
        XCTAssertTrue(peakNodesById["sleeping_floor"]?.isProtectiveActive == true)
        XCTAssertTrue(peakNodesById["late_night_rem"]?.isProtectiveActive == true)
        XCTAssertTrue(livePeak.edges.contains(where: { $0.isActive && $0.isProtective }))
    }

    // MARK: - 4. 02 Web SIMULATE: Forward Left-to-Right Branching From TODAY Toward Recovery

    func testSimulateForwardBranchingFromTodayToRecoveryOutcomes() {
        let reg = LockedModelRegistry.defaultLocked
        let crashSnap = makeTestSnapshot(
            nnHr: 53.4,
            hrv: 66.0,
            stress: 50.0,
            diff7d: 5.2,
            slope3h: 0.2,
            antiphaseR: -0.62,
            nadirPct: 86.0,
            cycleTrimp: 195.0,
            postReturn: false,
            isTrough: true
        )

        let baselineReq = CounterfactualRequest(
            onsetStress: 50.0,
            cyclingTrimp: 195.0,
            sleepDurationHr: 6.2,
            morningBaySwim: false,
            dimLights10PM: false,
            protectWeekendWake: false,
            basePrevNnHr: 53.4,
            baseNnHrRoll7: 51.8,
            baseLag0ActiveHr: 0.0,
            baseOnsetStress: 50.0,
            baseInSleepStress: 32.0,
            baseHrvZscore28d: -1.4,
            baseSleepDebt3dMin: 220.0,
            baseSleepDurationHr: 6.2,
            baseCyclingTrimp: 195.0,
            isPostReturnWindow: false,
            priorDayTrimp: 80.0
        )
        var improvedReq = baselineReq
        improvedReq.onsetStress = 24.0
        improvedReq.sleepDurationHr = 7.8
        improvedReq.cyclingTrimp = 110.0
        improvedReq.morningBaySwim = true
        improvedReq.dimLights10PM = true
        improvedReq.protectWeekendWake = true

        let evalBefore = CausalGraphEngine.evaluate(snapshot: crashSnap, hasMorningBaySwim: false, counterfactual: baselineReq, registry: reg)
        let evalAfter = CausalGraphEngine.evaluate(snapshot: crashSnap, hasMorningBaySwim: true, counterfactual: improvedReq, registry: reg)

        guard let resBefore = evalBefore.counterfactualResult, let resAfter = evalAfter.counterfactualResult else {
            XCTFail("Expected counterfactual responses")
            return
        }

        // Anchored in Column 0 (`sim_now`), branching left-to-right across 4 layers to outcomes in Column 3
        XCTAssertEqual(evalBefore.layerHeaders.count, 4)
        XCTAssertEqual(evalBefore.nodes.filter { $0.layerIndex == 0 }.map(\.id), ["sim_now"])
        let simById = Dictionary(uniqueKeysWithValues: evalAfter.nodes.map { ($0.id, $0) })
        for edge in evalAfter.edges {
            let src = simById[edge.source]!
            let dst = simById[edge.target]!
            XCTAssertLessThan(src.layerIndex, dst.layerIndex, "SIMULATE edge \(edge.id) must flow strictly left-to-right")
        }

        // Toggling recovery levers dramatically lowers crash risk and reroutes the active outcome node
        XCTAssertLessThan(resAfter.pStrain3d, resBefore.pStrain3d - 0.35)
        XCTAssertLessThan(resAfter.predictedNnHrBpm, resBefore.predictedNnHrBpm - 1.5)

        let beforeCrashing = evalBefore.nodes.first(where: { $0.id == "outcome_crashing" })
        XCTAssertTrue(beforeCrashing?.isActiveAlert == true, "Unchanged rough night should route to STILL CRASHING")

        let afterCrashing = evalAfter.nodes.first(where: { $0.id == "outcome_crashing" })
        let afterInside = evalAfter.nodes.first(where: { $0.id == "outcome_inside" })
        let afterRecovering = evalAfter.nodes.first(where: { $0.id == "outcome_recovering" })
        XCTAssertEqual(afterCrashing?.isActiveAlert, false, "Applying recovery habits should exit STILL CRASHING")
        XCTAssertTrue((afterInside?.isProtectiveActive == true) || (afterRecovering?.isActiveAlert == true))
    }

    // MARK: - 5. Sparse Overnight HR & Seesaw Consistency + Crash Count Guard + PersonalProfile Privacy Gate

    func testPersonalProfileDefaultsHaveZeroPersonalTripsOrStats() throws {
        PersonalProfileStore.resetToGenericDefaults()
        let def = PersonalProfileStore.current
        XCTAssertTrue(def.destinationDisplayAliases.isEmpty, "Public generic defaults must have empty destination aliases")
        XCTAssertTrue(def.crashEpisodeStories.isEmpty, "Public generic defaults must have empty custom crash stories")
        XCTAssertNil(def.defaultSelectedCrashId, "Public generic defaults must not pin a specific crash episode ID")
        XCTAssertEqual(def.minimumSeedWorkouts, 1)
        XCTAssertEqual(def.minimumSeedGoldNights, 1)

        // Verify local override file loads cleanly if present on the owner's machine
        let thisFile = URL(fileURLWithPath: #filePath)
        let iosRoot = thisFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let localURL = iosRoot.appendingPathComponent("CorosLab/Resources/personal_profile.local.json")
        if FileManager.default.fileExists(atPath: localURL.path) {
            XCTAssertTrue(PersonalProfileStore.load(from: localURL))
            XCTAssertFalse(PersonalProfileStore.current.crashEpisodeStories.isEmpty)
            PersonalProfileStore.resetToGenericDefaults()
        }
    }

    func testSparseOvernightHrNeverContradictsSeesawOrFloor() async throws {
        guard let repo = try openTempSeedRepo() else {
            throw XCTSkip("coros_seed.sqlite.gz not present")
        }

        // Simulate post-4 AM sleep 04:44 - 11:32 PST with sparse 10-min `other_worn` HR & offset 10-min HRV
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: -480 * 60)!
        let startDt = cal.date(from: DateComponents(year: 2025, month: 3, day: 16, hour: 4, minute: 44))!
        let endDt = cal.date(from: DateComponents(year: 2025, month: 3, day: 16, hour: 11, minute: 32))!
        let sEpoch = Int64(startDt.timeIntervalSince1970)
        let eEpoch = Int64(endDt.timeIntervalSince1970)
        let synthDate = "2027-01-16"

        let blocks = [
            SleepStageBlockRecord(
                blockId: "sparse-synth-1", bioDate: synthDate,
                stage: .deep, isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: sEpoch, endUtcEpoch: sEpoch + 4800,
                tzOffsetMin: -480, durationMin: 80.0, sourceName: "COROS"
            ),
            SleepStageBlockRecord(
                blockId: "sparse-synth-2", bioDate: synthDate,
                stage: .rem, isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: sEpoch + 4800, endUtcEpoch: sEpoch + 8700,
                tzOffsetMin: -480, durationMin: 65.0, sourceName: "COROS"
            ),
            SleepStageBlockRecord(
                blockId: "sparse-synth-3", bioDate: synthDate,
                stage: .light, isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: sEpoch + 8700, endUtcEpoch: eEpoch,
                tzOffsetMin: -480, durationMin: Double(eEpoch - (sEpoch + 8700)) / 60.0, sourceName: "COROS"
            ),
        ]
        try await repo.upsertSleepStageBlocks(blocks)

        // Sparse 10-min HR samples (14 samples across 6.8h) + offset 10-min HRV (240s > old 180s window) with ultradian antiphase waves
        var hrSamples: [IntradayHRSample] = []
        var hrvSamples: [IntradayHRVSample] = []
        for step in 0..<14 {
            let ts = sEpoch + 900 + Int64(step) * 1650
            let wave = sin(Double(step) * 1.15)
            let hr = 58.0 - Double(step) * 0.35 + 3.2 * wave
            let hrv = 64.0 + Double(step) * 0.9 - 9.0 * wave // strongly anti-phase with HR!
            hrSamples.append(IntradayHRSample(
                tsUtcEpoch: ts,
                hrBpm: hr,
                context: .otherWorn,
                bioDate: synthDate,
                workoutId: nil,
                tzOffsetMin: -480,
                sourceName: "COROS"
            ))
            hrvSamples.append(IntradayHRVSample(
                tsUtcEpoch: ts + 240,
                tzOffsetMin: -480,
                corosWakeDate: synthDate,
                hrvMs: hrv,
                status: 1,
                confidence: 1.0
            ))
        }
        try await repo.upsertIntradayHR(hrSamples)
        try await repo.upsertIntradayHRV(hrvSamples)
        try await repo.recomputeGoldNights(bioDates: [synthDate])

        let nights = try await repo.fetchAllDailyNights()
        let synthNight = try XCTUnwrap(nights.first(where: { $0.bioDate == synthDate }))
        XCTAssertTrue(synthNight.hasOvernightHr, "Chartable overnight HR must mark hasOvernightHr = true")
        XCTAssertNotNil(synthNight.nnHrBpm, "FLOOR BPM must NEVER be nil when valid overnight HR points exist")
        XCTAssertNotNil(synthNight.lemursNadirBinPct, "HR BOTTOM % must NEVER be nil when valid overnight HR points exist")
        XCTAssertNotNil(synthNight.hrHrvAntiphaseR, "Seesaw correlation must pair offset 10-min HR & HRV cleanly")
        XCTAssertLessThan(synthNight.hrHrvAntiphaseR ?? 0, -0.5)
    }

    func testMineCrashEpisodesDoesNotInflateShortUngroupedPostSeedNights() async throws {
        guard let repo = try openTempSeedRepo() else {
            throw XCTSkip("coros_seed.sqlite.gz not present")
        }
        var nights = try await repo.fetchAllDailyNights()
        let baseEpisodes = PersonalResearchEngine.mineCrashEpisodes(from: nights)
        let baseCount = baseEpisodes.count
        XCTAssertGreaterThan(baseCount, 0)

        // Append 4 synthetic post-seed nights with `troughEpisodeId == nil` and `isStrainTrough == true`
        let template = try XCTUnwrap(nights.last)
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let baseData = try encoder.encode(template)
        for day in 11...14 {
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: baseData) as? [String: Any])
            json["bioDate"] = String(format: "2027-01-%02d", day)
            json["isStrainTrough"] = true
            json.removeValue(forKey: "troughEpisodeId")
            let mutatedData = try JSONSerialization.data(withJSONObject: json)
            let synth = try decoder.decode(DailyNightRow.self, from: mutatedData)
            nights.append(synth)
        }

        let episodes = PersonalResearchEngine.mineCrashEpisodes(from: nights)
        XCTAssertEqual(episodes.count, baseCount, "Short ungrouped post-seed trough nights must NEVER inflate episode count")
    }

    // MARK: - 6. Post-4 AM Sleep MCP HR Fallback & HealthKit `other_worn` HR Promotion

    func testPost4AMSleepMcpFallbackAndHealthKitHrPromotion() async throws {
        guard let repo = try openTempSeedRepo() else {
            throw XCTSkip("coros_seed.sqlite.gz not present")
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: -480 * 60)!
        let startDt = cal.date(from: DateComponents(year: 2027, month: 1, day: 18, hour: 4, minute: 44))!
        let endDt = cal.date(from: DateComponents(year: 2027, month: 1, day: 18, hour: 11, minute: 32))!
        let sEpoch = Int64(startDt.timeIntervalSince1970)
        let eEpoch = Int64(endDt.timeIntervalSince1970)
        let synthDate = "2027-01-18"

        let blocks = [
            SleepStageBlockRecord(
                blockId: "hk-synth-1", bioDate: synthDate,
                stage: .deep, isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: sEpoch, endUtcEpoch: sEpoch + 7200,
                tzOffsetMin: -480, durationMin: 120.0, sourceName: "COROS"
            ),
            SleepStageBlockRecord(
                blockId: "hk-synth-2", bioDate: synthDate,
                stage: .light, isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: sEpoch + 7200, endUtcEpoch: eEpoch,
                tzOffsetMin: -480, durationMin: Double(eEpoch - (sEpoch + 7200)) / 60.0, sourceName: "COROS"
            ),
        ]
        try await repo.upsertSleepStageBlocks(blocks)
        try await repo.upsertIntradayHRV([
            IntradayHRVSample(tsUtcEpoch: sEpoch + 1800, tzOffsetMin: -480, corosWakeDate: synthDate, hrvMs: 64.0, status: 1, confidence: 1.0),
            IntradayHRVSample(tsUtcEpoch: sEpoch + 7200, tzOffsetMin: -480, corosWakeDate: synthDate, hrvMs: 66.0, status: 1, confidence: 1.0),
        ])
        try await repo.applySleepDailyEnrichments([
            synthDate: SleepDailyEnrichment(
                deepMinReported: 120.0,
                lightMinReported: 288.0,
                remMinReported: 0.0,
                sleepHrAvgBpm: 54.0,
                sleepHrMinBpm: 49.0,
                sleepHrMaxBpm: 62.0
            )
        ])

        try await repo.recomputeGoldNights(bioDates: [synthDate])

        let nightsBefore = try await repo.fetchAllDailyNights()
        let beforeNight = try XCTUnwrap(nightsBefore.first(where: { $0.bioDate == synthDate }))
        XCTAssertEqual(beforeNight.nnHrBpm ?? -1, 49.0, accuracy: 0.01)
        XCTAssertFalse(beforeNight.hasOvernightHr)
        XCTAssertEqual(beforeNight.mainStartUtc, sEpoch)
        XCTAssertEqual(beforeNight.mainEndUtc, eEpoch)

        var hkSamples: [IntradayHRSample] = []
        var ts = sEpoch + 180
        var step = 0
        while ts <= eEpoch - 180 {
            let bpm = 56.0 - min(8.0, Double(step) * 0.15)
            hkSamples.append(IntradayHRSample(
                tsUtcEpoch: ts,
                hrBpm: bpm,
                context: .otherWorn,
                bioDate: synthDate,
                workoutId: nil,
                tzOffsetMin: -480,
                sourceName: "COROS"
            ))
            ts += 180
            step += 1
        }
        try await repo.upsertIntradayHR(hkSamples)
        try await repo.recomputeGoldNights(bioDates: [synthDate])

        let nightsAfter = try await repo.fetchAllDailyNights()
        let afterNight = try XCTUnwrap(nightsAfter.first(where: { $0.bioDate == synthDate }))
        XCTAssertTrue(afterNight.hasOvernightHr)
        XCTAssertNotNil(afterNight.nnHrBpm)
        XCTAssertEqual(afterNight.nnHrBpm ?? 99, 48.0, accuracy: 0.5)

        let bundle = try await repo.fetchNightIntradayBundle(bioDate: synthDate)
        XCTAssertGreaterThanOrEqual(bundle.overnightHR.count, 100)
    }

    // MARK: - Helpers

    private func listSwiftFiles(under dir: URL) -> [URL] {
        var out: [URL] = []
        if let enumerator = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil) {
            for case let fileURL as URL in enumerator where fileURL.pathExtension == "swift" {
                out.append(fileURL)
            }
        }
        return out
    }

    private func openTempSeedRepo() throws -> CorosRepository? {
        let thisFile = URL(fileURLWithPath: #filePath)
        let iosRoot = thisFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let seedGzURL = iosRoot.appendingPathComponent("CorosLab/Resources/coros_seed.sqlite.gz")
        guard FileManager.default.fileExists(atPath: seedGzURL.path) else { return nil }

        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("coros-v12-seed-\(UUID().uuidString)")
        let destURL = tmpDir.appendingPathComponent("live.sqlite")
        let dbManager = try DatabaseManager.openOrUnpackSeed(seedGzipURL: seedGzURL, destinationURL: destURL)
        return CorosRepository(databaseManager: dbManager)
    }

    private func flattenLens(_ prefix: String, _ lens: SpatialLensContent) -> [(String, String)] {
        var out: [(String, String)] = [
            ("\(prefix)_eyebrow", lens.eyebrow),
            ("\(prefix)_headline", lens.headline),
            ("\(prefix)_research", lens.researchNote),
            ("\(prefix)_move", lens.tonightMove),
        ]
        for pt in lens.contrastPoints {
            out.append(("\(prefix)_pt_\(pt.label)", "\(pt.label) \(pt.value)"))
        }
        return out
    }

    private func makeTestSnapshot(
        nnHr: Double,
        hrv: Double,
        stress: Double,
        diff7d: Double,
        slope3h: Double,
        antiphaseR: Double,
        nadirPct: Double,
        cycleTrimp: Double,
        postReturn: Bool,
        isTrough: Bool
    ) -> DailyStateSnapshot {
        let eq = CrashAndForecastEngine.computeEquilibriumVector(
            bioDate: "2025-03-16",
            onsetStress60m: stress,
            inSleepStressMean: stress * 0.65,
            hrvZscore28d: isTrough ? -1.6 : 0.2,
            hrvRmssdDiff7d: diff7d,
            hrDipSlopeFirst3h: slope3h,
            nnHrBpm: nnHr,
            isPostReturnWindow: postReturn,
            cycleTrimpLag0: cycleTrimp,
            cycleTrimp72hMax: cycleTrimp,
            isStrainTrough: isTrough
        )
        let verdict = CrashAndForecastEngine.makeVerdictLine(
            equilibrium: eq,
            nnHrBpm: nnHr,
            hrvRmssdDiff7d: diff7d,
            isPostReturnWindow: postReturn,
            daysSinceReturn: postReturn ? 2 : nil,
            cycleTrimp72hMax: cycleTrimp
        )
        let seesaw = CrashAndForecastEngine.makeSeesawVerdictLine(antiphaseR: antiphaseR, nnHrBpm: nnHr)
        return DailyStateSnapshot(
            bioDate: "2025-03-16",
            hasMainSleep: true,
            mainStartUtcEpoch: 1797425040,
            mainEndUtcEpoch: 1797449520,
            tzOffsetMin: -480,
            asleepMin: 408.0,
            deepMin: 58.0,
            lightMin: 310.0,
            remMin: 40.0,
            awakeMin: 12.0,
            lateC3C5RemMin: 22.0,
            nnHrBpm: nnHr,
            isBelow50Floor: nnHr < 50.0,
            hrvMeanMs: hrv,
            hrvZscore28d: isTrough ? -1.6 : 0.2,
            hrvRmssdDiff7d: diff7d,
            hrDipSlopeFirst3h: slope3h,
            hrHrvAntiphaseR: antiphaseR,
            lemursNadirBinPct: nadirPct,
            onsetStress60mMean: stress,
            inSleepStressMean: stress * 0.65,
            markovEntropyRate: 0.42,
            sleepDebt3dMin: 160.0,
            pdlmoHr: 24.4,
            absMistimingHr: 1.3,
            isTravelAway: false,
            isPostReturnWindow: postReturn,
            daysSinceReturn: postReturn ? 2 : nil,
            isStrainTrough: isTrough,
            hasNap: false,
            napTotalMin: nil,
            cycleTrimpLag0: cycleTrimp,
            cycleTrimp72hMax: cycleTrimp,
            lastHighTrimpCycleEndUtc: nil,
            tonightFloorForecastBpm: nnHr - 0.8,
            tonightFloorBandBpm: 2.3,
            equilibrium: eq,
            verdictLine: verdict,
            seesawVerdictLine: seesaw
        )
    }
}
