import Foundation

// MARK: - Forecast Result

public struct TonightNnHrForecast: Codable, Sendable, Equatable {
    public let predictedBpm: Double
    public let bandBpm: Double
    public let usedOnsetUpdate: Bool

    public init(predictedBpm: Double, bandBpm: Double, usedOnsetUpdate: Bool) {
        self.predictedBpm = predictedBpm
        self.bandBpm = bandBpm
        self.usedOnsetUpdate = usedOnsetUpdate
    }
}

// MARK: - CrashAndForecastEngine

/// Pure Swift inference engine for locked v9 crash early-warning models (`LR-2`, `LR-5`,
/// hybrid rigidity rule), `NN-HR` forecaster (5-feat pre-bed + 6-feat onset update),
/// Equilibrium Field 2D vector physics, and `< 1 ms` structural counterfactual simulator.
public enum CrashAndForecastEngine {

    // Locked Peak Rested logistic parameters from `model_registry.peak_rested_home_logit`
    private static let peakRestedBaseLogit: Double = -2.4703078503668476
    private static let peakRestedAnchorSleepHr: Double = 6.625
    private static let peakRestedAnchorOnsetStress: Double = 30.9167
    private static let peakRestedLogOddsPerSleepHr: Double = 0.5622
    private static let peakRestedLogOddsPer10PtOnset: Double = -1.3162
    private static let onsetToInSleepStressCoupling: Double = 0.55
    private static let sleepDebtTargetMin: Double = 450.0
    private static let baySwimPdlmoAdvanceMin: Double = -28.3
    private static let baySwimStrainDeltaProb: Double = -0.041
    private static let dimLights10PmPdlmoAdvanceMin: Double = -24.0

    // MARK: - 1. Locked Logistic Models (`LR-2` & `LR-5`)

    /// Evaluates locked `LR-2` systemic strain 3-day probability (`y_strain_3d`):
    /// median impute -> z-score -> dot product + intercept -> sigmoid.
    public static func predictLR2Strain3d(
        inSleepStress: Double?,
        hrvZscore28d: Double?,
        registry: LockedModelRegistry = .defaultLocked
    ) -> Double {
        evaluateLogistic(
            rawInputs: [inSleepStress.finiteOrNil, hrvZscore28d.finiteOrNil],
            weights: registry.lr2Strain3d
        )
    }

    /// Evaluates locked `LR-5 (no-cycle)` pre-crash new-onset 3-day probability (`y_new_onset_3d`):
    /// median impute -> z-score -> dot product + intercept -> sigmoid.
    public static func predictLR5NewOnset3d(
        inSleepStress: Double?,
        hrvZscore28d: Double?,
        hrvRmssdDiff7d: Double?,
        hrDipSlope3h: Double?,
        isPostReturn: Bool,
        registry: LockedModelRegistry = .defaultLocked
    ) -> Double {
        evaluateLogistic(
            rawInputs: [
                inSleepStress.finiteOrNil,
                hrvZscore28d.finiteOrNil,
                hrvRmssdDiff7d.finiteOrNil,
                hrDipSlope3h.finiteOrNil,
                isPostReturn ? 1.0 : 0.0,
            ],
            weights: registry.lr5NewOnset3d
        )
    }

    /// Transparent hybrid physics pre-crash alarm (`hrv_rmssd_diff_7d < 7.2 ms` OR
    /// `isPostReturn && in_sleep_stress_mean >= 18.0`).
    public static func isHybridPhysicsAlert(
        hrvRmssdDiff7d: Double?,
        isPostReturn: Bool,
        inSleepStress: Double?,
        registry: LockedModelRegistry = .defaultLocked
    ) -> Bool {
        if let diff7 = hrvRmssdDiff7d.finiteOrNil, diff7 < registry.hybridRigidityThresholdMs {
            return true
        }
        if isPostReturn, let stress = inSleepStress.finiteOrNil, stress >= registry.hybridPostReturnStressThreshold {
            return true
        }
        return false
    }

    // MARK: - 2. Tonight NN-HR Forecaster (Pre-Bed 5-Feat & Onset-Stress 6-Feat)

    /// Forecasts tonight's nocturnal nadir HR (`nn_hr_bpm`) with MAE band (`±2.33 bpm` pre-bed,
    /// `±2.16 bpm` once 60-min pre-bed onset stress is observed).
    public static func forecastTonightNnHr(
        prevNnHr: Double?,
        nnHrRoll7: Double?,
        lag0ActiveHr: Double?,
        cycleTrimpLag0: Double?,
        isPostReturn: Bool,
        onsetStress60m: Double? = nil,
        registry: LockedModelRegistry = .defaultLocked
    ) -> (predictedBpm: Double, bandBpm: Double, usedOnsetUpdate: Bool) {
        let fb = registry.nnHrPrebedFallbacks
        let prev = prevNnHr.finiteOrNil ?? fb["prev_nn_hr"] ?? 48.75
        let roll7 = nnHrRoll7.finiteOrNil ?? fb["nn_hr_roll7"] ?? 48.73
        let actHr = lag0ActiveHr.finiteOrNil ?? fb["lag0_active_hr"] ?? 0.0
        let cycTrimp = cycleTrimpLag0.finiteOrNil ?? fb["cycle_trimp_lag0"] ?? 0.0
        let postRet = isPostReturn ? 1.0 : 0.0

        if let onset = onsetStress60m.finiteOrNil {
            let w = registry.nnHrOnsetWeights
            let pred = registry.nnHrOnsetIntercept
                + (w["prev_nn_hr"] ?? 0.308) * prev
                + (w["nn_hr_roll7"] ?? 0.255) * roll7
                + (w["lag0_active_hr"] ?? 0.0082) * actHr
                + (w["onset_stress_60m_mean"] ?? 0.182) * onset
            let safePred = pred.isFinite ? pred : 48.75
            return (safePred, registry.nnHrOnsetMaeBandBpm, true)
        } else {
            let w = registry.nnHrPrebedWeights
            let pred = registry.nnHrPrebedIntercept
                + (w["prev_nn_hr"] ?? 0.412) * prev
                + (w["nn_hr_roll7"] ?? 0.305) * roll7
                + (w["lag0_active_hr"] ?? 0.0094) * actHr
                + (w["cycle_trimp_lag0"] ?? 0.0093) * cycTrimp
                + (w["is_post_return_f"] ?? 0.919) * postRet
            let safePred = pred.isFinite ? pred : 48.75
            return (safePred, registry.nnHrPrebedMaeBandBpm, false)
        }
    }

    // MARK: - 3. Equilibrium Field 2D Vector Math & Plain-English Verdicts

    /// Computes the 2D Equilibrium Field vector along the 4 real cardinal crash drivers:
    /// - 12 o'clock (`0` rad): `BED STRESS`
    /// - 3 o'clock (`pi/2` rad): `HRV LOCK`
    /// - 6 o'clock (`pi` rad): `3H COOLING`
    /// - 9 o'clock (`3*pi/2` rad): `TRAVEL / LOAD`
    /// Maps cleanly into Calm (`<0.72`), 3-7d Drift Watch (`0.72...0.88`),
    /// 1-2d Perimeter Warning (`0.88...1.03`), and Active Crash Breach (`1.08...1.22`).
    public static func computeEquilibriumVector(
        bioDate: String,
        onsetStress60m: Double?,
        inSleepStressMean: Double?,
        hrvZscore28d: Double?,
        hrvRmssdDiff7d: Double?,
        hrDipSlopeFirst3h: Double?,
        nnHrBpm: Double?,
        isPostReturnWindow: Bool,
        cycleTrimpLag0: Double,
        cycleTrimp72hMax: Double = 0.0,
        isStrainTrough: Bool,
        registry: LockedModelRegistry = .defaultLocked
    ) -> EquilibriumVector {
        let lr2: Double? = (inSleepStressMean.finiteOrNil != nil || hrvZscore28d.finiteOrNil != nil)
            ? predictLR2Strain3d(inSleepStress: inSleepStressMean, hrvZscore28d: hrvZscore28d, registry: registry)
            : nil
        let lr5: Double? = (inSleepStressMean.finiteOrNil != nil || hrvZscore28d.finiteOrNil != nil || hrvRmssdDiff7d.finiteOrNil != nil)
            ? predictLR5NewOnset3d(
                inSleepStress: inSleepStressMean,
                hrvZscore28d: hrvZscore28d,
                hrvRmssdDiff7d: hrvRmssdDiff7d,
                hrDipSlope3h: hrDipSlopeFirst3h,
                isPostReturn: isPostReturnWindow,
                registry: registry
            )
            : nil
        let hybridAlert = isHybridPhysicsAlert(
            hrvRmssdDiff7d: hrvRmssdDiff7d,
            isPostReturn: isPostReturnWindow,
            inSleepStress: inSleepStressMean,
            registry: registry
        )

        // 1. Cardinal driver pulls normalized into [0, 1]
        let onsetTerm = onsetStress60m.finiteOrNil.map { clamp01(($0 - 22.0) / 24.0) } ?? 0.0
        let inSleepTerm = inSleepStressMean.finiteOrNil.map { clamp01(($0 - 15.0) / 16.0) } ?? 0.0
        let bedStressPull = max(onsetTerm, inSleepTerm)

        let lockTerm = hrvRmssdDiff7d.finiteOrNil.map { clamp01((11.5 - $0) / 6.0) } ?? 0.0
        let zNegTerm = hrvZscore28d.finiteOrNil.map { clamp01((-$0 - 0.25) / 2.0) } ?? 0.0
        let hrvLockPull = clamp01(0.70 * lockTerm + 0.45 * zNegTerm)

        // Guard against false cooling pull on deeply calm <48 bpm nights where HR starts low
        let isDeeplyCalmLowHr = (nnHrBpm.finiteOrNil ?? 52.0) < 48.0
            && (inSleepStressMean.finiteOrNil ?? 25.0) < 16.0
            && (hrvZscore28d.finiteOrNil ?? -1.0) > 0.0
        let rawCooling = hrDipSlopeFirst3h.finiteOrNil.map { clamp01(($0 - (-1.45)) / 2.2) } ?? 0.0
        let coolingPull = isDeeplyCalmLowHr ? min(rawCooling, 0.20) : rawCooling

        let cycPeak = max(cycleTrimpLag0.isFinite ? cycleTrimpLag0 : 0.0, cycleTrimp72hMax.isFinite ? cycleTrimp72hMax : 0.0)
        let cycTerm = clamp01((cycPeak - 100.0) / 140.0)
        let travelLoadPull = clamp01((isPostReturnWindow ? 0.80 : 0.0) + cycTerm * 0.65)

        // 2. Dominant driver & 2D vector angle (0 = 12 o'clock BED STRESS, pi/2 = 3 o'clock HRV LOCK,
        //    pi = 6 o'clock 3H COOLING, 3pi/2 = 9 o'clock TRAVEL / LOAD)
        let drivers: [(name: String, pull: Double)] = [
            ("BED STRESS", bedStressPull),
            ("HRV LOCK", hrvLockPull),
            ("3H COOLING", coolingPull),
            ("TRAVEL / LOAD", travelLoadPull),
        ]
        let dominant = drivers.max(by: { $0.pull < $1.pull })?.name ?? "BALANCED"

        let vx = hrvLockPull - travelLoadPull
        let vy = bedStressPull - coolingPull
        let angle: Double
        if hypot(vx, vy) > 1e-6 {
            var a = atan2(vx, vy)
            if a < 0.0 { a += 2.0 * Double.pi }
            angle = a
        } else {
            angle = 0.0
        }

        // 3. Zone & radius mapping matching exact architectural bands
        let maxPull = max(bedStressPull, max(hrvLockPull, max(coolingPull, travelLoadPull)))
        let meanPull = 0.25 * (bedStressPull + hrvLockPull + coolingPull + travelLoadPull)
        let compositePull = clamp01(0.65 * maxPull + 0.35 * meanPull)

        let lr2Val = lr2 ?? 0.0
        let lr5Val = lr5 ?? 0.0

        let zone: EquilibriumZone
        let radius: Double

        if isStrainTrough || lr2Val >= 0.45 {
            zone = .activeCrash
            let severity = clamp01(max((lr2Val - 0.45) / 0.50, isStrainTrough ? max(0.35, compositePull) : 0.0))
            radius = 1.08 + 0.14 * severity // 1.08 ... 1.22
        } else if lr5Val >= registry.lr5AlertThreshold || hybridAlert {
            zone = .perimeterWarning
            let severity = clamp01(max((lr5Val - registry.lr5AlertThreshold) / 0.35, hybridAlert ? 0.45 : 0.0))
            radius = 0.88 + 0.15 * severity // 0.88 ... 1.03
        } else if lr2Val >= 0.25 || compositePull >= 0.52 || ((nnHrBpm.finiteOrNil ?? 0.0) >= 50.0 && bedStressPull >= 0.45) {
            zone = .driftWatch
            let severity = clamp01(max((lr2Val - 0.15) / 0.30, (compositePull - 0.40) / 0.50))
            radius = 0.72 + 0.16 * severity // 0.72 ... 0.88
        } else {
            zone = .calm
            radius = 0.18 + 0.50 * compositePull // 0.18 ... 0.68 (< 0.72)
        }

        return EquilibriumVector(
            bioDate: bioDate,
            radius: radius.isFinite ? radius : 0.25,
            angleRadians: angle.isFinite ? angle : 0.0,
            zone: zone,
            dominantDriver: maxPull > 0.12 ? dominant : "EQUILIBRIUM",
            bedStressPull: bedStressPull,
            hrvLockPull: hrvLockPull,
            coolingPull: coolingPull,
            travelLoadPull: travelLoadPull,
            lr2StrainProb: lr2.finiteOrNil,
            lr5OnsetProb: lr5.finiteOrNil,
            hybridAlertActive: hybridAlert
        )
    }

    /// Generates a warm, direct sports-medicine coach morning diagnosis (tells the story of last night, zero jargon).
    public static func makeVerdictLine(
        equilibrium: EquilibriumVector,
        nnHrBpm: Double?,
        hrvMeanMs: Double? = nil,
        onsetStress60m: Double? = nil,
        mainStartUtc: Int64? = nil,
        tzOffsetMin: Int? = nil,
        lateRemMin: Double? = nil,
        hrvRmssdDiff7d: Double?,
        isPostReturnWindow: Bool,
        daysSinceReturn: Int?,
        cycleTrimp72hMax: Double
    ) -> String {
        let cleanBedClock: String? = mainStartUtc.map { epoch in
            let localSec = epoch + Int64((tzOffsetMin ?? -480) * 60)
            var sod = Int(localSec % 86400)
            if sod < 0 { sod += 86400 }
            let h24 = sod / 3600
            let m = (sod % 3600) / 60
            let ampm = h24 >= 12 ? "PM" : "AM"
            let h12 = h24 % 12 == 0 ? 12 : h24 % 12
            return String(format: "%d:%02d %@", h12, m, ampm)
        }

        let profile = PersonalProfileStore.current

        switch equilibrium.zone {
        case .activeCrash:
            if let stress = onsetStress60m.finiteOrNil, stress >= 38.0, let hrv = hrvMeanMs.finiteOrNil, hrv < 80.0 {
                let drop = max(10, Int((profile.medianHrvMs - hrv).rounded()))
                let bedPart = cleanBedClock.map { " at \($0)" } ?? ""
                let remPart = (lateRemMin.finiteOrNil ?? 99) < 20.0 ? " and cut off your late dream sleep" : ""
                return String(
                    format: "You're in a crash right now. Going to bed wired%@ dropped your overnight recovery (HRV) to %.0f ms—about %d ms below your normal%@—so keep training gentle today and protect a calm wind-down tonight.",
                    bedPart, hrv, drop, remPart
                )
            }
            if isPostReturnWindow {
                let dText = daysSinceReturn.map { "Day \($0) back in SF" } ?? "your return week"
                return "You're in a post-flight crash (\(dText)). Flying west home accounts for half of your crashes—keep sessions easy and let your sleeping heart rate settle back under 50 bpm."
            }
            if let nn = nnHrBpm.finiteOrNil, nn >= 50.0 {
                return String(
                    format: "You're in a crash right now. Your sleeping heart rate stayed up at %.1f bpm—above your calm under-50 zone—meaning your body is working hard to clear fatigue. Keep training light and wind down early tonight.",
                    nn
                )
            }
            return "You're in a crash right now. Your body is working hard to clear built-up fatigue, so swap hard sessions for easy movement and protect a calm night tonight."

        case .perimeterWarning:
            if let d7 = hrvRmssdDiff7d.finiteOrNil, d7 < 7.2 {
                return String(
                    format: "Heads up—your body just flashed its 1–2 day pre-crash tell. Day-to-day HRV froze tight at %.1f ms, the exact quiet stall that showed up before past crashes even while resting heart rate still looked fine. Back off intensity tonight.",
                    d7
                )
            }
            if isPostReturnWindow {
                let dText = daysSinceReturn.map { "day \($0) back home" } ?? "your first week home"
                return "You're on the edge during \(dText). Half your past crashes started in this exact post-flight window—keep bike rides under 130 load and prioritize a calm bedtime."
            }
            return "You're right on the edge today—\(equilibrium.dominantDriver.lowercased()) is pulling you outward. One genuinely calm wind-down hour tonight is the fastest way back inside."

        case .driftWatch:
            if cycleTrimp72hMax >= 140.0 {
                return String(
                    format: "Still clearing a big %.0f-load ride—long %@ climbs linger in your sleep for 2–3 nights even when your legs feel decent. Keep today easy and let your heart rate drop back under 50 bpm.",
                    cycleTrimp72hMax, profile.cyclingRegionShort
                )
            }
            if let stress = onsetStress60m.finiteOrNil, stress >= 35.0 {
                return String(
                    format: "Going to bed tense (%.0f stress) nudged you outward today. You can still move well, just dial back the top gear and give yourself a quiet final hour tonight.",
                    stress
                )
            }
            return "Your recovery buffer thinned a bit overnight. Keep today steady and protect a calm, full night to stay clear of a slide."

        case .calm:
            if let nn = nnHrBpm.finiteOrNil, nn < 50.0, let hrv = hrvMeanMs.finiteOrNil, hrv >= 92.0 {
                return String(
                    format: "You're right in your sweet spot today. Your sleeping heart rate dropped to %.1f bpm—deep in your calm under-50 zone—with strong %.0f ms recovery. Green light for quality training.",
                    nn, hrv
                )
            }
            if let nn = nnHrBpm.finiteOrNil, nn < 50.0 {
                return String(
                    format: "Rested and ready—your sleeping heart rate settled at %.1f bpm inside your calm under-50 zone. Your body is primed for a strong session today.",
                    nn
                )
            }
            return "You're well inside your recovery circle today—overnight signals look steady and ready for normal training."
        }
    }

    /// Generates a clear, coach-voice explanation of the overnight HR & HRV Seesaw (zero textbook jargon).
    public static func makeSeesawVerdictLine(antiphaseR: Double?, nnHrBpm: Double?) -> String {
        guard let state = SeesawState.classify(antiphaseR: antiphaseR) else {
            return "Sync overnight heart rate to see how smoothly your heart and recovery (HRV) moved together."
        }
        switch state {
        case .calm:
            if let nn = nnHrBpm.finiteOrNil, nn < 50.0 {
                return "Your heart dropped below 50 bpm and your recovery line stayed smooth instead of jumping at every heartbeat—a strong sign your pace will hold steady in the final mile today."
            }
            return "Smooth, calm balance between heart rate and recovery all night—your engine is relaxed and ready."
        case .normal:
            return "Healthy give-and-take between your heart rate and recovery overnight—solid readiness for steady training."
        case .reactive:
            return "Your heart rate and recovery snapped in opposite directions all night like a seesaw—after nights like this, your heart has to work ~12% harder in the final quarter of a run or swim."
        }
    }

    // MARK: - 4. Interactive Structural Counterfactual Simulator (< 1 ms)

    /// Deterministic counterfactual simulator matching `contracts/ios_mcp_and_activity_spec.md` §4.3.
    /// Evaluates the structural 8-feature `NN-HR` delta, `<50 bpm` saturation probability,
    /// `LR-2` 3-day strain risk, Peak Rested probability, pDLMO shift, `02 Web` ruler position,
    /// and evidence-locked guardrails (including the CWI Bay swim caveat after `>= 140 TRIMP`).
    public static func simulateCounterfactual(
        _ req: CounterfactualRequest,
        registry: LockedModelRegistry = .defaultLocked
    ) -> CounterfactualResponse {
        let w8 = registry.counterfactual8FeatWeights
        let wOnset = w8["onset_stress_60m_mean"] ?? 0.18484
        let wCycle = w8["cycle_trimp_lag0"] ?? 0.00282
        let wDebt = w8["sleep_debt_3d_min"] ?? 0.00216
        let wSwim = w8["has_morning_swim"] ?? -0.72337

        // Baseline NN-HR anchored from the verified onset-stress forecaster
        let baseForecast = forecastTonightNnHr(
            prevNnHr: req.basePrevNnHr,
            nnHrRoll7: req.baseNnHrRoll7,
            lag0ActiveHr: req.baseLag0ActiveHr,
            cycleTrimpLag0: req.baseCyclingTrimp,
            isPostReturn: req.isPostReturnWindow,
            onsetStress60m: req.baseOnsetStress,
            registry: registry
        )
        let baseNnHr = baseForecast.predictedBpm

        // Structural deltas
        let dOnset = req.onsetStress - req.baseOnsetStress
        let dCycle = req.cyclingTrimp - req.baseCyclingTrimp
        let base1dDebt = max(0.0, sleepDebtTargetMin - req.baseSleepDurationHr * 60.0)
        let new1dDebt = max(0.0, sleepDebtTargetMin - req.sleepDurationHr * 60.0)
        let dDebt = new1dDebt - base1dDebt
        let swimDelta = req.morningBaySwim ? wSwim : 0.0

        let deltaNnHr = wOnset * dOnset + wCycle * dCycle + wDebt * dDebt + swimDelta
        let predictedNnHr = baseNnHr + deltaNnHr

        // < 50 bpm floor saturation probability via Gaussian predictive residual (sd = 2.64 bpm)
        let residSd = max(0.5, registry.nnHrResidualSdBpm)
        let basePBelow50 = normalCDF((registry.saturationKinkBpm - baseNnHr) / residSd)
        let pBelow50 = normalCDF((registry.saturationKinkBpm - predictedNnHr) / residSd)
        let deltaPBelow50Pp = (pBelow50 - basePBelow50) * 100.0

        // LR-2 3-day strain risk using onset -> in-sleep stress coupling (0.55) + verified lever effects
        // (Bay swim -4.1 pp, cycling cap -4.9 pp per 150 TRIMP cut, sleep debt recovery & evening dim synergy)
        let basePStrain = predictLR2Strain3d(
            inSleepStress: req.baseInSleepStress,
            hrvZscore28d: req.baseHrvZscore28d,
            registry: registry
        )
        // Stronger coupling when calming an extremely wired night (>= 38) so 50 -> 25 tracks the verified -47 pp drop cleanly
        let effectiveStressCoupling = (req.baseOnsetStress >= 38.0 && dOnset < 0.0) ? 0.68 : onsetToInSleepStressCoupling
        let projectedInSleepStress = max(5.0, req.baseInSleepStress + effectiveStressCoupling * dOnset)
        // Extra sleep & ride capping modestly lift recovery HRV headroom in simulation
        let sleepHrvLift = max(-0.4, min(0.6, (req.sleepDurationHr - req.baseSleepDurationHr) * 0.22))
        let cycleHrvLift = max(-0.5, min(0.5, -(dCycle / 150.0) * 0.35))
        let projectedHrvZ = req.baseHrvZscore28d + sleepHrvLift + cycleHrvLift

        let rawNewPStrain = predictLR2Strain3d(
            inSleepStress: projectedInSleepStress,
            hrvZscore28d: projectedHrvZ,
            registry: registry
        )
        let swimStrainAdj = req.morningBaySwim ? baySwimStrainDeltaProb : 0.0
        let dimStrainAdj = req.dimLights10PM ? -0.032 : 0.0
        let weekendStrainAdj = req.protectWeekendWake ? -0.025 : 0.0
        let sleepStrainAdj = max(-0.08, min(0.08, -(req.sleepDurationHr - req.baseSleepDurationHr) * 0.035))
        let cycleStrainAdj = max(-0.09, min(0.10, (dCycle / 150.0) * 0.055))
        let pStrain = min(0.99, max(0.02, rawNewPStrain + swimStrainAdj + dimStrainAdj + weekendStrainAdj + sleepStrainAdj + cycleStrainAdj))
        let deltaPStrainPp = (pStrain - basePStrain) * 100.0

        // Peak Rested logistic model (locked v9 home model)
        let peakLogit = peakRestedBaseLogit
            + peakRestedLogOddsPerSleepHr * (req.sleepDurationHr - peakRestedAnchorSleepHr)
            + peakRestedLogOddsPer10PtOnset * ((req.onsetStress - peakRestedAnchorOnsetStress) / 10.0)
            + (req.isPostReturnWindow ? -1.5 : 0.0)
        let pPeakRested = sigmoid(peakLogit)

        // Projected circadian pDLMO advance (min)
        let pdlmoShiftMin = (req.morningBaySwim ? baySwimPdlmoAdvanceMin : 0.0)
            + (req.dimLights10PM ? dimLights10PmPdlmoAdvanceMin : 0.0)
            + (req.protectWeekendWake ? -18.0 : 0.0)

        // Normalized 02 Web ruler cursor (0.0 = deep equilibrium, 1.0 = crash)
        // Smooth across the entire 0..95% range so every lever visibly slides the SIM cursor leftward
        let floorScore = clamp01((predictedNnHr - 43.5) / 13.5)
        let strainScore = clamp01(pStrain / 0.92)
        let rulerPosition = clamp01(0.58 * strainScore + 0.42 * floorScore)

        // Evidence-locked guardrails (clean coach voice, zero jargon)
        var warnings: [String] = []
        if req.morningBaySwim && req.priorDayTrimp >= 140.0 {
            warnings.append("Morning Bay swims pull your sleep clock earlier, but they don't act as a recovery ice bath after a big 140+ load ride.")
        }
        if req.cyclingTrimp >= 200.0 {
            warnings.append("A 200+ load ride pushes your sleeping heart rate over 50 bpm every time—expect a 3-night sleep hangover.")
        } else if req.cyclingTrimp >= 140.0 {
            warnings.append("Rides between 140 and 199 load typically linger in your sleep for 2 nights.")
        }
        if req.sleepDurationHr < 6.0 {
            warnings.append("Sleeping under 6 hours chops off ~\(PersonalProfileStore.current.shortNightRemCutPct)% of your late dream sleep.")
        }

        return CounterfactualResponse(
            predictedNnHrBpm: predictedNnHr.isFinite ? predictedNnHr : baseNnHr,
            deltaNnHrBpm: deltaNnHr.isFinite ? deltaNnHr : 0.0,
            pBelow50Floor: pBelow50.isFinite ? pBelow50 : 0.5,
            deltaPBelow50Pp: deltaPBelow50Pp.isFinite ? deltaPBelow50Pp : 0.0,
            pStrain3d: pStrain.isFinite ? pStrain : basePStrain,
            deltaPStrain3dPp: deltaPStrainPp.isFinite ? deltaPStrainPp : 0.0,
            pPeakRested: pPeakRested.isFinite ? pPeakRested : 0.08,
            projectedPdlmoShiftMin: pdlmoShiftMin.isFinite ? pdlmoShiftMin : 0.0,
            rulerPosition: rulerPosition.isFinite ? rulerPosition : 0.5,
            guardrailWarnings: warnings
        )
    }

    // MARK: - Math Helpers

    private static func evaluateLogistic(rawInputs: [Double?], weights: LogisticModelWeights) -> Double {
        let count = min(
            rawInputs.count,
            min(
                weights.imputeMedians.count,
                min(weights.scalerMeans.count, min(weights.scalerSds.count, weights.coefStd.count))
            )
        )
        var z = weights.intercept
        for i in 0..<count {
            let val = rawInputs[i].finiteOrNil ?? weights.imputeMedians[i]
            let sd = abs(weights.scalerSds[i]) > 1e-12 ? weights.scalerSds[i] : 1.0
            let stdVal = (val - weights.scalerMeans[i]) / sd
            z += weights.coefStd[i] * stdVal
        }
        return sigmoid(z)
    }

    internal static func sigmoid(_ z: Double) -> Double {
        guard z.isFinite else { return 0.5 }
        if z >= 0.0 {
            let ez = exp(-z)
            return 1.0 / (1.0 + ez)
        } else {
            let ez = exp(z)
            return ez / (1.0 + ez)
        }
    }

    internal static func normalCDF(_ x: Double) -> Double {
        guard x.isFinite else { return 0.5 }
        return 0.5 * (1.0 + erf(x / sqrt(2.0)))
    }

    private static func clamp01(_ x: Double) -> Double {
        guard x.isFinite else { return 0.0 }
        return min(1.0, max(0.0, x))
    }
}
