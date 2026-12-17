import Foundation

// MARK: - Layered Neural Network Causal Graph Types (v2.0)

public enum CausalNodeCategory: String, Codable, Sendable {
    case modifiableLever = "modifiable_lever"
    case contextTrigger = "context_trigger"
    case overnightMediator = "overnight_mediator"
    case earlyWarning = "early_warning"
    case outcome
}

public enum CausalEdgeDirection: String, Codable, Sendable {
    case positive
    case negative
}

public struct CausalNodeLayoutPos: Codable, Sendable, Equatable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct CausalGraphNodeState: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let displayLabel: String
    public let category: CausalNodeCategory
    public let layerIndex: Int
    public let currentValue: Double?
    public let valueSubtitle: String
    public let unit: String
    public let baselineValue: Double
    public let isActiveAlert: Bool
    public let isProtectiveActive: Bool
    public let isInteractiveLever: Bool
    public let isToggleOn: Bool
    public let impactTag: String?
    public let activationRule: String
    public let layoutPos: CausalNodeLayoutPos

    public init(
        id: String,
        displayLabel: String,
        category: CausalNodeCategory,
        layerIndex: Int = 0,
        currentValue: Double?,
        valueSubtitle: String,
        unit: String,
        baselineValue: Double,
        isActiveAlert: Bool,
        isProtectiveActive: Bool = false,
        isInteractiveLever: Bool = false,
        isToggleOn: Bool = false,
        impactTag: String? = nil,
        activationRule: String,
        layoutPos: CausalNodeLayoutPos
    ) {
        self.id = id
        self.displayLabel = displayLabel
        self.category = category
        self.layerIndex = layerIndex
        self.currentValue = currentValue.finiteOrNil
        self.valueSubtitle = valueSubtitle
        self.unit = unit
        self.baselineValue = baselineValue
        self.isActiveAlert = isActiveAlert
        self.isProtectiveActive = isProtectiveActive
        self.isInteractiveLever = isInteractiveLever
        self.isToggleOn = isToggleOn
        self.impactTag = impactTag
        self.activationRule = activationRule
        self.layoutPos = layoutPos
    }
}

public struct CausalGraphEdgeState: Codable, Sendable, Equatable, Identifiable {
    public var id: String { edgeId }
    public let edgeId: String
    public let source: String
    public let target: String
    public let lagDays: Int
    public let direction: CausalEdgeDirection
    public let effectSizeValue: Double
    public let effectSizeUnit: String
    public let ci95Low: Double
    public let ci95High: Double
    public let evidence: String
    public let isActive: Bool
    public let isProtective: Bool
    public let caveat: String

    public init(
        edgeId: String,
        source: String,
        target: String,
        lagDays: Int,
        direction: CausalEdgeDirection,
        effectSizeValue: Double,
        effectSizeUnit: String,
        ci95Low: Double,
        ci95High: Double,
        evidence: String,
        isActive: Bool,
        isProtective: Bool = false,
        caveat: String
    ) {
        self.edgeId = edgeId
        self.source = source
        self.target = target
        self.lagDays = lagDays
        self.direction = direction
        self.effectSizeValue = effectSizeValue
        self.effectSizeUnit = effectSizeUnit
        self.ci95Low = ci95Low
        self.ci95High = ci95High
        self.evidence = evidence
        self.isActive = isActive
        self.isProtective = isProtective
        self.caveat = caveat
    }
}

public struct ActivePathwayFlags: Codable, Sendable, Equatable {
    public let postReturnCrashCascade: Bool
    public let cyclingHangover48To72h: Bool
    public let wiredLateNightTrap: Bool
    public let midweekRemAmputation: Bool
    public let preCrashRigidityLock: Bool
    public let trackGaitCollapseRisk: Bool

    public init(
        postReturnCrashCascade: Bool,
        cyclingHangover48To72h: Bool,
        wiredLateNightTrap: Bool,
        midweekRemAmputation: Bool,
        preCrashRigidityLock: Bool,
        trackGaitCollapseRisk: Bool
    ) {
        self.postReturnCrashCascade = postReturnCrashCascade
        self.cyclingHangover48To72h = cyclingHangover48To72h
        self.wiredLateNightTrap = wiredLateNightTrap
        self.midweekRemAmputation = midweekRemAmputation
        self.preCrashRigidityLock = preCrashRigidityLock
        self.trackGaitCollapseRisk = trackGaitCollapseRisk
    }

    public var activeCount: Int {
        [
            postReturnCrashCascade,
            cyclingHangover48To72h,
            wiredLateNightTrap,
            midweekRemAmputation,
            preCrashRigidityLock,
            trackGaitCollapseRisk,
        ].filter { $0 }.count
    }
}

public struct TodayWorkoutOutlook: Codable, Sendable, Equatable {
    public let runSwimStatus: String
    public let runSwimCaution: Bool
    public let trackStatus: String
    public let trackCaution: Bool

    public init(runSwimStatus: String, runSwimCaution: Bool, trackStatus: String, trackCaution: Bool) {
        self.runSwimStatus = runSwimStatus
        self.runSwimCaution = runSwimCaution
        self.trackStatus = trackStatus
        self.trackCaution = trackCaution
    }
}

public struct CausalGraphEvaluation: Codable, Sendable, Equatable {
    public let graphVersion: String
    public let bioDate: String
    public let isSimulated: Bool
    public let layerHeaders: [String]
    public let nodes: [CausalGraphNodeState]
    public let edges: [CausalGraphEdgeState]
    public let activePathwayFlags: ActivePathwayFlags
    public let activeChainSummary: String
    public let workoutOutlook: TodayWorkoutOutlook?
    public let counterfactualResult: CounterfactualResponse?

    public init(
        graphVersion: String = "v2.0-layered",
        bioDate: String,
        isSimulated: Bool,
        layerHeaders: [String] = ["3–7 DAYS", "1–2 DAYS", "LAST NIGHT", "TODAY"],
        nodes: [CausalGraphNodeState],
        edges: [CausalGraphEdgeState],
        activePathwayFlags: ActivePathwayFlags,
        activeChainSummary: String,
        workoutOutlook: TodayWorkoutOutlook? = nil,
        counterfactualResult: CounterfactualResponse?
    ) {
        self.graphVersion = graphVersion
        self.bioDate = bioDate
        self.isSimulated = isSimulated
        self.layerHeaders = layerHeaders
        self.nodes = nodes
        self.edges = edges
        self.activePathwayFlags = activePathwayFlags
        self.activeChainSummary = activeChainSummary
        self.workoutOutlook = workoutOutlook
        self.counterfactualResult = counterfactualResult
    }
}

// MARK: - CausalGraphEngine (v2.0 Structured 4-Column Left-to-Right Layered Neural Network)

public enum CausalGraphEngine {

    public static let graphVersion = "v2.0-layered"

    /// Canonical 4-column X positions (strictly monotonic left -> right, zero clutter).
    public static let layerXs: [Double] = [0.12, 0.37, 0.63, 0.88]

    /// Evaluates either:
    /// - `LIVE` mode (`counterfactual == nil`): 4-column left-to-right history causal network
    ///   (`3–7 DAYS AGO` -> `1–2 DAYS AGO` -> `LAST NIGHT` -> `TODAY`) tracing both stressors AND stabilizers.
    /// - `SIMULATE` mode (`counterfactual != nil`): 4-column forward choice network anchored in TODAY on the far left
    ///   (`NOW` -> `TONIGHT` -> `1–3 DAYS` -> `PROJECTED OUTCOME`) that reroutes live as she toggles habits.
    public static func evaluate(
        snapshot: DailyStateSnapshot,
        hasMorningBaySwim: Bool = false,
        recentNights: [DailyNightRow] = [],
        recentWorkouts: [WorkoutSummaryRow] = [],
        counterfactual: CounterfactualRequest? = nil,
        registry: LockedModelRegistry = .defaultLocked
    ) -> CausalGraphEvaluation {
        if let req = counterfactual {
            return evaluateForwardSimulate(
                snapshot: snapshot,
                request: req,
                registry: registry
            )
        } else {
            return evaluateLayeredLive(
                snapshot: snapshot,
                hasMorningBaySwim: hasMorningBaySwim,
                recentNights: recentNights,
                recentWorkouts: recentWorkouts,
                registry: registry
            )
        }
    }

    // MARK: - A. LIVE 4-Column Left-to-Right Layered Neural Network

    private static func evaluateLayeredLive(
        snapshot: DailyStateSnapshot,
        hasMorningBaySwim: Bool,
        recentNights: [DailyNightRow],
        recentWorkouts: [WorkoutSummaryRow],
        registry: LockedModelRegistry
    ) -> CausalGraphEvaluation {
        let sortedHistory = recentNights
            .filter { $0.bioDate <= snapshot.bioDate }
            .sorted { $0.bioDate < $1.bioDate }

        let prev1To2 = Array(sortedHistory.dropLast().suffix(2))
        let prev3To7 = Array(sortedHistory.dropLast(min(2, sortedHistory.count)).suffix(5))
        let last7Nights = Array(sortedHistory.suffix(7))

        let cutoff7d = shiftIsoDate(snapshot.bioDate, byDays: -7) ?? ""
        let cutoff4d = shiftIsoDate(snapshot.bioDate, byDays: -4) ?? ""
        let windowWorkouts7d = recentWorkouts.filter { $0.localDate >= cutoff7d && $0.localDate <= snapshot.bioDate }
        let windowWorkouts4d = recentWorkouts.filter { $0.localDate >= cutoff4d && $0.localDate <= snapshot.bioDate }

        // --- COLUMN 0 (3–7 DAYS AGO: Early Stressors + Stabilizers) ---
        let travelActive = snapshot.isTravelAway
            || snapshot.isPostReturnWindow
            || last7Nights.contains(where: { $0.isTravelAway || $0.isPostReturnWindow })

        let coolingCandidates = ([snapshot.hrDipSlopeFirst3h] + prev3To7.map(\.hrDipSlopeFirst3h)).compactMap { $0.finiteOrNil }
        let worstCoolingSlope = coolingCandidates.max()
        let coolingSlowed = worstCoolingSlope.map { $0 > -0.75 } ?? false

        let recentRideMax = max(
            max(snapshot.cycleTrimpLag0, snapshot.cycleTrimp72hMax),
            windowWorkouts4d.filter { $0.subSport == "road_cycling" }.compactMap(\.trimpExp).max() ?? 0.0
        )
        let bigBikeActive = recentRideMax >= 140.0

        let hadBaySwim7d = hasMorningBaySwim
            || last7Nights.contains(where: \.lag0HasOpenWaterSwim)
            || windowWorkouts7d.contains(where: { $0.subSport == "open_water_swim" })

        let hadRoadRun4d = windowWorkouts4d.contains(where: { $0.subSport == "road_run" || $0.subSport == "trail_run" })
            || last7Nights.suffix(4).contains(where: { ($0.runTrimpLag0 ?? 0) > 15 })

        let hadWeekendCatchUp = last7Nights.contains(where: { row in
            let asleep = row.mainSleepAsleepMin.finiteOrNil ?? 0
            return asleep >= 450.0 && isWeekendOrMonday(row.bioDate)
        }) || ((snapshot.asleepMin ?? 0) >= 465.0 && !snapshot.isStrainTrough)

        // --- COLUMN 1 (1–2 DAYS AGO: Pre-Crash Momentum & Carryover) ---
        let minRigidity1to2 = ([snapshot.hrvRmssdDiff7d] + prev1To2.map(\.hrvRmssdDiff7d))
            .compactMap { $0.finiteOrNil }
            .min()
        let hrvFrozeRigid = (minRigidity1to2.map { $0 < registry.hybridRigidityThresholdMs } ?? false)

        let sleepDebtMin = snapshot.sleepDebt3dMin.finiteOrNil
            ?? prev1To2.last?.sleepDebt3dMin.finiteOrNil
        let sleepDebtHigh = (sleepDebtMin.map { $0 >= 200.0 } ?? false)
            || ((snapshot.asleepMin ?? 450) < 350.0)

        let pdlmo = snapshot.pdlmoHr.finiteOrNil
        let mistiming = snapshot.absMistimingHr.finiteOrNil
        let clockDrifted = (pdlmo.map { $0 >= 24.0 } ?? false) || (mistiming.map { $0 >= 1.25 } ?? false)
        let clockAligned = !clockDrifted && ((pdlmo.map { $0 < 23.5 } ?? false) || hadBaySwim7d)

        let trailingFloors = prev1To2.compactMap { $0.nnHrBpm.finiteOrNil }
        let steadyRecoveryActive: Bool = {
            if snapshot.equilibrium.zone == .activeCrash { return false }
            let floorsOk = trailingFloors.isEmpty
                ? ((snapshot.nnHrBpm ?? 51) < 50.0)
                : (trailingFloors.allSatisfy { $0 < 50.0 })
            let hrvOk = (snapshot.hrvZscore28d ?? 0.0) >= -0.35
            return floorsOk && hrvOk && !hrvFrozeRigid
        }()

        // --- COLUMN 2 (LAST NIGHT: Immediate Signals) ---
        let stress = snapshot.onsetStress60mMean.finiteOrNil
        let bedtimeWired = stress.map { $0 >= 35.0 } ?? false
        let bedtimeCalm = stress.map { $0 < 30.0 } ?? false

        let floorBpm = snapshot.nnHrBpm.finiteOrNil
        let floorHigh = floorBpm.map { $0 >= 50.0 } ?? false
        let floorCalm = floorBpm.map { $0 < 50.0 } ?? false

        let seesawR = snapshot.hrHrvAntiphaseR.finiteOrNil
        let seesawReactive = seesawR.map { $0 < -0.50 } ?? false
        let seesawCalm = seesawR.map { $0 > -0.25 } ?? false

        let lateRem = snapshot.lateC3C5RemMin.finiteOrNil
        let remCutShort = lateRem.map { $0 < 25.0 } ?? false
        let remFull = lateRem.map { $0 >= 40.0 } ?? false

        let nadirPct = snapshot.lemursNadirBinPct.finiteOrNil
        let hrBottomLate = nadirPct.map { $0 > 80.0 } ?? false
        let hrBottomEarly = nadirPct.map { $0 <= 70.0 } ?? false

        // --- COLUMN 3 (TODAY: Compounded Output) ---
        let zone = snapshot.equilibrium.zone
        let isPeakRested = (zone == .calm) && floorCalm && !remCutShort && !bedtimeWired && ((snapshot.hrvMeanMs ?? 90) >= 88)
        let outputLabel: String
        let outputIsAlert: Bool
        let outputIsProtective: Bool
        switch zone {
        case .activeCrash:
            outputLabel = "CRASHING"
            outputIsAlert = true
            outputIsProtective = false
        case .perimeterWarning:
            outputLabel = "ON THE EDGE"
            outputIsAlert = true
            outputIsProtective = false
        case .driftWatch:
            outputLabel = "DRIFTING"
            outputIsAlert = true
            outputIsProtective = false
        case .calm:
            outputLabel = isPeakRested ? "PEAK RESTED" : "STEADY"
            outputIsAlert = false
            outputIsProtective = true
        }
        let outputSubtitle: String = {
            if let hrv = snapshot.hrvMeanMs.finiteOrNil, zone == .activeCrash {
                return String(format: "HRV %.0f ms", hrv)
            }
            if let nn = floorBpm {
                return String(format: "%.1f bpm", nn)
            }
            if let hrv = snapshot.hrvMeanMs.finiteOrNil {
                return String(format: "HRV %.0f ms", hrv)
            }
            return zone == .calm ? "Rested" : "Elevated"
        }()

        let runSwimCaution = seesawReactive || zone == .activeCrash || (mistiming ?? 0) >= 1.5
        let trackCaution = hrBottomLate || zone == .activeCrash || (sleepDebtMin ?? 0) >= 250 || (snapshot.hrvZscore28d ?? 0) < -0.7
        let workoutOutlook = TodayWorkoutOutlook(
            runSwimStatus: runSwimCaution ? "Late Fade Risk" : "Steady Pace",
            runSwimCaution: runSwimCaution,
            trackStatus: trackCaution ? "Heavy Legs" : "Snappy Legs",
            trackCaution: trackCaution
        )

        // Build strictly 4-column left-to-right nodes
        let c0x = layerXs[0]
        let c1x = layerXs[1]
        let c2x = layerXs[2]
        let c3x = layerXs[3]

        let nodes: [CausalGraphNodeState] = [
            // Layer 0: 3–7 DAYS AGO (6 evenly spaced)
            CausalGraphNodeState(
                id: "westward_travel",
                displayLabel: "WESTWARD\nTRAVEL",
                category: .contextTrigger,
                layerIndex: 0,
                currentValue: travelActive ? Double(snapshot.daysSinceReturn ?? 0) : 0,
                valueSubtitle: travelActive ? (snapshot.daysSinceReturn.map { "Day +\($0)" } ?? "Trip") : "Home",
                unit: "days",
                baselineValue: 0,
                isActiveAlert: travelActive,
                activationRule: "Flying west home triggers half of all crashes",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.12)
            ),
            CausalGraphNodeState(
                id: "cooling_3h_slowed",
                displayLabel: "3H COOLING",
                category: .contextTrigger,
                layerIndex: 0,
                currentValue: worstCoolingSlope,
                valueSubtitle: worstCoolingSlope.map { String(format: "%+.1f/hr", $0) } ?? "Normal",
                unit: "bpm/hr",
                baselineValue: -1.1,
                isActiveAlert: coolingSlowed,
                activationRule: "3–7d early radar when heart stops cooling fast",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.27)
            ),
            CausalGraphNodeState(
                id: "big_bike_load",
                displayLabel: "BIG BIKE\nLOAD",
                category: .contextTrigger,
                layerIndex: 0,
                currentValue: recentRideMax,
                valueSubtitle: recentRideMax >= 60 ? String(format: "%.0f load", recentRideMax) : "Quiet",
                unit: "load",
                baselineValue: 140,
                isActiveAlert: bigBikeActive,
                activationRule: "140+ load rides linger in sleep for 2–4 nights",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.42)
            ),
            CausalGraphNodeState(
                id: "morning_bay_swim",
                displayLabel: "BAY SWIM",
                category: .modifiableLever,
                layerIndex: 0,
                currentValue: hadBaySwim7d ? 1 : 0,
                valueSubtitle: hadBaySwim7d ? "Clock Anchor" : "None",
                unit: "bool",
                baselineValue: 0,
                isActiveAlert: false,
                isProtectiveActive: hadBaySwim7d,
                activationRule: "Morning Bay swims pull sleep clock ~25 min earlier",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.58)
            ),
            CausalGraphNodeState(
                id: "road_run_rebound",
                displayLabel: "RUN\nREBOUND",
                category: .modifiableLever,
                layerIndex: 0,
                currentValue: hadRoadRun4d ? 1 : 0,
                valueSubtitle: hadRoadRun4d ? "Night+1 Lift" : "None",
                unit: "bool",
                baselineValue: 0,
                isActiveAlert: false,
                isProtectiveActive: hadRoadRun4d,
                activationRule: "Short SF runs rebound recovery within 24h",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.73)
            ),
            CausalGraphNodeState(
                id: "weekend_catchup",
                displayLabel: "WEEKEND\nCATCH-UP",
                category: .modifiableLever,
                layerIndex: 0,
                currentValue: hadWeekendCatchUp ? 1 : 0,
                valueSubtitle: hadWeekendCatchUp ? "Mon Peak" : "Short",
                unit: "bool",
                baselineValue: 0,
                isActiveAlert: false,
                isProtectiveActive: hadWeekendCatchUp,
                activationRule: "Full weekend sleep powers Monday's recovery peak",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.88)
            ),

            // Layer 1: 1–2 DAYS AGO (4 evenly spaced)
            CausalGraphNodeState(
                id: "hrv_froze_rigid",
                displayLabel: "HRV FROZE\nRIGID",
                category: .earlyWarning,
                layerIndex: 1,
                currentValue: minRigidity1to2,
                valueSubtitle: minRigidity1to2.map { String(format: "%.1f ms", $0) } ?? "--",
                unit: "ms",
                baselineValue: 11.6,
                isActiveAlert: hrvFrozeRigid,
                activationRule: "1–2d early crash freeze below 7.2 ms",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.17)
            ),
            CausalGraphNodeState(
                id: "sleep_debt_3d",
                displayLabel: "3-DAY\nSLEEP DEBT",
                category: .earlyWarning,
                layerIndex: 1,
                currentValue: sleepDebtMin,
                valueSubtitle: sleepDebtMin.map { String(format: "%.0fm", max(0, $0)) } ?? "--",
                unit: "min",
                baselineValue: 120,
                isActiveAlert: sleepDebtHigh,
                activationRule: "Stacked short nights build debt over 200m",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.39)
            ),
            CausalGraphNodeState(
                id: "clock_drifted_late",
                displayLabel: clockDrifted ? "CLOCK\nDRIFTED" : "SLEEP\nCLOCK",
                category: .earlyWarning,
                layerIndex: 1,
                currentValue: pdlmo,
                valueSubtitle: pdlmo.map { WatchClock.format12HourClock($0) } ?? "--",
                unit: "hr",
                baselineValue: 23.9,
                isActiveAlert: clockDrifted,
                isProtectiveActive: clockAligned,
                activationRule: "Late body clock pushes bedtime past midnight",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.61)
            ),
            CausalGraphNodeState(
                id: "steady_recovery",
                displayLabel: "STEADY\nRECOVERY",
                category: .earlyWarning,
                layerIndex: 1,
                currentValue: steadyRecoveryActive ? 1 : 0,
                valueSubtitle: steadyRecoveryActive ? "Holding <50" : "Taxed",
                unit: "state",
                baselineValue: 1,
                isActiveAlert: false,
                isProtectiveActive: steadyRecoveryActive,
                activationRule: "Multi-night calm momentum under 50 bpm",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.83)
            ),

            // Layer 2: LAST NIGHT (5 evenly spaced)
            CausalGraphNodeState(
                id: "bedtime_tension",
                displayLabel: bedtimeWired ? "WIRED\nBEDTIME" : "BEDTIME\nTENSION",
                category: .overnightMediator,
                layerIndex: 2,
                currentValue: stress,
                valueSubtitle: stress.map { String(format: "%.0f stress", $0) } ?? "--",
                unit: "pts",
                baselineValue: 30,
                isActiveAlert: bedtimeWired,
                isProtectiveActive: bedtimeCalm,
                activationRule: "Calm under 30 · wired above 35",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.13)
            ),
            CausalGraphNodeState(
                id: "sleeping_floor",
                displayLabel: "SLEEPING\nFLOOR",
                category: .overnightMediator,
                layerIndex: 2,
                currentValue: floorBpm,
                valueSubtitle: floorBpm.map { String(format: "%.1f bpm", $0) } ?? "--",
                unit: "bpm",
                baselineValue: PersonalProfileStore.current.medianFloorBpm,
                isActiveAlert: floorHigh,
                isProtectiveActive: floorCalm,
                activationRule: "Calm recovery zone sits under 50 bpm",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.315)
            ),
            CausalGraphNodeState(
                id: "hr_hrv_seesaw",
                displayLabel: "HR–HRV\nSEESAW",
                category: .overnightMediator,
                layerIndex: 2,
                currentValue: seesawR,
                valueSubtitle: seesawReactive ? "Reactive" : (seesawCalm ? "Calm" : (seesawR != nil ? "Balanced" : "--")),
                unit: "state",
                baselineValue: -0.35,
                isActiveAlert: seesawReactive,
                isProtectiveActive: seesawCalm,
                activationRule: "Reactive seesaw predicts +12% late-run drift",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.50)
            ),
            CausalGraphNodeState(
                id: "late_night_rem",
                displayLabel: "LATE-NIGHT\nREM",
                category: .overnightMediator,
                layerIndex: 2,
                currentValue: lateRem,
                valueSubtitle: lateRem.map { String(format: "%.0fm late", $0) } ?? "--",
                unit: "min",
                baselineValue: 45,
                isActiveAlert: remCutShort,
                isProtectiveActive: remFull,
                activationRule: "Final dream cycles restore clear-headed mornings",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.685)
            ),
            CausalGraphNodeState(
                id: "hr_bottom_timing",
                displayLabel: "HR BOTTOM\nTIMING",
                category: .overnightMediator,
                layerIndex: 2,
                currentValue: nadirPct,
                valueSubtitle: nadirPct.map { String(format: "%.0f%%", $0) } ?? "--",
                unit: "%",
                baselineValue: 65,
                isActiveAlert: hrBottomLate,
                isProtectiveActive: hrBottomEarly,
                activationRule: "Late HR bottom (>80%) warns of heavy track legs",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.87)
            ),

            // Layer 3: TODAY (Single prominent output hero node)
            CausalGraphNodeState(
                id: "today_output",
                displayLabel: outputLabel,
                category: .outcome,
                layerIndex: 3,
                currentValue: snapshot.equilibrium.lr2StrainProb,
                valueSubtitle: outputSubtitle,
                unit: "state",
                baselineValue: 0.25,
                isActiveAlert: outputIsAlert,
                isProtectiveActive: outputIsProtective,
                activationRule: "How the last 7 days combined into today",
                layoutPos: CausalNodeLayoutPos(x: c3x, y: 0.45)
            ),
        ]

        // Strictly Left-to-Right Layer-by-Layer Connections (Col 0->1, Col 1->2, Col 2->3)
        let nodeById = Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })
        func makeEdge(
            _ id: String, _ src: String, _ dst: String, lag: Int,
            dir: CausalEdgeDirection = .positive,
            caveat: String
        ) -> CausalGraphEdgeState {
            let s = nodeById[src]
            let d = nodeById[dst]
            let alertFlow = (s?.isActiveAlert == true) && (d?.isActiveAlert == true)
            let protectiveFlow = (s?.isProtectiveActive == true) && (d?.isProtectiveActive == true)
            // Also illuminate Layer 0 stressor -> Layer 1/2 cascade even if intermediate didn't fire directly when output is crashing
            return CausalGraphEdgeState(
                edgeId: id,
                source: src,
                target: dst,
                lagDays: lag,
                direction: dir,
                effectSizeValue: 1.0,
                effectSizeUnit: "link",
                ci95Low: 0,
                ci95High: 1,
                evidence: "\(PersonalProfileStore.current.archiveSpanLowercase) pattern",
                isActive: alertFlow || protectiveFlow,
                isProtective: protectiveFlow && !alertFlow,
                caveat: caveat
            )
        }

        let edges: [CausalGraphEdgeState] = [
            // Layer 0 -> Layer 1
            makeEdge("l01_travel_rigid", "westward_travel", "hrv_froze_rigid", lag: 3, caveat: "Flying west home often locks HRV rigid days before a crash"),
            makeEdge("l01_travel_clock", "westward_travel", "clock_drifted_late", lag: 3, caveat: "Time-zone shifts pull your sleep clock out of alignment"),
            makeEdge("l01_cool_rigid", "cooling_3h_slowed", "hrv_froze_rigid", lag: 3, caveat: "Early cooling stalls 3–7d out often precede the 1–2d HRV freeze"),
            makeEdge("l01_bike_rigid", "big_bike_load", "hrv_froze_rigid", lag: 2, caveat: "Heavy 140+ load rides tax recovery for 2–4 nights"),
            makeEdge("l01_bike_debt", "big_bike_load", "sleep_debt_3d", lag: 2, caveat: "Big climbs deepen recovery need"),
            makeEdge("l01_swim_clock", "morning_bay_swim", "clock_drifted_late", lag: 1, dir: .negative, caveat: "Morning Bay swims pull your body clock ~25 min earlier"),
            makeEdge("l01_swim_steady", "morning_bay_swim", "steady_recovery", lag: 1, caveat: "Calm cold-water swims keep weekly recovery smooth"),
            makeEdge("l01_run_steady", "road_run_rebound", "steady_recovery", lag: 1, caveat: "Short SF road runs spark a next-night recovery bounce"),
            makeEdge("l01_wknd_steady", "weekend_catchup", "steady_recovery", lag: 1, caveat: "Weekend sleep catch-up drives your Monday recovery peak"),

            // Layer 1 -> Layer 2
            makeEdge("l12_rigid_stress", "hrv_froze_rigid", "bedtime_tension", lag: 1, caveat: "Locked-up recovery makes bedtime tension hit harder"),
            makeEdge("l12_rigid_floor", "hrv_froze_rigid", "sleeping_floor", lag: 1, caveat: "Pre-crash rigidity gives way to elevated sleeping heart rate"),
            makeEdge("l12_rigid_seesaw", "hrv_froze_rigid", "hr_hrv_seesaw", lag: 1, caveat: "Fatigue tips the overnight HR–HRV curve into a reactive seesaw"),
            makeEdge("l12_debt_rem", "sleep_debt_3d", "late_night_rem", lag: 1, caveat: "Short midweek nights cut off your final dream-sleep cycles"),
            makeEdge("l12_debt_bottom", "sleep_debt_3d", "hr_bottom_timing", lag: 1, caveat: "Stacked sleep debt delays when your heart finally bottoms out"),
            makeEdge("l12_clock_stress", "clock_drifted_late", "bedtime_tension", lag: 1, caveat: "Late body clock makes wired late nights far more likely"),
            makeEdge("l12_clock_rem", "clock_drifted_late", "late_night_rem", lag: 1, caveat: "Late bedtimes get clipped by morning alarms before late REM arrives"),
            makeEdge("l12_steady_floor", "steady_recovery", "sleeping_floor", lag: 1, caveat: "Steady multi-night recovery holds sleeping heart rate under 50 bpm"),
            makeEdge("l12_steady_seesaw", "steady_recovery", "hr_hrv_seesaw", lag: 1, caveat: "Rested nights below 50 bpm keep your HR–HRV curve calm"),
            makeEdge("l12_steady_rem", "steady_recovery", "late_night_rem", lag: 1, caveat: "Full relaxed nights open up long late-cycle REM"),
            makeEdge("l12_steady_bottom", "steady_recovery", "hr_bottom_timing", lag: 1, caveat: "Rested nights let your heart cool down early in sleep"),

            // Layer 2 -> Layer 3 (All 5 Last Night signals feed TODAY)
            makeEdge("l23_stress_out", "bedtime_tension", "today_output", lag: 0, caveat: "Bedtime stress is your #1 overnight driver of today's state"),
            makeEdge("l23_floor_out", "sleeping_floor", "today_output", lag: 0, caveat: "Whether your heart rested below 50 bpm anchors today's readiness"),
            makeEdge("l23_seesaw_out", "hr_hrv_seesaw", "today_output", lag: 0, caveat: "Seesaw reactivity directly shapes late-workout endurance today"),
            makeEdge("l23_rem_out", "late_night_rem", "today_output", lag: 0, caveat: "Late-night REM governs how clear-headed you feel waking up"),
            makeEdge("l23_bottom_out", "hr_bottom_timing", "today_output", lag: 0, caveat: "Early vs. late heart-rate bottom predicts today's leg freshness"),
        ]

        let flags = ActivePathwayFlags(
            postReturnCrashCascade: travelActive,
            cyclingHangover48To72h: bigBikeActive,
            wiredLateNightTrap: bedtimeWired || (snapshot.inSleepStressMean.finiteOrNil ?? 0) >= 30.0,
            midweekRemAmputation: remCutShort && ((snapshot.asleepMin ?? 450) < 380),
            preCrashRigidityLock: hrvFrozeRigid || ((snapshot.equilibrium.lr5OnsetProb ?? 0) >= registry.lr5AlertThreshold),
            trackGaitCollapseRisk: trackCaution
        )

        let summary = buildLiveCoachSummary(
            zone: zone,
            isPeakRested: isPeakRested,
            travelActive: travelActive,
            coolingSlowed: coolingSlowed,
            bigBikeActive: bigBikeActive,
            hrvFrozeRigid: hrvFrozeRigid,
            bedtimeWired: bedtimeWired,
            stress: stress,
            floorBpm: floorBpm,
            remCutShort: remCutShort,
            hadBaySwim7d: hadBaySwim7d,
            hadWeekendCatchUp: hadWeekendCatchUp
        )

        return CausalGraphEvaluation(
            graphVersion: graphVersion,
            bioDate: snapshot.bioDate,
            isSimulated: false,
            layerHeaders: ["3–7 DAYS", "1–2 DAYS", "LAST NIGHT", "TODAY"],
            nodes: nodes,
            edges: edges,
            activePathwayFlags: flags,
            activeChainSummary: summary,
            workoutOutlook: workoutOutlook,
            counterfactualResult: nil
        )
    }

    // MARK: - B. SIMULATE 4-Column Forward Choice Network (TODAY on Left -> Outcomes on Right!)

    private static func evaluateForwardSimulate(
        snapshot: DailyStateSnapshot,
        request: CounterfactualRequest,
        registry: LockedModelRegistry
    ) -> CausalGraphEvaluation {
        let cf = CrashAndForecastEngine.simulateCounterfactual(request, registry: registry)

        let startZone = snapshot.equilibrium.zone
        let startIsCalm = (startZone == .calm)
        let startStressTestMode = startIsCalm && (request.baseOnsetStress < 32.0)

        let startTitle: String
        switch startZone {
        case .activeCrash: startTitle = "TODAY:\nCRASHING"
        case .perimeterWarning: startTitle = "TODAY:\nON EDGE"
        case .driftWatch: startTitle = "TODAY:\nDRIFTING"
        case .calm:
            startTitle = ((snapshot.nnHrBpm ?? 51) < 50 && (snapshot.lateC3C5RemMin ?? 0) >= 35)
                ? "TODAY:\nPEAK RESTED"
                : "TODAY:\nSTEADY"
        }
        let startSub: String = {
            if let hrv = snapshot.hrvMeanMs.finiteOrNil, startZone == .activeCrash {
                return String(format: "HRV %.0f ms", hrv)
            }
            if let nn = snapshot.nnHrBpm.finiteOrNil {
                return String(format: "%.1f bpm", nn)
            }
            return "Live state"
        }()

        // Determine toggle states for Col 1 (TONIGHT) & Col 2 (1–3 DAYS)
        let calmBedOn = startStressTestMode
            ? (request.onsetStress >= 38.0)   // Stress-testing a wired night!
            : (request.onsetStress < 30.0)    // Protective calm wind-down!
        let sleepOn = startStressTestMode
            ? (request.sleepDurationHr < 6.0) // Stress-testing a 5h short night!
            : (request.sleepDurationHr >= 7.5) // Protective 7.5h+ full sleep!
        let dimOn = request.dimLights10PM

        let swimOn = request.morningBaySwim
        let bikeOn = startStressTestMode
            ? (request.cyclingTrimp >= 180.0) // Stress-testing a big 200-load ride!
            : (request.cyclingTrimp < 130.0)  // Protective easy ride cap!
        let weekendOn = request.protectWeekendWake

        // Determine WHICH projected outcome node in Col 3 lights up!
        let isProjectedInside = (cf.pStrain3d < 0.28) && (cf.predictedNnHrBpm < 50.2)
        let isProjectedCrashing = (cf.pStrain3d >= 0.48) || (cf.predictedNnHrBpm >= 52.5)
        let isProjectedRecovering = !isProjectedInside && !isProjectedCrashing

        let activeOutcomeId: String = isProjectedInside
            ? "outcome_inside"
            : (isProjectedCrashing ? "outcome_crashing" : "outcome_recovering")

        let c0x = layerXs[0]
        let c1x = layerXs[1]
        let c2x = layerXs[2]
        let c3x = layerXs[3]

        let nodes: [CausalGraphNodeState] = [
            // Column 0: Single Anchor Starting Node (NOW)
            CausalGraphNodeState(
                id: "sim_now",
                displayLabel: startTitle,
                category: .contextTrigger,
                layerIndex: 0,
                currentValue: snapshot.nnHrBpm ?? snapshot.hrvMeanMs,
                valueSubtitle: startSub,
                unit: "state",
                baselineValue: PersonalProfileStore.current.medianFloorBpm,
                isActiveAlert: !startIsCalm,
                isProtectiveActive: startIsCalm,
                activationRule: "Where your body starts right now",
                layoutPos: CausalNodeLayoutPos(x: c0x, y: 0.50)
            ),

            // Column 1: TONIGHT (3 Interactive Tappable Action Nodes)
            CausalGraphNodeState(
                id: "sim_calm_bed",
                displayLabel: startStressTestMode ? "WIRED\nBEDTIME" : "CALM\nWIND-DOWN",
                category: .modifiableLever,
                layerIndex: 1,
                currentValue: request.onsetStress,
                valueSubtitle: String(format: "%.0f stress", request.onsetStress),
                unit: "pts",
                baselineValue: request.baseOnsetStress,
                isActiveAlert: startStressTestMode ? calmBedOn : false,
                isProtectiveActive: startStressTestMode ? false : calmBedOn,
                isInteractiveLever: true,
                isToggleOn: calmBedOn,
                impactTag: startStressTestMode ? "+3 BPM" : "-47% RISK",
                activationRule: "Tap to toggle calm (<30) vs wired bedtime",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.21)
            ),
            CausalGraphNodeState(
                id: "sim_full_sleep",
                displayLabel: startStressTestMode ? "SHORT 5H\nSLEEP" : "7.5H+ FULL\nSLEEP",
                category: .modifiableLever,
                layerIndex: 1,
                currentValue: request.sleepDurationHr,
                valueSubtitle: String(format: "%.1fh", request.sleepDurationHr),
                unit: "hr",
                baselineValue: request.baseSleepDurationHr,
                isActiveAlert: startStressTestMode ? sleepOn : false,
                isProtectiveActive: startStressTestMode ? false : sleepOn,
                isInteractiveLever: true,
                isToggleOn: sleepOn,
                impactTag: startStressTestMode ? "-\(PersonalProfileStore.current.shortNightRemCutPct)% REM" : "+LATE REM",
                activationRule: "Tap to toggle full 7.8h sleep vs short night",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.50)
            ),
            CausalGraphNodeState(
                id: "sim_dim_lights",
                displayLabel: "DIM LIGHTS\n10 PM",
                category: .modifiableLever,
                layerIndex: 1,
                currentValue: dimOn ? 1 : 0,
                valueSubtitle: dimOn ? "-24m clock" : "Off",
                unit: "bool",
                baselineValue: 0,
                isActiveAlert: false,
                isProtectiveActive: dimOn,
                isInteractiveLever: true,
                isToggleOn: dimOn,
                impactTag: "-24M CLOCK",
                activationRule: "Tap to dim rooms & screens after 10 PM",
                layoutPos: CausalNodeLayoutPos(x: c1x, y: 0.79)
            ),

            // Column 2: NEXT 1–3 DAYS (3 Interactive Stacking Habit Nodes)
            CausalGraphNodeState(
                id: "sim_bay_swim",
                displayLabel: "MORNING\nBAY SWIM",
                category: .modifiableLever,
                layerIndex: 2,
                currentValue: swimOn ? 1 : 0,
                valueSubtitle: swimOn ? "-28m clock" : "Off",
                unit: "bool",
                baselineValue: 0,
                isActiveAlert: false,
                isProtectiveActive: swimOn,
                isInteractiveLever: true,
                isToggleOn: swimOn,
                impactTag: "-28M CLOCK",
                activationRule: "Tap to add a morning Bay swim",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.21)
            ),
            CausalGraphNodeState(
                id: "sim_easy_rides",
                displayLabel: startStressTestMode ? "200-LOAD\nBIKE RIDE" : "EASY RIDES\n(<130)",
                category: .modifiableLever,
                layerIndex: 2,
                currentValue: request.cyclingTrimp,
                valueSubtitle: String(format: "%.0f load", request.cyclingTrimp),
                unit: "load",
                baselineValue: request.baseCyclingTrimp,
                isActiveAlert: startStressTestMode ? bikeOn : false,
                isProtectiveActive: startStressTestMode ? false : bikeOn,
                isInteractiveLever: true,
                isToggleOn: bikeOn,
                impactTag: startStressTestMode ? "3D TAIL" : "PROTECTED",
                activationRule: "Tap to test ride load impact on sleep",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.50)
            ),
            CausalGraphNodeState(
                id: "sim_protect_weekend",
                displayLabel: "PROTECT\nWEEKEND",
                category: .modifiableLever,
                layerIndex: 2,
                currentValue: weekendOn ? 1 : 0,
                valueSubtitle: weekendOn ? "Cap ≤45m" : "Off",
                unit: "bool",
                baselineValue: 0,
                isActiveAlert: false,
                isProtectiveActive: weekendOn,
                isInteractiveLever: true,
                isToggleOn: weekendOn,
                impactTag: "NO RELAPSE",
                activationRule: "Tap to hold weekend bedtime within 45 min",
                layoutPos: CausalNodeLayoutPos(x: c2x, y: 0.79)
            ),

            // Column 3: PROJECTED FUTURE STATES (3 Branch Outcomes)
            CausalGraphNodeState(
                id: "outcome_inside",
                displayLabel: "BACK INSIDE\nCIRCLE",
                category: .outcome,
                layerIndex: 3,
                currentValue: cf.pStrain3d,
                valueSubtitle: isProjectedInside ? String(format: "%.1f bpm · %.0f%%", cf.predictedNnHrBpm, cf.pStrain3d * 100) : "<28% risk",
                unit: "prob",
                baselineValue: 0.20,
                isActiveAlert: false,
                isProtectiveActive: isProjectedInside,
                activationRule: "Projected calm state under 50 bpm",
                layoutPos: CausalNodeLayoutPos(x: c3x, y: 0.21)
            ),
            CausalGraphNodeState(
                id: "outcome_recovering",
                displayLabel: "RECOVERING",
                category: .outcome,
                layerIndex: 3,
                currentValue: cf.pStrain3d,
                valueSubtitle: isProjectedRecovering ? String(format: "%.1f bpm · %.0f%%", cf.predictedNnHrBpm, cf.pStrain3d * 100) : "28–47% risk",
                unit: "prob",
                baselineValue: 0.35,
                isActiveAlert: isProjectedRecovering,
                isProtectiveActive: false,
                activationRule: "Halfway back—add another lever tonight",
                layoutPos: CausalNodeLayoutPos(x: c3x, y: 0.50)
            ),
            CausalGraphNodeState(
                id: "outcome_crashing",
                displayLabel: startIsCalm ? "CRASH\nRISK" : "STILL\nCRASHING",
                category: .outcome,
                layerIndex: 3,
                currentValue: cf.pStrain3d,
                valueSubtitle: isProjectedCrashing ? String(format: "%.1f bpm · %.0f%%", cf.predictedNnHrBpm, cf.pStrain3d * 100) : "48%+ risk",
                unit: "prob",
                baselineValue: 0.60,
                isActiveAlert: isProjectedCrashing,
                isProtectiveActive: false,
                activationRule: "High strain persists without calming levers",
                layoutPos: CausalNodeLayoutPos(x: c3x, y: 0.79)
            ),
        ]

        // Forward Left-to-Right Edges rerouting dynamically toward `activeOutcomeId`
        let col1Ids = ["sim_calm_bed", "sim_full_sleep", "sim_dim_lights"]
        let col2Ids = ["sim_bay_swim", "sim_easy_rides", "sim_protect_weekend"]
        let col3Ids = ["outcome_inside", "outcome_recovering", "outcome_crashing"]
        let nodeMap = Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })

        let anyCol1Toggled = col1Ids.contains { nodeMap[$0]?.isToggleOn == true }
        let anyCol2Toggled = col2Ids.contains { nodeMap[$0]?.isToggleOn == true }

        var edges: [CausalGraphEdgeState] = []

        // Col 0 (NOW) -> Col 1 (TONIGHT)
        for c1 in col1Ids {
            let target = nodeMap[c1]
            let isLit = (target?.isToggleOn == true) || (!anyCol1Toggled && c1 == "sim_calm_bed")
            let isProt = (target?.isProtectiveActive == true)
            edges.append(CausalGraphEdgeState(
                edgeId: "s01_\(c1)",
                source: "sim_now",
                target: c1,
                lagDays: 0,
                direction: .positive,
                effectSizeValue: 1,
                effectSizeUnit: "choice",
                ci95Low: 0, ci95High: 1,
                evidence: "Tonight lever",
                isActive: isLit,
                isProtective: isProt,
                caveat: "Choice tonight"
            ))
        }

        // Col 1 (TONIGHT) -> Col 2 (1–3 DAYS): Clean structured parallel + diagonal rails
        let pairs12: [(String, String)] = [
            ("sim_calm_bed", "sim_bay_swim"),
            ("sim_calm_bed", "sim_easy_rides"),
            ("sim_full_sleep", "sim_easy_rides"),
            ("sim_full_sleep", "sim_protect_weekend"),
            ("sim_dim_lights", "sim_bay_swim"),
            ("sim_dim_lights", "sim_protect_weekend"),
        ]
        for (s, t) in pairs12 {
            let sNode = nodeMap[s]
            let tNode = nodeMap[t]
            let sActive = (sNode?.isToggleOn == true) || (!anyCol1Toggled && s == "sim_calm_bed")
            let tActive = (tNode?.isToggleOn == true) || (!anyCol2Toggled && t == "sim_easy_rides")
            let isLit = sActive && tActive
            let isProt = (sNode?.isProtectiveActive == true || tNode?.isProtectiveActive == true)
                && !(sNode?.isActiveAlert == true || tNode?.isActiveAlert == true)
            edges.append(CausalGraphEdgeState(
                edgeId: "s12_\(s)_\(t)",
                source: s,
                target: t,
                lagDays: 1,
                direction: .positive,
                effectSizeValue: 1,
                effectSizeUnit: "stack",
                ci95Low: 0, ci95High: 1,
                evidence: "Multi-day stack",
                isActive: isLit,
                isProtective: isProt,
                caveat: "Stacking habits"
            ))
        }

        // Col 2 (1–3 DAYS) -> Col 3 (PROJECTED OUTCOMES)
        for c2 in col2Ids {
            let sNode = nodeMap[c2]
            let sActive = (sNode?.isToggleOn == true) || (!anyCol2Toggled && c2 == "sim_easy_rides")
            for c3 in col3Ids {
                let isTargetWinner = (c3 == activeOutcomeId)
                let isLit = sActive && isTargetWinner
                let isProt = isTargetWinner && isProjectedInside
                edges.append(CausalGraphEdgeState(
                    edgeId: "s23_\(c2)_\(c3)",
                    source: c2,
                    target: c3,
                    lagDays: 2,
                    direction: .positive,
                    effectSizeValue: 1,
                    effectSizeUnit: "projection",
                    ci95Low: 0, ci95High: 1,
                    evidence: "Projected outcome",
                    isActive: isLit,
                    isProtective: isProt,
                    caveat: "Projected state"
                ))
            }
        }

        let summary = buildSimulateCoachSummary(
            request: request,
            response: cf,
            isStressTest: startStressTestMode,
            isInside: isProjectedInside,
            isRecovering: isProjectedRecovering
        )

        let flags = ActivePathwayFlags(
            postReturnCrashCascade: request.isPostReturnWindow,
            cyclingHangover48To72h: request.cyclingTrimp >= 140.0,
            wiredLateNightTrap: request.onsetStress >= 38.0,
            midweekRemAmputation: request.sleepDurationHr < 6.0,
            preCrashRigidityLock: false,
            trackGaitCollapseRisk: false
        )

        return CausalGraphEvaluation(
            graphVersion: graphVersion,
            bioDate: snapshot.bioDate,
            isSimulated: true,
            layerHeaders: ["NOW", "TONIGHT", "1–3 DAYS", "PROJECTED"],
            nodes: nodes,
            edges: edges,
            activePathwayFlags: flags,
            activeChainSummary: summary,
            workoutOutlook: nil,
            counterfactualResult: cf
        )
    }

    // MARK: - Human Coach Summary Builders

    private static func buildLiveCoachSummary(
        zone: EquilibriumZone,
        isPeakRested: Bool,
        travelActive: Bool,
        coolingSlowed: Bool,
        bigBikeActive: Bool,
        hrvFrozeRigid: Bool,
        bedtimeWired: Bool,
        stress: Double?,
        floorBpm: Double?,
        remCutShort: Bool,
        hadBaySwim7d: Bool,
        hadWeekendCatchUp: Bool
    ) -> String {
        if zone == .calm {
            var helpers: [String] = []
            if hadBaySwim7d { helpers.append("a morning Bay swim") }
            if hadWeekendCatchUp { helpers.append("full weekend sleep") }
            if let nn = floorBpm, nn < 50.0 {
                helpers.append(String(format: "a calm %.1f bpm sleeping floor", nn))
            }
            if helpers.isEmpty {
                return "Clean green flow left to right—steady overnight recovery has you rested and ready today."
            }
            let prefix = isPeakRested ? "Peak Rested chain: " : "Steady green chain: "
            return "\(prefix)\(helpers.joined(separator: " + ")) lined up to keep you squarely inside your recovery circle."
        }

        var chain: [String] = []
        if travelActive { chain.append("flying west home") }
        if coolingSlowed { chain.append("slower 3h cooling") }
        if bigBikeActive { chain.append("a big bike ride") }
        if hrvFrozeRigid { chain.append("frozen day-to-day HRV") }
        if bedtimeWired, let s = stress {
            chain.append(String(format: "wired bedtime (%.0f stress)", s))
        }
        if remCutShort { chain.append("cut-off late REM") }

        let anchorTail = hadBaySwim7d ? " (your recent Bay swim is helping buffer the clock)." : "."
        if chain.isEmpty {
            return "Elevated strain stacked up over the past few nights—take today easy and protect a calm bedtime tonight\(anchorTail)"
        }
        return "How today built up: \(chain.joined(separator: " → "))\(anchorTail)"
    }

    private static func buildSimulateCoachSummary(
        request: CounterfactualRequest,
        response cf: CounterfactualResponse,
        isStressTest: Bool,
        isInside: Bool,
        isRecovering: Bool
    ) -> String {
        var picks: [String] = []
        if isStressTest {
            if request.onsetStress >= 38.0 { picks.append(String(format: "wired bedtime (%.0f stress)", request.onsetStress)) }
            if request.sleepDurationHr < 6.0 { picks.append(String(format: "short %.0fh sleep", request.sleepDurationHr)) }
            if request.cyclingTrimp >= 180.0 { picks.append(String(format: "a %.0f-load ride", request.cyclingTrimp)) }
            if request.morningBaySwim { picks.append("morning Bay swim") }
            if request.dimLights10PM { picks.append("dim 10 PM lights") }
        } else {
            if request.onsetStress < 30.0 { picks.append(String(format: "calm wind-down (%.0f stress)", request.onsetStress)) }
            if request.sleepDurationHr >= 7.5 { picks.append(String(format: "%.1fh full sleep", request.sleepDurationHr)) }
            if request.dimLights10PM { picks.append("dim 10 PM lights") }
            if request.morningBaySwim { picks.append("morning Bay swim") }
            if request.cyclingTrimp < 130.0 && request.baseCyclingTrimp >= 140.0 { picks.append("easy ride cap") }
            if request.protectWeekendWake { picks.append("steady weekend wake") }
        }

        let riskPct = cf.pStrain3d * 100.0
        let dpp = cf.deltaPStrain3dPp
        let floorStr = String(format: "%.1f bpm", cf.predictedNnHrBpm)

        if picks.isEmpty {
            if isStressTest {
                return String(format: "Holding your current groove keeps sleeping HR near %@ (%.0f%% crash risk). Test a big ride or late night above to see what breaks your streak.", floorStr, riskPct)
            }
            return String(format: "Unchanged, tonight tracks near %@ with %.0f%% crash risk. Toggle any habit above to see which moves pull you back inside the circle.", floorStr, riskPct)
        }

        let leverPhrase = picks.joined(separator: " + ")
        if isInside {
            return "With \(leverPhrase): crash risk drops to \(Int(riskPct.rounded()))% (\(String(format: "%+.0f%%", dpp))) and sleeping heart rate settles at \(floorStr)—right back inside your circle."
        } else if isRecovering {
            return "With \(leverPhrase): moving in the right direction (\(Int(riskPct.rounded()))% risk, \(floorStr))—stack one more habit tonight to pull all the way back inside."
        } else {
            return "With \(leverPhrase): crash risk stays high at \(Int(riskPct.rounded()))% with sleeping heart rate near \(floorStr)—calm wind-down under 30 is the single fastest fix."
        }
    }

    // MARK: - Date Helpers

    private static func shiftIsoDate(_ iso: String, byDays delta: Int) -> String? {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let dt = cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
              let shifted = cal.date(byAdding: .day, value: delta, to: dt) else { return nil }
        let c = cal.dateComponents([.year, .month, .day], from: shifted)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    private static func isWeekendOrMonday(_ iso: String) -> Bool {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return false }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let dt = cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return false }
        let wd = cal.component(.weekday, from: dt) // 1=Sun, 2=Mon, 7=Sat
        return wd == 1 || wd == 2 || wd == 7
    }
}
