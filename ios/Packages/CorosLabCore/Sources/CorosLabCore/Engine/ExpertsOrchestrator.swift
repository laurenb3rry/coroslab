import Foundation

// MARK: - 5-Expert + Inter-Expert Council Orchestrator (Section 2.4, 2.6, 5 & 6)

/// Evaluates all 5 trained ML experts (`sleep`, `running`, `swimming`, `cycling`, `athlete_twin`),
/// runs the 5-Tier Inter-Expert Conference Arbitration Protocol, integrates Sports Doctor findings,
/// and manages idempotent on-device continual learning (`RLS`, `EWMA`, `Bayesian Beta-Binomial`).
public enum ExpertsOrchestrator: Sendable {

    private static let metersPerMile: Double = 1609.344
    private static let yardsPerMeter: Double = 1.0936133
    private static let feetPerMeter: Double = 3.2808399

    // MARK: - 1. Canonical Feature Extractors (Section 2.4 Verbatim)

    public static func extractSleepFeatures(
        night: DailyNightRow,
        allNights: [DailyNightRow]
    ) -> [String: Double] {
        var f: [String: Double] = [:]
        if let v = night.nnHrBpm.finiteOrNil { f["nn_hr_bpm"] = v }

        // Causal 7-day rolling mean of prior worn nights' nn_hr_bpm
        let priorNns = allNights
            .filter { $0.bioDate < night.bioDate && $0.hasMainSleep }
            .suffix(7)
            .compactMap(\.nnHrBpm)
        if !priorNns.isEmpty {
            f["nn_hr_roll7_bpm"] = priorNns.reduce(0.0, +) / Double(priorNns.count)
        } else if let v = night.nnHrBpm.finiteOrNil {
            f["nn_hr_roll7_bpm"] = v
        }

        if let v = night.inSleepHrvMean.finiteOrNil { f["hrv_mean_ms"] = v }
        if let v = night.hrvZscore28d.finiteOrNil { f["hrv_zscore_28d"] = v }
        if let v = night.hrvRmssdDiff7d.finiteOrNil { f["hrv_rmssd_diff_7d"] = v }
        if let v = night.hrDipSlopeFirst3h.finiteOrNil { f["hr_dip_slope_first_3h"] = v }
        if let v = night.hrHrvAntiphaseR.finiteOrNil { f["hr_hrv_antiphase_r"] = v }
        if let v = night.lemursNadirBinPct.finiteOrNil { f["lemurs_nadir_bin_pct"] = v }
        if let v = night.onsetStress60mMean.finiteOrNil { f["onset_stress_60m_mean"] = v }
        if let v = night.inSleepStressMean.finiteOrNil { f["in_sleep_stress_mean"] = v }
        if let v = night.mainSleepAsleepMin.finiteOrNil { f["asleep_min"] = v }
        if let v = night.deepMin.finiteOrNil { f["deep_min"] = v }
        if let v = night.remMin.finiteOrNil { f["rem_min"] = v }
        if let v = night.lateC3C5RemMin.finiteOrNil { f["late_c3_c5_rem_min"] = v }
        if let v = night.sleepDebt3dMin.finiteOrNil { f["sleep_debt_3d_min"] = v }
        if let v = night.markovEntropyRate.finiteOrNil { f["markov_entropy_rate"] = v }
        if let v = night.sri7dMain.finiteOrNil { f["sri_7d_main"] = v }
        if let v = night.absMistimingHr.finiteOrNil { f["abs_mistiming_hr"] = v }
        f["is_travel_away"] = night.isTravelAway ? 1.0 : 0.0
        f["is_post_return_window"] = night.isPostReturnWindow ? 1.0 : 0.0
        f["cycle_trimp_lag0"] = night.cycleTrimpLag0.finiteOrNil ?? 0.0
        f["cycle_trimp_3d"] = night.cycleTrimp3d.finiteOrNil ?? 0.0
        f["has_morning_swim"] = night.lag0HasOpenWaterSwim ? 1.0 : 0.0
        f["lag0_active_hr"] = night.lag0TrimmedActiveHr.finiteOrNil ?? 0.0
        return f
    }

    public static func extractSleepFeatures(
        snapshot: DailyStateSnapshot,
        nightRow: DailyNightRow?,
        allNights: [DailyNightRow]
    ) -> [String: Double] {
        if let row = nightRow {
            return extractSleepFeatures(night: row, allNights: allNights)
        }
        var f: [String: Double] = [:]
        if let v = snapshot.nnHrBpm.finiteOrNil { f["nn_hr_bpm"] = v }
        let priorNns = allNights
            .filter { $0.bioDate < snapshot.bioDate && $0.hasMainSleep }
            .suffix(7)
            .compactMap(\.nnHrBpm)
        if !priorNns.isEmpty {
            f["nn_hr_roll7_bpm"] = priorNns.reduce(0.0, +) / Double(priorNns.count)
        }
        if let v = snapshot.hrvMeanMs.finiteOrNil { f["hrv_mean_ms"] = v }
        if let v = snapshot.hrvZscore28d.finiteOrNil { f["hrv_zscore_28d"] = v }
        if let v = snapshot.hrvRmssdDiff7d.finiteOrNil { f["hrv_rmssd_diff_7d"] = v }
        if let v = snapshot.hrDipSlopeFirst3h.finiteOrNil { f["hr_dip_slope_first_3h"] = v }
        if let v = snapshot.hrHrvAntiphaseR.finiteOrNil { f["hr_hrv_antiphase_r"] = v }
        if let v = snapshot.lemursNadirBinPct.finiteOrNil { f["lemurs_nadir_bin_pct"] = v }
        if let v = snapshot.onsetStress60mMean.finiteOrNil { f["onset_stress_60m_mean"] = v }
        if let v = snapshot.inSleepStressMean.finiteOrNil { f["in_sleep_stress_mean"] = v }
        if let v = snapshot.asleepMin.finiteOrNil { f["asleep_min"] = v }
        if let v = snapshot.deepMin.finiteOrNil { f["deep_min"] = v }
        if let v = snapshot.remMin.finiteOrNil { f["rem_min"] = v }
        if let v = snapshot.lateC3C5RemMin.finiteOrNil { f["late_c3_c5_rem_min"] = v }
        if let v = snapshot.sleepDebt3dMin.finiteOrNil { f["sleep_debt_3d_min"] = v }
        if let v = snapshot.markovEntropyRate.finiteOrNil { f["markov_entropy_rate"] = v }
        if let v = snapshot.absMistimingHr.finiteOrNil { f["abs_mistiming_hr"] = v }
        f["is_travel_away"] = snapshot.isTravelAway ? 1.0 : 0.0
        f["is_post_return_window"] = snapshot.isPostReturnWindow ? 1.0 : 0.0
        f["cycle_trimp_lag0"] = snapshot.cycleTrimpLag0
        f["cycle_trimp_3d"] = snapshot.cycleTrimp72hMax
        return f
    }

    public static func extractRunningFeatures(
        workout: WorkoutSummaryRow,
        telemetry: Telemetry1HzSeries?,
        priorNight: PriorNightSleepJoin?,
        stopResult: RunningStopMicrostructureResult?
    ) -> [String: Double] {
        var f: [String: Double] = [:]
        let sub = SportSubType(rawValue: workout.subSport) ?? .roadRun

        if let distM = workout.distanceM.finiteOrNil { f["distance_mi"] = distM / metersPerMile }
        f["duration_min"] = workout.durationSec / 60.0
        if let v = workout.avgSpeedMps.finiteOrNil { f["avg_speed_mps"] = v }
        if let hr = workout.avgHrBpm.finiteOrNil {
            let clipped = min(200.0, max(40.0, hr))
            f["avg_hr_bpm"] = clipped
            f["pct_hrmax"] = workout.pctHrmax.finiteOrNil ?? (100.0 * clipped / LockedModelRegistry.defaultLocked.hrMaxBpm)
        } else if let pct = workout.pctHrmax.finiteOrNil {
            f["pct_hrmax"] = pct
        }
        if let v = workout.z1Z2Pct.finiteOrNil { f["z1_z2_pct"] = v }
        if let v = workout.z3Pct.finiteOrNil { f["z3_pct"] = v }
        if let v = workout.z4Z5Pct.finiteOrNil { f["z4_z5_pct"] = v }
        if let v = workout.trimpExp.finiteOrNil { f["trimp_exp"] = v }
        if let v = workout.totalAscentM.finiteOrNil { f["ascent_m"] = v }
        if let v = workout.totalDescentM.finiteOrNil { f["descent_m"] = v }

        // Biomechanics (gracefully absent on trail_run & sprint track!)
        let biomech: RunningBiomechanicsResult? = telemetry.map {
            ActivityAnalyticsEngine.computeRunningBiomechanics(telemetry: $0, subSport: sub)
        }
        if let gct = (workout.gctMeanMs ?? workout.avgStanceTimeMs ?? biomech?.gctMeanMs).finiteOrNil, gct >= 140.0 {
            f["gct_mean_ms"] = gct
        }
        if let gctDrift = (workout.gctDriftPct ?? workout.stanceTimeDriftPct ?? biomech?.gctDriftPct).finiteOrNil {
            f["gct_drift_pct"] = gctDrift
        }
        if let matchedDrift = biomech?.speedGradeMatchedGctDriftPct.finiteOrNil {
            f["gct_speed_adj_drift_pct"] = matchedDrift
        }
        if let cadSpm = (workout.cadenceSpmMean ?? biomech?.cadenceSpmMean ?? workout.avgCadence.map { $0 <= 120.0 ? $0 * 2.0 : $0 }).finiteOrNil {
            f["cadence_spm"] = cadSpm
        }
        if let cadDrift = (workout.cadenceDriftPct ?? biomech?.cadenceDriftPct).finiteOrNil {
            f["cadence_drift_pct"] = cadDrift
        }
        if let vo = (workout.avgVerticalOscMm ?? biomech?.verticalOscMeanMm).finiteOrNil, vo >= 30.0 {
            f["vertical_osc_mm"] = vo
        }
        if let vr = (workout.avgVerticalRatioPct ?? biomech?.verticalRatioMeanPct).finiteOrNil, vr > 0.0 {
            f["vertical_ratio_pct"] = vr
        }
        if let sl = (workout.avgStepLengthMm.map { $0 / 1000.0 } ?? biomech?.stepLenMMean).finiteOrNil, sl > 0.2 {
            f["step_len_m"] = sl
        }
        if let kv = (workout.kVertMorinMean ?? biomech?.kVertMorinMeanS2).finiteOrNil {
            f["k_vert_morin_mean"] = kv
        }
        if let kvDrift = (workout.kVertMorinDriftPct ?? biomech?.kVertMorinDriftPct).finiteOrNil {
            f["k_vert_morin_drift_pct"] = kvDrift
            f["k_vert_drift_pct"] = kvDrift
        }
        if let dec = (workout.aerobicDecouplingPct ?? stopResult?.withinBoutEfDriftPct).finiteOrNil {
            f["aerobic_decoupling_pct"] = dec
        }

        f["is_track_run"] = sub == .trackRun ? 1.0 : 0.0
        f["is_trail_run"] = sub == .trailRun ? 1.0 : 0.0

        if let stops = stopResult {
            f["short_stop_count_le30s"] = Double(stops.shortStopCount)
            f["long_break_count_gt30s"] = Double(stops.longBreakCount)
            f["total_stopped_sec"] = stops.totalStoppedSec
            f["pause_ratio_pct"] = stops.stoppedPctOfElapsed
            if let v = stops.firstStopElapsedMin.finiteOrNil { f["first_stop_elapsed_min"] = v }
            if let v = stops.meanHrr30Bpm.finiteOrNil { f["mean_hrr30_bpm"] = v }
            if let v = stops.meanPostStopGctDeltaMs.finiteOrNil { f["post_stop_gct_delta_ms"] = v }
            if let v = stops.meanPostStopEfDeltaPct.finiteOrNil { f["post_stop_ef_delta_pct"] = v }
            if let v = stops.withinBoutEfDriftPct.finiteOrNil { f["within_bout_ef_drift_pct"] = v }
        }

        if let pn = priorNight {
            if let v = pn.nnHrBpm.finiteOrNil { f["prior_nn_hr_bpm"] = v }
            if let v = pn.hrvZscore28d.finiteOrNil { f["prior_hrv_zscore_28d"] = v }
            if let v = pn.hrHrvAntiphaseR.finiteOrNil { f["prior_antiphase_r"] = v }
            if let v = pn.lemursNadirBinPct.finiteOrNil { f["prior_lemurs_nadir_pct"] = v }
            if let v = pn.sleepDebt3dMin.finiteOrNil { f["prior_sleep_debt_3d_min"] = v }
        }
        return f
    }

    public static func extractSwimmingFeatures(
        workout: WorkoutSummaryRow,
        telemetry: Telemetry1HzSeries?,
        priorNight: PriorNightSleepJoin?,
        allNights: [DailyNightRow]
    ) -> [String: Double] {
        var f: [String: Double] = [:]
        if let distM = workout.distanceM.finiteOrNil { f["distance_yd"] = distM * yardsPerMeter }
        let durMin = workout.durationSec / 60.0
        f["duration_min"] = durMin
        if let v = workout.avgSpeedMps.finiteOrNil { f["avg_speed_mps"] = v }
        if let hr = workout.avgHrBpm.finiteOrNil {
            f["avg_hr_bpm"] = hr
            f["pct_hrmax"] = workout.pctHrmax.finiteOrNil ?? (100.0 * hr / LockedModelRegistry.defaultLocked.hrMaxBpm)
        }

        let bayMetrics: BaySwimMetricsResult? = telemetry.map {
            ActivityAnalyticsEngine.computeBaySwimMetrics(
                telemetry: $0,
                sessionAvgTempC: workout.avgTempC,
                durationSec: workout.durationSec
            )
        }
        let dps = (workout.swimDpsMPerCycle ?? bayMetrics?.dpsMPerCycle).finiteOrNil
        let sr = (workout.swimStrokeRateCpm ?? bayMetrics?.strokeRateCpm ?? workout.avgCadence).finiteOrNil
        if let v = dps { f["dps_m_per_cycle"] = v }
        if let v = sr {
            f["stroke_rate_cpm"] = v
            f["est_arm_revolutions"] = 2.0 * v * durMin
        }
        if let spd = workout.avgSpeedMps.finiteOrNil, spd > 0.1, let d = dps, d > 0.2 {
            f["ow_swolf_25m"] = (25.0 / spd) + (50.0 / d)
        }
        if let temp = (workout.swimWaterTempC ?? bayMetrics?.waterTempAvgC ?? workout.avgTempC).finiteOrNil {
            f["water_temp_c"] = temp
        }
        if let cwd = (workout.coldWaterDose ?? bayMetrics?.coldWaterDose).finiteOrNil {
            f["cold_water_dose"] = cwd
        }
        if let hrDelta = (workout.hrDeltaFirst180sBpm ?? bayMetrics?.hrDelta0To30sTo120To180sBpm).finiteOrNil {
            f["hr_delta_first_180s_bpm"] = hrDelta
        }
        if let v = workout.aerobicDecouplingPct.finiteOrNil { f["aerobic_decoupling_pct"] = v }
        f["is_open_water"] = workout.subSport.lowercased() == "open_water_swim" ? 1.0 : 0.0
        f["is_morning_swim"] = (workout.localStartHr.finiteOrNil ?? 14.0) < 11.0 ? 1.0 : 0.0

        if let pn = priorNight {
            if let v = pn.nnHrBpm.finiteOrNil { f["prior_nn_hr_bpm"] = v }
            if let v = pn.hrvZscore28d.finiteOrNil { f["prior_hrv_zscore_28d"] = v }
            if let v = pn.sleepDebt3dMin.finiteOrNil { f["prior_sleep_debt_3d_min"] = v }
        }
        if let matchingNight = allNights.first(where: { $0.bioDate == workout.localDate }),
           let c3 = matchingNight.cycleTrimp3d.finiteOrNil {
            f["cycle_trimp_72h_max"] = c3
        }
        return f
    }

    public static func extractCyclingFeatures(
        workout: WorkoutSummaryRow,
        telemetry: Telemetry1HzSeries?,
        priorNight: PriorNightSleepJoin?,
        allNights: [DailyNightRow]
    ) -> [String: Double] {
        var f: [String: Double] = [:]
        let distMi = workout.distanceM.finiteOrNil.map { $0 / metersPerMile }
        if let d = distMi { f["distance_mi"] = d }
        f["duration_min"] = workout.durationSec / 60.0
        if let asc = workout.totalAscentM.finiteOrNil {
            f["ascent_m"] = asc
            if let d = distMi, d > 0.25 {
                f["ascent_per_mi_ft"] = (asc * feetPerMeter) / d
            }
        }
        if let v = workout.avgSpeedMps.finiteOrNil { f["avg_speed_mps"] = v }
        if let hr = workout.avgHrBpm.finiteOrNil {
            f["avg_hr_bpm"] = hr
            f["pct_hrmax"] = workout.pctHrmax.finiteOrNil ?? (100.0 * hr / LockedModelRegistry.defaultLocked.hrMaxBpm)
        }
        if let v = workout.z1Z2Pct.finiteOrNil { f["z1_z2_pct"] = v }
        if let v = workout.z4Z5Pct.finiteOrNil { f["z4_z5_pct"] = v }
        if let v = workout.trimpExp.finiteOrNil { f["trimp_exp"] = v }
        if let v = workout.avgCadence.finiteOrNil, v > 0 { f["avg_cadence_rpm"] = v }
        if let v = workout.avgPowerW.finiteOrNil, v > 0 { f["avg_power_w"] = v }
        if let v = workout.aerobicDecouplingPct.finiteOrNil { f["aerobic_decoupling_pct"] = v }
        if let v = workout.cycleEffElevAdj.finiteOrNil { f["cycle_eff_elev_adj"] = v }

        // Virtual steep climbing minutes & climb HR from 1Hz altitude/speed when available
        if let series = telemetry, series.count > 15 {
            var steepSec = 0.0
            var climbHrs: [Double] = []
            for i in 10..<series.count {
                if let a1 = series.altitudeM[i].finiteOrNil,
                   let a0 = series.altitudeM[i - 10].finiteOrNil,
                   let d1 = series.distanceM[i].finiteOrNil,
                   let d0 = series.distanceM[i - 10].finiteOrNil,
                   d1 - d0 >= 15.0 {
                    let gradePct = 100.0 * (a1 - a0) / (d1 - d0)
                    if gradePct >= 3.0, let hr = series.heartRateBpm[i].finiteOrNil, hr >= 60.0 {
                        climbHrs.append(min(200.0, hr))
                    }
                    if gradePct >= 6.0 {
                        steepSec += Double(min(10, max(1, Int(series.dtRelSec[i]))))
                    }
                }
            }
            f["steep_climb_ge6pct_min"] = steepSec / 60.0
            if !climbHrs.isEmpty {
                f["climb_hr_bpm"] = climbHrs.reduce(0.0, +) / Double(climbHrs.count)
            }
        }

        if let pn = priorNight {
            if let v = pn.nnHrBpm.finiteOrNil { f["prior_nn_hr_bpm"] = v }
            if let v = pn.hrvZscore28d.finiteOrNil { f["prior_hrv_zscore_28d"] = v }
            f["prior_is_post_return"] = pn.isPostReturnWindow ? 1.0 : 0.0
            if let v = pn.sleepDebt3dMin.finiteOrNil { f["prior_sleep_debt_3d_min"] = v }
        }
        if let matchingNight = allNights.first(where: { $0.bioDate == workout.localDate }),
           let t7 = matchingNight.trimp7d.finiteOrNil {
            f["trimp_7d"] = t7
        }
        return f
    }

    public static func extractAthleteTwinFeatures(
        bioDate: String,
        referenceEpoch: Int64,
        nightRow: DailyNightRow?,
        sleepQualityScore: Double?,
        sleepCrash3dProb: Double?,
        allWorkouts: [WorkoutSummaryRow],
        recentReviews: [BodyReviewRecord],
        recentRunFadeRisk: Double? = nil
    ) -> [String: Double] {
        var f: [String: Double] = [:]
        if let v = sleepQualityScore.finiteOrNil { f["sleep_quality_score"] = v }
        if let v = sleepCrash3dProb.finiteOrNil { f["sleep_crash_3d_prob"] = v }
        if let n = nightRow {
            if let v = n.nnHrBpm.finiteOrNil { f["nn_hr_bpm"] = v }
            if let v = n.hrvZscore28d.finiteOrNil { f["hrv_zscore_28d"] = v }
            if let v = n.hrvRmssdDiff7d.finiteOrNil { f["hrv_rmssd_diff_7d"] = v }
            if let v = n.hrDipSlopeFirst3h.finiteOrNil { f["hr_dip_slope_first_3h"] = v }
            if let v = n.onsetStress60mMean.finiteOrNil { f["onset_stress_60m_mean"] = v }
            if let v = n.sleepDebt3dMin.finiteOrNil { f["sleep_debt_3d_min"] = v }
            f["is_post_return_window"] = n.isPostReturnWindow ? 1.0 : 0.0
            if let v = n.banisterCtl42d.finiteOrNil { f["banister_ctl_42d"] = v }
            if let v = n.banisterAtl7d.finiteOrNil { f["banister_atl_7d"] = v }
            if let v = n.banisterTsbStd.finiteOrNil { f["banister_tsb_std"] = v }
            if let v = n.trimp3d.finiteOrNil { f["trimp_3d"] = v }
            if let v = n.trimp7d.finiteOrNil { f["trimp_7d"] = v }
            if let v = n.cycleTrimp3d.finiteOrNil { f["cycle_trimp_3d"] = v }
        }

        // Body Review 7d & 14d soreness counts
        let cutoff7d = referenceEpoch - 7 * 86_400
        let cutoff14d = referenceEpoch - 14 * 86_400
        let reviews7d = recentReviews.filter { $0.completedAtEpoch >= cutoff7d && $0.completedAtEpoch <= referenceEpoch }
        let reviews14d = recentReviews.filter { $0.completedAtEpoch >= cutoff14d && $0.completedAtEpoch <= referenceEpoch }

        let soreRegionIds7d = Set(reviews7d.flatMap { $0.allRegions.map(\.regionId) })
        let hasSharp7d = reviews7d.contains { $0.hasSharpPain }
        var groupCounts14d: [String: Int] = [:]
        for rev in reviews14d {
            for grp in Set(rev.allRegions.map(\.baseGroup)) {
                groupCounts14d[grp, default: 0] += 1
            }
        }
        let recurringCount14d = groupCounts14d.values.filter { $0 >= 2 }.count

        f["recent_7d_sore_region_count"] = Double(soreRegionIds7d.count)
        f["recent_7d_sharp_pain_flag"] = hasSharp7d ? 1.0 : 0.0
        f["recent_14d_recurring_region_count"] = Double(recurringCount14d)
        if let rf = recentRunFadeRisk.finiteOrNil { f["recent_run_fade_risk"] = rf }

        // Days since last swim & last big ride (<= bioDate)
        let priorWorkouts = allWorkouts.filter { $0.localDate <= bioDate }
        if let lastSwim = priorWorkouts.first(where: { BodyReviewEligibility.isSwimmingWorkout(sport: $0.sport, subSport: $0.subSport) }) {
            let days = max(0.0, Double(referenceEpoch - lastSwim.startUtcEpoch) / 86_400.0)
            f["days_since_last_swim"] = min(60.0, days)
        }
        if let lastBigRide = priorWorkouts.first(where: {
            BodyReviewEligibility.isCyclingWorkout(sport: $0.sport, subSport: $0.subSport) && ($0.trimpExp ?? 0.0) >= 140.0
        }) {
            let days = max(0.0, Double(referenceEpoch - lastBigRide.startUtcEpoch) / 86_400.0)
            f["days_since_last_big_ride"] = min(60.0, days)
        }
        return f
    }

    // MARK: - 2. Workout Inter-Expert Council (`evaluateWorkoutCouncil`)

    public static func evaluateWorkoutCouncil(
        record: WorkoutInspectionRecord,
        allNights: [DailyNightRow],
        allWorkouts: [WorkoutSummaryRow],
        bodyReview: BodyReviewRecord?,
        recentReviews: [BodyReviewRecord] = [],
        onlineStates: [String: ExpertOnlineStatePayload] = [:],
        bundle: ExpertsModelBundle = ExpertWeightsStore.current,
        profile: PersonalProfileConfig = PersonalProfileStore.current
    ) -> WorkoutExpertReport {
        let w = record.summary
        let sub = SportSubType(rawValue: w.subSport) ?? .other
        let leadDomain: ExpertDomain
        if BodyReviewEligibility.isRunningWorkout(sport: w.sport, subSport: w.subSport) {
            leadDomain = .running
        } else if BodyReviewEligibility.isSwimmingWorkout(sport: w.sport, subSport: w.subSport) {
            leadDomain = .swimming
        } else if BodyReviewEligibility.isCyclingWorkout(sport: w.sport, subSport: w.subSport) {
            leadDomain = .cycling
        } else {
            leadDomain = .athleteTwin
        }

        // Running stop microstructure (1-Hz)
        let stopResult: RunningStopMicrostructureResult? = (leadDomain == .running)
            ? record.telemetry1Hz.map {
                RunningStopMicrostructureEngine.analyze(
                    telemetry: $0,
                    subSport: sub,
                    elapsedSec: w.elapsedSec
                )
            }
            : nil

        // Extract primary sport features
        let sportFeatures: [String: Double]
        switch leadDomain {
        case .running:
            sportFeatures = extractRunningFeatures(
                workout: w,
                telemetry: record.telemetry1Hz,
                priorNight: record.priorNight,
                stopResult: stopResult
            )
        case .swimming:
            sportFeatures = extractSwimmingFeatures(
                workout: w,
                telemetry: record.telemetry1Hz,
                priorNight: record.priorNight,
                allNights: allNights
            )
        case .cycling:
            sportFeatures = extractCyclingFeatures(
                workout: w,
                telemetry: record.telemetry1Hz,
                priorNight: record.priorNight,
                allNights: allNights
            )
        default:
            sportFeatures = [
                "duration_min": w.durationSec / 60.0,
                "avg_hr_bpm": w.avgHrBpm ?? 120.0,
                "trimp_exp": w.trimpExp ?? 0.0,
            ]
        }

        // Evaluate Lead Sport Expert heads
        let leadArtifact = bundle.artifact(for: leadDomain)
        let leadOnline = onlineStates[leadDomain.rawValue]
        let (leadBrief, runFadeRisk) = evaluateLeadSportBrief(
            domain: leadDomain,
            workout: w,
            features: sportFeatures,
            stopResult: stopResult,
            artifact: leadArtifact,
            onlineState: leadOnline,
            allWorkouts: allWorkouts,
            profile: profile
        )

        // Evaluate Sleep Expert conference partner (prior night + tonight recovery outlook)
        let matchingNight = allNights.first(where: { $0.bioDate == w.localDate })
            ?? allNights.last(where: { $0.bioDate <= w.localDate && $0.hasMainSleep })
        let sleepFeatures = matchingNight.map { extractSleepFeatures(night: $0, allNights: allNights) } ?? [:]
        let sleepArtifact = bundle.artifact(for: .sleep)
        let sleepOnline = onlineStates[ExpertDomain.sleep.rawValue]
        let sleepQualityPred = sleepArtifact?.head(named: "sleep_quality_score").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: sleepFeatures, onlineState: sleepOnline, higherIsBetter: true)
        }
        let sleepCrashPred = sleepArtifact?.head(named: "crash_3d_prob").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: sleepFeatures, onlineState: sleepOnline, higherIsBetter: false)
        }
        let sleepBrief = buildWorkoutSleepConferenceBrief(
            workout: w,
            leadDomain: leadDomain,
            priorNight: record.priorNight,
            matchingNight: matchingNight,
            stopResult: stopResult,
            sleepQuality: sleepQualityPred,
            sleepCrash: sleepCrashPred,
            profile: profile
        )

        // Evaluate Athlete Twin conference partner (multi-sport load, crash risk, 14d Body Review history)
        var combinedReviews = recentReviews
        if let currentRev = bodyReview, !combinedReviews.contains(where: { $0.workoutId == currentRev.workoutId }) {
            combinedReviews.insert(currentRev, at: 0)
        }
        let twinFeatures = extractAthleteTwinFeatures(
            bioDate: w.localDate,
            referenceEpoch: w.endUtcEpoch,
            nightRow: matchingNight,
            sleepQualityScore: sleepQualityPred?.value,
            sleepCrash3dProb: sleepCrashPred?.value,
            allWorkouts: allWorkouts,
            recentReviews: combinedReviews,
            recentRunFadeRisk: runFadeRisk
        )
        let twinArtifact = bundle.artifact(for: .athleteTwin)
        let twinOnline = onlineStates[ExpertDomain.athleteTwin.rawValue]
        let twinReadiness = twinArtifact?.head(named: "holistic_readiness_score").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: twinFeatures, onlineState: twinOnline, higherIsBetter: true)
        }
        let twinOverreach = twinArtifact?.head(named: "overreaching_7d_prob").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: twinFeatures, onlineState: twinOnline, higherIsBetter: false)
        }
        let twinBrief = buildWorkoutTwinBrief(
            workout: w,
            leadDomain: leadDomain,
            readiness: twinReadiness,
            overreach: twinOverreach,
            bodyReview: bodyReview,
            matchingNight: matchingNight,
            profile: profile
        )

        // 5-Tier Inter-Expert Conference Arbitration
        let doctorDiag = bodyReview?.doctorDiagnosis
        let (tier, consensusTone, consensusHeadline, consensusSummary, nextTarget) = arbitrateWorkoutConference(
            leadDomain: leadDomain,
            leadBrief: leadBrief,
            sleepBrief: sleepBrief,
            twinBrief: twinBrief,
            doctorDiag: doctorDiag,
            matchingNight: matchingNight,
            priorNight: record.priorNight,
            workout: w,
            stopResult: stopResult,
            sleepCrashProb: sleepCrashPred?.value,
            twinReadinessScore: twinReadiness?.value,
            profile: profile
        )

        let whatsImproving = computeWorkoutWhatsImproving(
            domain: leadDomain,
            workout: w,
            allWorkouts: allWorkouts,
            artifact: leadArtifact,
            profile: profile
        )
        let whatMattersMost = computeWorkoutWhatMattersMost(
            tier: tier,
            domain: leadDomain,
            doctorDiag: doctorDiag,
            stopResult: stopResult,
            priorNight: record.priorNight,
            workout: w,
            leadBrief: leadBrief
        )

        let participants: [ExpertDomain] = leadDomain == .athleteTwin
            ? [.athleteTwin, .sleep]
            : [leadDomain, .sleep, .athleteTwin]

        let conference = InterExpertConferenceBrief(
            leadExpertId: leadDomain,
            leadExpertTitle: leadDomain.resolvedTitle(profile: profile),
            participatingExperts: participants,
            arbitrationTier: tier,
            consensusHeadline: consensusHeadline,
            consensusSummary: consensusSummary,
            sleepExpertNote: sleepBrief.coachSummary,
            athleteTwinNote: twinBrief.coachSummary,
            sportsDoctorNote: doctorDiag?.expertIntegrationSentence,
            whatsImproving: whatsImproving,
            whatMattersMost: whatMattersMost,
            nextSessionTarget: nextTarget,
            tone: consensusTone
        )

        return WorkoutExpertReport(
            workoutId: w.workoutId,
            leadExpert: leadBrief,
            sleepExpertBrief: sleepBrief,
            athleteTwinBrief: twinBrief,
            conference: conference,
            stopMicrostructure: stopResult,
            sportsDoctorDiagnosis: doctorDiag,
            whatsImproving: whatsImproving,
            whatMattersMost: whatMattersMost,
            nextSessionTarget: nextTarget,
            extractedFeatures: sportFeatures
        )
    }

    // MARK: - 3. Today / Sleep Inter-Expert Council (`evaluateSleepCouncil`)

    public static func evaluateSleepCouncil(
        snapshot: DailyStateSnapshot,
        nightRow: DailyNightRow?,
        allNights: [DailyNightRow],
        allWorkouts: [WorkoutSummaryRow],
        recentReviews: [BodyReviewRecord] = [],
        onlineStates: [String: ExpertOnlineStatePayload] = [:],
        bundle: ExpertsModelBundle = ExpertWeightsStore.current,
        profile: PersonalProfileConfig = PersonalProfileStore.current
    ) -> SleepExpertReport {
        let sleepFeatures = extractSleepFeatures(snapshot: snapshot, nightRow: nightRow, allNights: allNights)
        let sleepArtifact = bundle.artifact(for: .sleep)
        let sleepOnline = onlineStates[ExpertDomain.sleep.rawValue]

        let floorPred = sleepArtifact?.head(named: "tonight_floor_bpm").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: sleepFeatures, onlineState: sleepOnline, higherIsBetter: false)
        }
        let crashPred = sleepArtifact?.head(named: "crash_3d_prob").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: sleepFeatures, onlineState: sleepOnline, higherIsBetter: false)
        }
        let qualityPred = sleepArtifact?.head(named: "sleep_quality_score").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: sleepFeatures, onlineState: sleepOnline, higherIsBetter: true)
        }

        let qualityScore = qualityPred?.value ?? 72.0
        let crashProb = crashPred?.value ?? (snapshot.equilibrium.lr2StrainProb ?? 0.12)
        let predictedFloor = floorPred?.value ?? snapshot.tonightFloorForecastBpm

        let sleepTone: LensAccentTone
        let sleepHeadline: String
        if snapshot.isStrainTrough || crashProb >= 0.45 {
            sleepTone = .coral
            sleepHeadline = "Recovery Under Active Strain"
        } else if (snapshot.hrvRmssdDiff7d ?? 12.0) < 7.2 || snapshot.isPostReturnWindow || crashProb >= 0.25 {
            sleepTone = .amber
            sleepHeadline = "Early Recovery Watch Active"
        } else if qualityScore >= bundle.crossExpertConference.decisionThresholds.greenMin {
            sleepTone = .mint
            sleepHeadline = "Deep Restorative Sleep Banked"
        } else {
            sleepTone = .amber
            sleepHeadline = "Moderate Sleep Recovery"
        }

        let sleepSummary = buildDailySleepSummary(
            snapshot: snapshot,
            qualityScore: qualityScore,
            predictedFloor: predictedFloor,
            crashProb: crashProb
        )
        let sleepAction = buildDailySleepAction(snapshot: snapshot, crashProb: crashProb)

        let sleepBrief = ExpertAnalysisBrief(
            expertId: .sleep,
            title: ExpertDomain.sleep.resolvedTitle(profile: profile),
            headline: sleepHeadline,
            primaryScore: qualityScore,
            primaryScoreLabel: String(format: "%.0f / 100", qualityScore),
            tone: sleepTone,
            coachSummary: sleepSummary,
            topDrivers: qualityPred?.topDrivers ?? crashPred?.topDrivers ?? [],
            actionableMove: sleepAction,
            usedOnlineAdaptation: (qualityPred?.usedOnlineAdaptation ?? false) || (floorPred?.usedOnlineAdaptation ?? false)
        )

        // Evaluate Athlete Twin (Personal Twin)
        let refEpoch = snapshot.mainEndUtcEpoch ?? Int64(Date().timeIntervalSince1970)
        let twinFeatures = extractAthleteTwinFeatures(
            bioDate: snapshot.bioDate,
            referenceEpoch: refEpoch,
            nightRow: nightRow,
            sleepQualityScore: qualityScore,
            sleepCrash3dProb: crashProb,
            allWorkouts: allWorkouts,
            recentReviews: recentReviews
        )
        let twinArtifact = bundle.artifact(for: .athleteTwin)
        let twinOnline = onlineStates[ExpertDomain.athleteTwin.rawValue]
        let readinessPred = twinArtifact?.head(named: "holistic_readiness_score").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: twinFeatures, onlineState: twinOnline, higherIsBetter: true)
        }
        let overreachPred = twinArtifact?.head(named: "overreaching_7d_prob").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: twinFeatures, onlineState: twinOnline, higherIsBetter: false)
        }
        let sorenessPred = twinArtifact?.head(named: "soreness_escalation_prob").map {
            NeuralInferenceKernel.predict(head: $0, rawFeatures: twinFeatures, onlineState: twinOnline, higherIsBetter: false)
        }

        let cutoff7d = refEpoch - 7 * 86_400
        let activeReviews7d = recentReviews.filter { $0.completedAtEpoch >= cutoff7d && $0.completedAtEpoch <= refEpoch && $0.hasSoreness }
        let hasSharpRecent = activeReviews7d.contains { $0.hasSharpPain }
        let hasCoralReview = activeReviews7d.contains { $0.doctorDiagnosis?.overallRiskTier == .coral }

        let soreSummary: String? = {
            var seen = Set<String>()
            var names: [String] = []
            for rev in activeReviews7d {
                for reg in rev.allRegions where seen.insert(reg.shortLabel).inserted {
                    names.append(reg.shortLabel)
                }
            }
            guard !names.isEmpty else { return nil }
            return "Recent body flags: " + names.prefix(3).joined(separator: ", ")
        }()

        // 5-Tier Arbitration for Today
        let readinessScore = readinessPred?.value ?? qualityScore
        let tier: Int
        let twinTone: LensAccentTone
        let twinHeadline: String
        let twinSummary: String
        let twinMove: String

        if hasCoralReview || hasSharpRecent {
            tier = 1
            twinTone = .coral
            twinHeadline = "Protect Flagged Body Area First"
            twinSummary = "Recent Sports Doctor feedback flagged localized pain (\(soreSummary ?? "recent body check")). Tissue protection takes priority over today's training load."
            twinMove = activeReviews7d.first?.doctorDiagnosis?.nextSessionAdjustment ?? "Switch to pain-free cross-training until the flagged area feels completely calm."
        } else if snapshot.isStrainTrough || crashProb >= 0.45 {
            tier = 2
            twinTone = .coral
            twinHeadline = "Systemic Strain — Hold Back Intensity"
            twinSummary = "Overnight recovery and multi-day strain signals agree you are carrying real fatigue today. Hard intervals or big climbs will deepen the trough."
            twinMove = "Keep movement to an easy walk or light mobility and protect a calm, 7.5+ hour sleep window tonight."
        } else if (snapshot.hrvRmssdDiff7d ?? 12.0) < 7.2 || snapshot.isPostReturnWindow || (snapshot.hrDipSlopeFirst3h ?? -1.2) > -0.75 {
            tier = 3
            twinTone = .amber
            twinHeadline = snapshot.isPostReturnWindow ? "Post-Travel Shield Active" : "Early Fatigue Warning — Pace Load"
            twinSummary = snapshot.isPostReturnWindow
                ? "Your first week home after time-zone travel carries elevated recovery cost—keep rides under ~100 minutes and skip double-workout days."
                : "Day-to-day HRV and early-night heart cooling are tightening ahead of fatigue—backing off hard intensity now keeps you inside your green zone."
            twinMove = "Favor smooth Zone 2 aerobic work or an easy swim, skip stacked doubles, and wind down early tonight."
        } else if (snapshot.lemursNadirBinPct ?? 50.0) > 80.0 || (snapshot.sleepDebt3dMin ?? 0.0) >= 250.0 || snapshot.cycleTrimp72hMax >= 140.0 {
            tier = 4
            twinTone = .amber
            twinHeadline = "Modulate Today's Intensity"
            twinSummary = snapshot.cycleTrimp72hMax >= 140.0
                ? "Your recent big climbing ride is still clearing over its 48–72 hour recovery window; expect slightly elevated sleeping heart rate while legs reload."
                : "Late overnight heart-rate settling and accumulated sleep debt raise mechanical fade risk during fast running—keep today smooth and aerobic."
            twinMove = "Swap high-speed track intervals for an easy aerobic jog or morning swim, and bank an extra hour of sleep tonight."
        } else {
            tier = 5
            twinTone = readinessScore >= bundle.crossExpertConference.decisionThresholds.greenMin ? .mint : .amber
            twinHeadline = readinessScore >= bundle.crossExpertConference.decisionThresholds.greenMin
                ? "Green Light Across Sleep & Load"
                : "Steady Aerobic Training Day"
            twinSummary = "Sleep quality, multi-sport training load, and body-check status are aligned cleanly—you have full clearance for quality work today."
            twinMove = "Great day for a focused run, climb, or morning open-water swim while keeping evening lights dim before bed."
        }

        let twinBrief = ExpertAnalysisBrief(
            expertId: .athleteTwin,
            title: ExpertDomain.athleteTwin.resolvedTitle(profile: profile),
            headline: twinHeadline,
            primaryScore: readinessScore,
            primaryScoreLabel: String(format: "%.0f / 100", readinessScore),
            tone: twinTone,
            coachSummary: twinSummary,
            topDrivers: readinessPred?.topDrivers ?? overreachPred?.topDrivers ?? [],
            actionableMove: twinMove,
            usedOnlineAdaptation: (readinessPred?.usedOnlineAdaptation ?? false) || (overreachPred?.usedOnlineAdaptation ?? false)
        )

        let whatsImproving = computeDailyWhatsImproving(allNights: allNights, currentBioDate: snapshot.bioDate)
        let whatMattersMost = tier <= 3 ? twinHeadline : (snapshot.onsetStress60mMean ?? 0) >= 35.0 ? "Lowering bedtime tension under 30" : sleepHeadline

        let conference = InterExpertConferenceBrief(
            leadExpertId: .sleep,
            leadExpertTitle: ExpertDomain.sleep.resolvedTitle(profile: profile),
            participatingExperts: [.sleep, .athleteTwin],
            arbitrationTier: tier,
            consensusHeadline: twinHeadline,
            consensusSummary: twinSummary,
            sleepExpertNote: sleepSummary,
            athleteTwinNote: twinSummary,
            sportsDoctorNote: activeReviews7d.first?.doctorDiagnosis?.expertIntegrationSentence,
            whatsImproving: whatsImproving,
            whatMattersMost: whatMattersMost,
            nextSessionTarget: twinMove,
            tone: twinTone
        )

        return SleepExpertReport(
            bioDate: snapshot.bioDate,
            sleepExpert: sleepBrief,
            athleteTwin: twinBrief,
            conference: conference,
            predictedTonightFloorBpm: predictedFloor,
            crash3dProb: crashProb,
            sleepQualityScore: qualityScore,
            holisticReadinessScore: readinessScore,
            overreaching7dProb: overreachPred?.value,
            sorenessEscalationProb: sorenessPred?.value,
            recentSoreRegionsSummary: soreSummary,
            whatsImproving: whatsImproving,
            whatMattersMost: whatMattersMost,
            tonightTarget: sleepAction
        )
    }

    // MARK: - 4. On-Device Continual Learning Persistence (Idempotent!)

    @discardableResult
    public static func recordObservationAndAdapt(
        repository: CorosRepository,
        expertId: ExpertDomain,
        observationId: String,
        targetDate: String,
        rawFeatures: [String: Double],
        observedTargets: [String: Double],
        observedMetrics: [String: Double] = [:],
        bundle: ExpertsModelBundle = ExpertWeightsStore.current,
        nowEpoch: Int64 = Int64(Date().timeIntervalSince1970)
    ) async throws -> ExpertOnlineStatePayload {
        let existingRecord = try await repository.fetchExpertOnlineState(expertId: expertId.rawValue)
        var payload = decodePayload(from: existingRecord, expertId: expertId.rawValue)

        // Idempotency guard: never double-count the same night or workout!
        if payload.processedObservationIds.contains(observationId) {
            return payload
        }

        if let artifact = bundle.artifact(for: expertId) {
            for head in artifact.heads {
                if let yTrue = observedTargets[head.headId].finiteOrNil,
                   let updatedRls = NeuralInferenceKernel.applyRLSUpdate(
                    state: payload.rlsHeads[head.headId],
                    head: head,
                    rawFeatures: rawFeatures,
                    yTrue: yTrue
                   ) {
                    payload.rlsHeads[head.headId] = updatedRls
                }
            }

            for (metricKey, val) in observedMetrics where val.isFinite {
                let ref = artifact.referenceDistributions[metricKey]
                let alpha = ref?.ewmaAlpha ?? 0.08
                payload.ewmaMetrics[metricKey] = NeuralInferenceKernel.applyEWMAUpdate(
                    state: payload.ewmaMetrics[metricKey],
                    observedValue: val,
                    alpha: alpha,
                    priorMean: ref?.mean,
                    priorStd: ref?.std
                )
            }
        }

        payload.markObservationProcessed(observationId)
        payload.sampleCount += 1
        if let prevDate = payload.lastTargetDate {
            payload.lastTargetDate = max(prevDate, targetDate)
        } else {
            payload.lastTargetDate = targetDate
        }
        payload.updatedAtEpoch = nowEpoch

        try await persistPayload(payload, repository: repository)
        return payload
    }

    @discardableResult
    public static func recordBodyReviewAndUpdatePriors(
        repository: CorosRepository,
        review: BodyReviewRecord,
        nowEpoch: Int64 = Int64(Date().timeIntervalSince1970)
    ) async throws -> ExpertOnlineStatePayload {
        let expertKey = "sports_doctor_priors"
        let existingRecord = try await repository.fetchExpertOnlineState(expertId: expertKey)
        var payload = decodePayload(from: existingRecord, expertId: expertKey)

        let obsKey = "\(review.workoutId)@\(review.updatedAtEpoch)"
        if payload.processedObservationIds.contains(obsKey) {
            return payload
        }

        let sportGroup = BodyReviewEligibility.canonicalSportGroup(sport: review.sportType, subSport: review.sportType)
        payload.sorenessPriors = NeuralInferenceKernel.applyBayesianSorenessUpdate(
            priors: payload.sorenessPriors,
            sportGroup: sportGroup,
            selections: review.allRegions,
            completedAtEpoch: review.completedAtEpoch
        )
        payload.markObservationProcessed(obsKey)
        payload.sampleCount += 1
        payload.updatedAtEpoch = nowEpoch

        try await persistPayload(payload, repository: repository)
        return payload
    }

    /// Idempotent post-workout continual learning hook adapting Running, Swimming, or Cycling
    /// RLS heads + EWMA reference baselines upon new workout ingestion.
    public static func applyWorkoutOnlineUpdateIfNew(
        repository: CorosRepository,
        workoutId: String,
        bundle: ExpertsModelBundle = ExpertWeightsStore.current
    ) async throws {
        guard let inspection = try await repository.fetchWorkoutInspection(workoutId: workoutId) else {
            return
        }
        let w = inspection.summary
        guard BodyReviewEligibility.isEligibleSport(sport: w.sport, subSport: w.subSport) else {
            return
        }
        let allNights = try await repository.fetchAllDailyNights()
        let obsId = "workout:\(w.workoutId)"

        if BodyReviewEligibility.isRunningWorkout(sport: w.sport, subSport: w.subSport) {
            let sub = SportSubType(rawValue: w.subSport) ?? .roadRun
            let stops = inspection.telemetry1Hz.map {
                RunningStopMicrostructureEngine.analyze(telemetry: $0, subSport: sub, elapsedSec: w.elapsedSec)
            }
            let feats = extractRunningFeatures(
                workout: w,
                telemetry: inspection.telemetry1Hz,
                priorNight: inspection.priorNight,
                stopResult: stops
            )
            let gctDrift = feats["gct_drift_pct"] ?? 0.0
            let dec = feats["within_bout_ef_drift_pct"] ?? feats["aerobic_decoupling_pct"] ?? 0.0
            let pausePct = feats["pause_ratio_pct"] ?? 0.0
            let durabilityObs = min(98.0, max(20.0, 82.0 - max(0.0, gctDrift) * 3.0 - max(0.0, dec) * 2.0 - pausePct * 0.25))
            let lateFadeObs = (gctDrift >= 3.5 || dec >= 6.0) ? 1.0 : 0.0
            let stopFatigueObs: Double = {
                if let s = stops {
                    return (s.fatigueClassification == .centralCardioFatigue
                        || s.fatigueClassification == .peripheralMechanicalFade
                        || s.longBreakCount >= 3) ? 1.0 : 0.0
                }
                return 0.0
            }()

            var metrics: [String: Double] = [:]
            if let v = feats["gct_mean_ms"].finiteOrNil { metrics["road_gct_ms"] = v }
            if let v = feats["cadence_spm"].finiteOrNil { metrics["road_cadence_spm"] = v }
            if let v = feats["pause_ratio_pct"].finiteOrNil { metrics["road_pause_ratio_pct"] = v }

            _ = try await recordObservationAndAdapt(
                repository: repository,
                expertId: .running,
                observationId: obsId,
                targetDate: w.localDate,
                rawFeatures: feats,
                observedTargets: [
                    "session_durability_score": durabilityObs,
                    "late_fade_risk": lateFadeObs,
                    "stop_fatigue_prob": stopFatigueObs,
                ],
                observedMetrics: metrics,
                bundle: bundle
            )
        } else if BodyReviewEligibility.isSwimmingWorkout(sport: w.sport, subSport: w.subSport) {
            let feats = extractSwimmingFeatures(
                workout: w,
                telemetry: inspection.telemetry1Hz,
                priorNight: inspection.priorNight,
                allNights: allNights
            )
            let dps = feats["dps_m_per_cycle"] ?? 2.2
            let spd = feats["avg_speed_mps"] ?? 0.68
            let hr = feats["avg_hr_bpm"] ?? 110.0
            let effObs = min(98.0, max(25.0, 74.0 + (dps - 2.15) * 22.0 + (spd - 0.68) * 40.0 - (hr - 110.0) * 0.45))

            var metrics: [String: Double] = [:]
            if let v = feats["dps_m_per_cycle"].finiteOrNil { metrics["dps_m_per_cycle"] = v }
            if let v = feats["avg_hr_bpm"].finiteOrNil { metrics["swim_hr_bpm"] = v }
            if let v = feats["water_temp_c"].finiteOrNil { metrics["water_temp_c"] = v }

            _ = try await recordObservationAndAdapt(
                repository: repository,
                expertId: .swimming,
                observationId: obsId,
                targetDate: w.localDate,
                rawFeatures: feats,
                observedTargets: ["swim_efficiency_score": effObs],
                observedMetrics: metrics,
                bundle: bundle
            )
        } else if BodyReviewEligibility.isCyclingWorkout(sport: w.sport, subSport: w.subSport) {
            let feats = extractCyclingFeatures(
                workout: w,
                telemetry: inspection.telemetry1Hz,
                priorNight: inspection.priorNight,
                allNights: allNights
            )
            let hr = feats["avg_hr_bpm"] ?? 138.0
            let dec = feats["aerobic_decoupling_pct"] ?? 0.0
            let durabilityObs = min(98.0, max(25.0, 80.0 - (hr - 135.0) * 0.55 - max(0.0, dec) * 1.4))

            var metrics: [String: Double] = [:]
            if let v = feats["climb_hr_bpm"].finiteOrNil { metrics["climb_hr_bpm"] = v }
            if let v = feats["avg_hr_bpm"].finiteOrNil { metrics["cycle_avg_hr_bpm"] = v }
            if let v = feats["trimp_exp"].finiteOrNil { metrics["cycle_trimp"] = v }

            _ = try await recordObservationAndAdapt(
                repository: repository,
                expertId: .cycling,
                observationId: obsId,
                targetDate: w.localDate,
                rawFeatures: feats,
                observedTargets: ["durability_score": durabilityObs],
                observedMetrics: metrics,
                bundle: bundle
            )
        }
    }

    /// Idempotent post-sync hook adapting Sleep, Cycling/Swimming next-night recovery heads,
    /// and Athlete Twin RLS/EWMA states for newly observed worn nights.
    public static func applyOnlineUpdateIfNew(
        repository: CorosRepository,
        bioDates: [String],
        bundle: ExpertsModelBundle = ExpertWeightsStore.current
    ) async throws {
        guard !bioDates.isEmpty else { return }
        let allNights = try await repository.fetchAllDailyNights()
        let allWorkouts = try await repository.fetchWorkouts()
        let recentReviews = try await repository.fetchRecentBodyReviews(limit: 40)
        let nightByDate = Dictionary(uniqueKeysWithValues: allNights.map { ($0.bioDate, $0) })
        let sortedDates = bioDates.sorted()

        for date in sortedDates {
            guard let today = nightByDate[date], today.hasMainSleep, let obsFloor = today.nnHrBpm.finiteOrNil else {
                continue
            }

            // 1. Sleep Expert immediate heads (`tonight_floor_bpm`, `sleep_quality_score`) + EWMA
            let prevNight = allNights.last(where: { $0.bioDate < date && $0.hasMainSleep })
            let sleepQualityObs = min(
                98.0,
                max(20.0, 75.0 - (obsFloor - 50.0) * 3.0 + (today.hrvZscore28d ?? 0.0) * 8.0)
            )
            if let prev = prevNight {
                let prevFeatures = extractSleepFeatures(night: prev, allNights: allNights)
                var metrics: [String: Double] = ["nn_hr_bpm": obsFloor]
                if let hrv = today.inSleepHrvMean.finiteOrNil { metrics["hrv_mean_ms"] = hrv }
                _ = try await recordObservationAndAdapt(
                    repository: repository,
                    expertId: .sleep,
                    observationId: "night:\(date)",
                    targetDate: date,
                    rawFeatures: prevFeatures,
                    observedTargets: [
                        "tonight_floor_bpm": obsFloor,
                        "sleep_quality_score": sleepQualityObs,
                    ],
                    observedMetrics: metrics,
                    bundle: bundle
                )
            }

            // 2. Sleep Expert delayed 3-day horizon head (`crash_3d_prob` for origin date `d-3`)
            if let origin3 = shiftBioDate(date, byDays: -3),
               let originNight = nightByDate[origin3],
               originNight.hasMainSleep {
                let window3 = allNights.filter { $0.bioDate > origin3 && $0.bioDate <= date && $0.hasMainSleep }
                if !window3.isEmpty {
                    let crashed = window3.contains { $0.isStrainTrough || ($0.nnHrBpm ?? 0.0) >= 53.0 }
                    let originFeats = extractSleepFeatures(night: originNight, allNights: allNights)
                    _ = try await recordObservationAndAdapt(
                        repository: repository,
                        expertId: .sleep,
                        observationId: "sleep_crash3d:\(origin3)",
                        targetDate: date,
                        rawFeatures: originFeats,
                        observedTargets: ["crash_3d_prob": crashed ? 1.0 : 0.0],
                        bundle: bundle
                    )
                }
            }

            // 3. Cycling & Swimming next-night recovery targets paired on `target_sleep_bio_date == date`
            let prevDay = shiftBioDate(date, byDays: -1)
            let pairedWorkouts = allWorkouts.filter { w in
                if let target = w.targetSleepBioDate, !target.isEmpty {
                    return target == date
                }
                return prevDay != nil && w.localDate == prevDay
            }
            for w in pairedWorkouts {
                if BodyReviewEligibility.isCyclingWorkout(sport: w.sport, subSport: w.subSport) {
                    let prior = try? await repository.fetchPriorNightForWorkout(w)
                    let feats = extractCyclingFeatures(workout: w, telemetry: nil, priorNight: prior, allNights: allNights)
                    let baseFloor = prior?.nnHrBpm ?? prevNight?.nnHrBpm ?? 50.0
                    let floorDelta = min(8.0, max(-3.0, obsFloor - baseFloor))
                    let hangover = obsFloor >= 50.0 ? 1.0 : 0.0
                    _ = try await recordObservationAndAdapt(
                        repository: repository,
                        expertId: .cycling,
                        observationId: "cycle_sleep:\(w.workoutId):\(date)",
                        targetDate: date,
                        rawFeatures: feats,
                        observedTargets: [
                            "next_night_floor_delta_bpm": floorDelta,
                            "sleep_hangover_prob": hangover,
                        ],
                        bundle: bundle
                    )
                } else if BodyReviewEligibility.isSwimmingWorkout(sport: w.sport, subSport: w.subSport) {
                    let prior = try? await repository.fetchPriorNightForWorkout(w)
                    let feats = extractSwimmingFeatures(workout: w, telemetry: nil, priorNight: prior, allNights: allNights)
                    let boosted = (obsFloor < 50.0 || (today.hrvZscore28d ?? -1.0) >= 0.0) ? 1.0 : 0.0
                    _ = try await recordObservationAndAdapt(
                        repository: repository,
                        expertId: .swimming,
                        observationId: "swim_sleep:\(w.workoutId):\(date)",
                        targetDate: date,
                        rawFeatures: feats,
                        observedTargets: ["recovery_boost_prob": boosted],
                        bundle: bundle
                    )
                }
            }

            // 4. Athlete Twin immediate head (`holistic_readiness_score`) + EWMA
            let refEpoch = today.mainEndUtc ?? Int64(Date().timeIntervalSince1970)
            let twinFeats = extractAthleteTwinFeatures(
                bioDate: date,
                referenceEpoch: refEpoch,
                nightRow: today,
                sleepQualityScore: sleepQualityObs,
                sleepCrash3dProb: today.oofProbStrain3dLr2,
                allWorkouts: allWorkouts,
                recentReviews: recentReviews
            )
            let sharpPenalty = (twinFeats["recent_7d_sharp_pain_flag"] ?? 0.0) > 0.5 ? 18.0 : 0.0
            let stressPenalty = max(0.0, (today.onsetStress60mMean ?? 25.0) - 30.0) * 0.6
            let readinessObs = min(99.0, max(10.0, sleepQualityObs - sharpPenalty - stressPenalty))
            var twinMetrics: [String: Double] = ["nn_hr_bpm": obsFloor]
            if let hrv = today.inSleepHrvMean.finiteOrNil { twinMetrics["hrv_mean_ms"] = hrv }
            _ = try await recordObservationAndAdapt(
                repository: repository,
                expertId: .athleteTwin,
                observationId: "twin_day:\(date)",
                targetDate: date,
                rawFeatures: twinFeats,
                observedTargets: ["holistic_readiness_score": readinessObs],
                observedMetrics: twinMetrics,
                bundle: bundle
            )

            // 5. Athlete Twin delayed 7-day horizon heads (`overreaching_7d_prob`, `soreness_escalation_prob`)
            if let origin7 = shiftBioDate(date, byDays: -7),
               let originNight = nightByDate[origin7],
               originNight.hasMainSleep {
                let window7 = allNights.filter { $0.bioDate > origin7 && $0.bioDate <= date && $0.hasMainSleep }
                if !window7.isEmpty {
                    let strainDays = window7.filter { $0.isStrainTrough || ($0.nnHrBpm ?? 0.0) >= 53.0 }.count
                    let overreached = strainDays >= 2 ? 1.0 : 0.0
                    let originEpoch = originNight.mainEndUtc ?? (refEpoch - 7 * 86_400)
                    let escalatedSoreness = recentReviews.contains { rev in
                        rev.completedAtEpoch > originEpoch
                            && rev.completedAtEpoch <= refEpoch
                            && (rev.hasSharpPain || rev.doctorDiagnosis?.overallRiskTier == .coral)
                    } ? 1.0 : 0.0

                    let originTwinFeats = extractAthleteTwinFeatures(
                        bioDate: origin7,
                        referenceEpoch: originEpoch,
                        nightRow: originNight,
                        sleepQualityScore: nil,
                        sleepCrash3dProb: originNight.oofProbStrain3dLr2,
                        allWorkouts: allWorkouts,
                        recentReviews: recentReviews
                    )
                    _ = try await recordObservationAndAdapt(
                        repository: repository,
                        expertId: .athleteTwin,
                        observationId: "twin_7d:\(origin7)",
                        targetDate: date,
                        rawFeatures: originTwinFeats,
                        observedTargets: [
                            "overreaching_7d_prob": overreached,
                            "soreness_escalation_prob": escalatedSoreness,
                        ],
                        bundle: bundle
                    )
                }
            }
        }
    }

    private static func shiftBioDate(_ isoDate: String, byDays delta: Int) -> String? {
        let parts = isoDate.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]),
              let m = Int(parts[1]),
              let d = Int(parts[2]) else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let base = cal.date(from: DateComponents(year: y, month: m, day: d)),
              let shifted = cal.date(byAdding: .day, value: delta, to: base) else { return nil }
        let comps = cal.dateComponents([.year, .month, .day], from: shifted)
        guard let sy = comps.year, let sm = comps.month, let sd = comps.day else { return nil }
        return String(format: "%04d-%02d-%02d", sy, sm, sd)
    }

    // MARK: - Private Expert Brief Builders

    private static func evaluateLeadSportBrief(
        domain: ExpertDomain,
        workout: WorkoutSummaryRow,
        features: [String: Double],
        stopResult: RunningStopMicrostructureResult?,
        artifact: ExpertModelArtifact?,
        onlineState: ExpertOnlineStatePayload?,
        allWorkouts: [WorkoutSummaryRow],
        profile: PersonalProfileConfig
    ) -> (brief: ExpertAnalysisBrief, runFadeRisk: Double?) {
        let title = domain.resolvedTitle(profile: profile)
        switch domain {
        case .running:
            let durPred = artifact?.head(named: "session_durability_score").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: true)
            }
            let fadePred = artifact?.head(named: "late_fade_risk").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: false)
            }
            let stopPred = artifact?.head(named: "stop_fatigue_prob").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: false)
            }
            let score = durPred?.value ?? 74.0
            let fadeRisk = fadePred?.value ?? 0.30
            let tone: LensAccentTone = score >= 74 ? .mint : (score >= 54 ? .amber : .coral)

            let headline: String
            if workout.subSport == "track_run" {
                headline = score >= 74 ? "Crisp Track Speed & Spring" : "Late-Rep Track Form Fade"
            } else if workout.subSport == "trail_run" {
                headline = score >= 72 ? "Resilient Trail Climbing Effort" : "Heavy Trail Climbing Demand"
            } else if let s = stopResult, s.fatigueClassification == .neuromuscularReset {
                headline = "Smart Pacing Breaks Preserved Form"
            } else if fadeRisk >= 0.60 {
                headline = "Late-Run Mechanical & Cardiac Fade"
            } else {
                headline = score >= 74 ? "Strong Aerobic Running Durability" : "Moderate Late-Run Drift"
            }

            var summaryParts: [String] = []
            let mi = (workout.distanceM ?? 0.0) / metersPerMile
            if mi > 0.2 {
                summaryParts.append(String(format: "%.1f mi at %.0f%% max heart rate.", mi, features["pct_hrmax"] ?? 80.0))
            }
            if let s = stopResult, s.totalStopCount > 0 {
                summaryParts.append(s.coachTakeaway)
            } else if let gDrift = features["gct_drift_pct"] {
                summaryParts.append(String(format: "Ground contact shifted %+.1f%% from opening to closing quarter.", gDrift))
            } else if workout.subSport == "trail_run" {
                let asc = Int((workout.totalAscentM ?? 0.0).rounded())
                summaryParts.append("Trail mode omits foot-contact dynamics—evaluated on heart-rate drift, pauses, and \(asc) m of climbing.")
            }

            let action: String
            if (features["z4_z5_pct"] ?? 0.0) >= 60.0 && workout.subSport == "road_run" {
                action = "Make your next road run genuinely easy in Zone 2 (145–155 bpm) so aerobic economy builds without hammering the same ceiling."
            } else if fadeRisk >= 0.55 {
                action = "Cue a +5% quicker, lighter step rate in the back half of your next run to keep foot strike springy."
            } else {
                action = "Form held cleanly—keep mixing relaxed aerobic miles alongside your sharper speed sessions."
            }

            let brief = ExpertAnalysisBrief(
                expertId: .running,
                title: title,
                headline: headline,
                primaryScore: score,
                primaryScoreLabel: String(format: "%.0f / 100", score),
                tone: tone,
                coachSummary: summaryParts.joined(separator: " "),
                topDrivers: durPred?.topDrivers ?? fadePred?.topDrivers ?? [],
                actionableMove: action,
                usedOnlineAdaptation: (durPred?.usedOnlineAdaptation ?? false) || (stopPred?.usedOnlineAdaptation ?? false)
            )
            return (brief, fadeRisk)

        case .swimming:
            let effPred = artifact?.head(named: "swim_efficiency_score").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: true)
            }
            let recPred = artifact?.head(named: "recovery_boost_prob").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: true)
            }
            let score = effPred?.value ?? 78.0
            let tone: LensAccentTone = score >= 74 ? .bayCyan : (score >= 55 ? .amber : .coral)
            let isMorning = (features["is_morning_swim"] ?? 0.0) > 0.5
            let headline = isMorning
                ? "Economical Morning Swim & Clock Anchor"
                : (score >= 74 ? "Smooth Open-Water Propulsion" : "Choppy Open-Water Effort")

            var parts: [String] = []
            if let dps = features["dps_m_per_cycle"], let sr = features["stroke_rate_cpm"] {
                parts.append(String(format: "Glided %.2f m per stroke cycle at %.0f cycles/min.", dps, sr))
            }
            if let temp = features["water_temp_c"], let hr = features["avg_hr_bpm"] {
                parts.append(String(format: "Heart rate stayed calm at %.0f bpm in %.1f°C water.", hr, temp))
            }
            if isMorning {
                parts.append("Morning daylight immersion pulls your circadian rhythm earlier without taxing tonight's sleep.")
            }

            let action = isMorning
                ? "Keep standalone morning swims in your weekly routine as a low-impact rhythm anchor; rewarm promptly after cold water."
                : "Aim for a morning swim window when shifting bedtime earlier, and focus on long, relaxed hip-driven glide."

            let brief = ExpertAnalysisBrief(
                expertId: .swimming,
                title: title,
                headline: headline,
                primaryScore: score,
                primaryScoreLabel: String(format: "%.0f / 100", score),
                tone: tone,
                coachSummary: parts.isEmpty ? "Clean open-water effort with calm heart-rate control." : parts.joined(separator: " "),
                topDrivers: effPred?.topDrivers ?? recPred?.topDrivers ?? [],
                actionableMove: action,
                usedOnlineAdaptation: (effPred?.usedOnlineAdaptation ?? false) || (recPred?.usedOnlineAdaptation ?? false)
            )
            return (brief, nil)

        case .cycling:
            let durPred = artifact?.head(named: "durability_score").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: true)
            }
            let floorDeltaPred = artifact?.head(named: "next_night_floor_delta_bpm").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: false)
            }
            let hangoverPred = artifact?.head(named: "sleep_hangover_prob").map {
                NeuralInferenceKernel.predict(head: $0, rawFeatures: features, onlineState: onlineState, higherIsBetter: false)
            }
            let score = durPred?.value ?? 75.0
            let deltaFloor = floorDeltaPred?.value ?? 2.0
            let hangoverProb = hangoverPred?.value ?? 0.55
            let tone: LensAccentTone = hangoverProb >= 0.70 ? .amber : (score >= 72 ? .mint : .amber)

            let headline = hangoverProb >= 0.65
                ? "Big Climbing Effort · 48h Recovery Tail"
                : "Controlled Climbing Durability"

            let asc = Int((workout.totalAscentM ?? 0.0).rounded())
            let durMin = Int((workout.durationSec / 60.0).rounded())
            let summary = String(
                format: "%d min with %d m of climbing (avg %.0f bpm). Ride load projects a %+.1f bpm nudge to tonight's sleeping heart rate over the next 24–48 hours.",
                durMin,
                asc,
                features["avg_hr_bpm"] ?? 135.0,
                deltaFloor
            )
            let action = hangoverProb >= 0.65
                ? "Refuel generously with carbohydrates and protein tonight, skip tomorrow's double workouts, and let legs absorb this climb for 48 hours."
                : "Solid climbing economy—keep spinning smooth cadence on steep grades and fuel 60–90 g carbs per hour on rides past 90 minutes."

            let brief = ExpertAnalysisBrief(
                expertId: .cycling,
                title: title,
                headline: headline,
                primaryScore: score,
                primaryScoreLabel: String(format: "%.0f / 100", score),
                tone: tone,
                coachSummary: summary,
                topDrivers: durPred?.topDrivers ?? hangoverPred?.topDrivers ?? [],
                actionableMove: action,
                usedOnlineAdaptation: (durPred?.usedOnlineAdaptation ?? false) || (floorDeltaPred?.usedOnlineAdaptation ?? false)
            )
            return (brief, nil)

        default:
            let brief = ExpertAnalysisBrief(
                expertId: .athleteTwin,
                title: title,
                headline: "Multi-Sport Session Logged",
                primaryScore: 76.0,
                primaryScoreLabel: "76 / 100",
                tone: .mint,
                coachSummary: "Cross-training session contributes cleanly to overall weekly aerobic balance.",
                topDrivers: [],
                actionableMove: "Pair tonight's recovery with steady hydration and a calm pre-bed hour.",
                usedOnlineAdaptation: false
            )
            return (brief, nil)
        }
    }

    private static func buildWorkoutSleepConferenceBrief(
        workout: WorkoutSummaryRow,
        leadDomain: ExpertDomain,
        priorNight: PriorNightSleepJoin?,
        matchingNight: DailyNightRow?,
        stopResult: RunningStopMicrostructureResult?,
        sleepQuality: NeuralHeadPrediction?,
        sleepCrash: NeuralHeadPrediction?,
        profile: PersonalProfileConfig
    ) -> ExpertAnalysisBrief {
        let title = ExpertDomain.sleep.resolvedTitle(profile: profile)
        let quality = sleepQuality?.value
        var notes: [String] = []
        var tone: LensAccentTone = .mint

        if let pn = priorNight {
            if (pn.hrvZscore28d ?? 0.0) <= -0.6 || (pn.nnHrBpm ?? 48.0) > 50.0 {
                tone = .amber
                let floorTxt = pn.nnHrBpm.map { String(format: "%.1f bpm sleeping low", $0) } ?? "elevated overnight heart rate"
                if leadDomain == .running, let stops = stopResult, stops.longBreakCount > 0 {
                    notes.append("Heading in off a \(floorTxt) raises intra-bout cardiac drift and explains why you leaned on \(stops.longBreakCount) recovery walk break\(stops.longBreakCount == 1 ? "" : "s").")
                } else {
                    notes.append("Starting this session off a \(floorTxt) made cardiovascular effort feel steeper than usual.")
                }
            } else if (pn.lemursNadirBinPct ?? 50.0) > 80.0 && leadDomain == .running {
                tone = .amber
                notes.append("Your overnight heart rate bottomed late near wake-up, which makes fast leg turnover fatigue faster.")
            } else {
                notes.append("Strong prior-night recovery backed this session cleanly inside your rested zone.")
            }
        } else {
            notes.append("No worn prior-night sleep logged right before this session—watch tonight's sleeping low and HRV response.")
        }

        if leadDomain == .cycling && (workout.trimpExp ?? 0.0) >= 140.0 {
            tone = .amber
            notes.append("Expect tonight's sleeping heart rate to sit 2–3 bpm higher for 1–2 nights while fuel stores refill.")
        } else if leadDomain == .swimming && (workout.localStartHr ?? 14.0) < 11.0 {
            notes.append("Morning daylight water exposure helps advance tonight's natural sleep timing.")
        } else if (sleepCrash?.value ?? 0.0) >= 0.35 {
            tone = .coral
            notes.append("Multi-day recovery trend is elevated—keep tonight's final pre-bed hour calm and screen-free.")
        }

        let move = leadDomain == .cycling && (workout.trimpExp ?? 0.0) >= 140.0
            ? "Finish dinner early, refuel carbs, and target 7.5+ hours of sleep tonight."
            : "Keep bedtime tension under 30 in the final hour before sleep so tonight's floor settles below 50 bpm."

        return ExpertAnalysisBrief(
            expertId: .sleep,
            title: title,
            headline: tone == .mint ? "Sleep Backed Today's Effort" : "Sleep & Recovery Shaped Effort",
            primaryScore: quality,
            primaryScoreLabel: quality.map { String(format: "%.0f / 100", $0) },
            tone: tone,
            coachSummary: notes.joined(separator: " "),
            topDrivers: sleepQuality?.topDrivers ?? [],
            actionableMove: move,
            usedOnlineAdaptation: sleepQuality?.usedOnlineAdaptation ?? false
        )
    }

    private static func buildWorkoutTwinBrief(
        workout: WorkoutSummaryRow,
        leadDomain: ExpertDomain,
        readiness: NeuralHeadPrediction?,
        overreach: NeuralHeadPrediction?,
        bodyReview: BodyReviewRecord?,
        matchingNight: DailyNightRow?,
        profile: PersonalProfileConfig
    ) -> ExpertAnalysisBrief {
        let title = ExpertDomain.athleteTwin.resolvedTitle(profile: profile)
        let score = readiness?.value ?? 74.0
        let overProb = overreach?.value ?? 0.15

        let tone: LensAccentTone
        let headline: String
        var parts: [String] = []

        if let diag = bodyReview?.doctorDiagnosis, diag.overallRiskTier == .coral {
            tone = .coral
            headline = "Tissue Protection Overrides Load"
            parts.append(diag.expertIntegrationSentence)
        } else if matchingNight?.isPostReturnWindow == true {
            tone = .amber
            headline = "Post-Travel Multi-Sport Pacing"
            parts.append("Inside your post-flight return window—avoid stacking another high-load session for 48 hours.")
        } else if overProb >= 0.45 {
            tone = .amber
            headline = "Cumulative Multi-Sport Load Rising"
            parts.append("Recent sleep and weekly workload are stacking up; balance this effort with an easy swim or rest day next.")
        } else {
            tone = .mint
            headline = "Balanced Multi-Sport Trajectory"
            parts.append("This \(leadDomain == .swimming ? "low-impact swim" : "session") fits cleanly into your multi-sport rhythm without crowding your recovery buffer.")
        }

        if let diag = bodyReview?.doctorDiagnosis, diag.overallRiskTier != .coral {
            parts.append(diag.expertIntegrationSentence)
        }

        let move = bodyReview?.doctorDiagnosis?.nextSessionAdjustment
            ?? (leadDomain == .cycling ? "Follow this ride with passive rest or an easy walk tomorrow rather than a hard double." : "Alternate hard land sessions with easy aerobic days or morning swims to keep multi-sport HRV high.")

        return ExpertAnalysisBrief(
            expertId: .athleteTwin,
            title: title,
            headline: headline,
            primaryScore: score,
            primaryScoreLabel: String(format: "%.0f / 100", score),
            tone: tone,
            coachSummary: parts.joined(separator: " "),
            topDrivers: readiness?.topDrivers ?? [],
            actionableMove: move,
            usedOnlineAdaptation: readiness?.usedOnlineAdaptation ?? false
        )
    }

    private static func arbitrateWorkoutConference(
        leadDomain: ExpertDomain,
        leadBrief: ExpertAnalysisBrief,
        sleepBrief: ExpertAnalysisBrief,
        twinBrief: ExpertAnalysisBrief,
        doctorDiag: SportsDoctorDiagnosis?,
        matchingNight: DailyNightRow?,
        priorNight: PriorNightSleepJoin?,
        workout: WorkoutSummaryRow,
        stopResult: RunningStopMicrostructureResult?,
        sleepCrashProb: Double?,
        twinReadinessScore: Double?,
        profile: PersonalProfileConfig
    ) -> (tier: Int, tone: LensAccentTone, headline: String, summary: String, nextTarget: String) {
        // Tier 1: Sports Doctor Safety Veto
        if let diag = doctorDiag, diag.overallRiskTier == .coral {
            return (
                1,
                .coral,
                "Sports Doctor Priority: \(diag.headline)",
                diag.expertIntegrationSentence,
                diag.nextSessionAdjustment
            )
        }
        // Tier 2: Active Systemic Strain
        if matchingNight?.isStrainTrough == true || (sleepCrashProb ?? 0.0) >= 0.45 {
            return (
                2,
                .coral,
                "Recovery Priority After Strained Stretch",
                "Sleep and \(profile.athleteExpertTitle.lowercased()) signals both point to active fatigue—let this effort be your ceiling until overnight recovery rebounds.",
                "Take an easy recovery day tomorrow and guard 7.5+ calm hours of sleep tonight."
            )
        }
        // Tier 3: Pre-Crash Lock or Post-Travel Shield
        if (matchingNight?.hrvRmssdDiff7d ?? 12.0) < 7.2 || (priorNight?.isPostReturnWindow ?? matchingNight?.isPostReturnWindow ?? false) {
            return (
                3,
                .amber,
                "Protect Your Recovery Buffer Next 48h",
                "Early warning signals are active—keep the next two days smooth, avoid big climbs or double sessions, and prioritize early wind-down.",
                doctorDiag?.nextSessionAdjustment ?? twinBrief.actionableMove
            )
        }
        // Tier 4: Cross-Modal Sleep x Sport Modulation
        if let diag = doctorDiag, diag.overallRiskTier == .amber {
            return (
                4,
                .amber,
                "\(leadBrief.headline) · Watch Flagged Area",
                "\(leadBrief.coachSummary) \(diag.expertIntegrationSentence)",
                diag.nextSessionAdjustment
            )
        }
        if leadDomain == .cycling && (workout.trimpExp ?? 0.0) >= 140.0 {
            return (
                4,
                .amber,
                "Strong Climb · Respect 48h Reload",
                leadBrief.coachSummary,
                leadBrief.actionableMove
            )
        }
        if let s = stopResult, s.fatigueClassification == .centralCardioFatigue || s.fatigueClassification == .peripheralMechanicalFade {
            return (
                4,
                .amber,
                leadBrief.headline,
                "\(leadBrief.coachSummary) \(sleepBrief.coachSummary)",
                leadBrief.actionableMove
            )
        }
        // Tier 5: Baseline Optimization
        let tone: LensAccentTone = (twinReadinessScore ?? 75.0) >= 70.0 ? leadBrief.tone : .amber
        return (
            5,
            tone,
            leadBrief.headline,
            leadBrief.coachSummary,
            doctorDiag?.nextSessionAdjustment ?? leadBrief.actionableMove
        )
    }

    private static func computeWorkoutWhatsImproving(
        domain: ExpertDomain,
        workout: WorkoutSummaryRow,
        allWorkouts: [WorkoutSummaryRow],
        artifact: ExpertModelArtifact?,
        profile: PersonalProfileConfig
    ) -> String {
        switch domain {
        case .running:
            let runs = allWorkouts.filter { $0.subSport == workout.subSport }.sorted { $0.startUtcEpoch < $1.startUtcEpoch }
            if runs.count >= 6 {
                let earlyHr = runs.prefix(runs.count / 2).compactMap(\.avgHrBpm)
                let lateHr = runs.suffix(runs.count / 2).compactMap(\.avgHrBpm)
                if let e = mean(earlyHr), let l = mean(lateHr), l < e - 1.5 {
                    return String(format: "Aerobic efficiency is trending stronger—average running heart rate dropped %.1f bpm from your earlier block to recent sessions.", e - l)
                }
            }
            if let gct = workout.gctMeanMs, let ref = artifact?.referenceDistributions["road_gct_ms"], gct <= ref.p50 {
                return String(format: "Foot-strike quickness (%.0f ms ground contact) beat your personal median of %.0f ms.", gct, ref.p50)
            }
            return "Consistent multi-sport running volume is building stronger aerobic endurance over time."
        case .swimming:
            let swims = allWorkouts.filter { $0.subSport == "open_water_swim" }.sorted { $0.startUtcEpoch < $1.startUtcEpoch }
            if swims.count >= 6 {
                let earlyHr = swims.prefix(swims.count / 2).compactMap(\.avgHrBpm)
                let lateHr = swims.suffix(swims.count / 2).compactMap(\.avgHrBpm)
                if let e = mean(earlyHr), let l = mean(lateHr), l < e - 2.0 {
                    return String(format: "Open-water swim economy has jumped dramatically—swim heart rate fell %.1f bpm while sustaining longer swims.", e - l)
                }
            }
            return "Smooth stroke length and calm cold-water heart-rate control continue trending upward."
        case .cycling:
            let rides = allWorkouts.filter { $0.subSport == "road_cycling" }.sorted { $0.startUtcEpoch < $1.startUtcEpoch }
            if rides.count >= 4 {
                let earlyHr = rides.prefix(rides.count / 2).compactMap(\.avgHrBpm)
                let lateHr = rides.suffix(rides.count / 2).compactMap(\.avgHrBpm)
                if let e = mean(earlyHr), let l = mean(lateHr), l < e - 2.0 {
                    return String(format: "\(profile.cyclingHillsName) climbing fitness is surging—average ride heart rate dropped %.1f bpm on similar climbs.", e - l)
                }
            }
            return "Sustained hill climbing economy is steadily lowering heart-rate cost per climb."
        default:
            return "Consistent multi-sport movement keeps your aerobic base resilient."
        }
    }

    private static func computeWorkoutWhatMattersMost(
        tier: Int,
        domain: ExpertDomain,
        doctorDiag: SportsDoctorDiagnosis?,
        stopResult: RunningStopMicrostructureResult?,
        priorNight: PriorNightSleepJoin?,
        workout: WorkoutSummaryRow,
        leadBrief: ExpertAnalysisBrief
    ) -> String {
        if tier == 1, let diag = doctorDiag {
            return diag.headline
        }
        if domain == .running, let stops = stopResult, stops.longBreakCount > 0 {
            return stops.fatigueClassification.displayLabel.capitalized + " across \(stops.longBreakCount) walk break\(stops.longBreakCount == 1 ? "" : "s")"
        }
        if domain == .cycling && (workout.trimpExp ?? 0.0) >= 140.0 {
            return "48-hour fueling and sleep reload after a big climbing effort"
        }
        if let pn = priorNight, (pn.hrvZscore28d ?? 0.0) <= -0.6 {
            return "Starting off lighter overnight recovery raised today's heart-rate cost"
        }
        return leadBrief.topDrivers.first?.label.capitalized ?? leadBrief.headline
    }

    private static func buildDailySleepSummary(
        snapshot: DailyStateSnapshot,
        qualityScore: Double,
        predictedFloor: Double?,
        crashProb: Double
    ) -> String {
        var parts: [String] = []
        if let nn = snapshot.nnHrBpm.finiteOrNil, let hrv = snapshot.hrvMeanMs.finiteOrNil {
            parts.append(String(format: "Sleeping low settled at %.1f bpm with %.0f ms overnight HRV (sleep quality %.0f/100).", nn, hrv, qualityScore))
        } else {
            parts.append(String(format: "Sleep quality scored %.0f/100.", qualityScore))
        }
        if let pred = predictedFloor.finiteOrNil {
            parts.append(String(format: "Tonight's sleeping low projects near %.1f bpm.", pred))
        }
        if crashProb >= 0.35 {
            parts.append("Elevated 3-day strain signal calls for calm evening wind-down.")
        }
        return parts.joined(separator: " ")
    }

    private static func buildDailySleepAction(snapshot: DailyStateSnapshot, crashProb: Double) -> String {
        if (snapshot.onsetStress60mMean ?? 0.0) >= 35.0 || crashProb >= 0.35 {
            return "Start a 20-minute screen-free wind-down with slow breathing 60 minutes before bed to drop bedtime tension under 30."
        }
        if (snapshot.lateC3C5RemMin ?? 45.0) < 22.0 && (snapshot.asleepMin ?? 450.0) < 375.0 {
            return "Protect an extra 60–90 minutes of sleep tonight so late-night REM cycles complete cleanly."
        }
        if (snapshot.pdlmoHr ?? 22.0) > 22.5 {
            return "Dim indoor lights at 10 PM and grab 30 minutes of bright outdoor morning light to hold your body clock steady."
        }
        return "Keep your pre-bed hour relaxed and aim for a consistent 7.5+ hour window tonight."
    }

    private static func computeDailyWhatsImproving(allNights: [DailyNightRow], currentBioDate: String) -> String {
        let worn = allNights.filter { $0.bioDate <= currentBioDate && $0.hasMainSleep }
        guard worn.count >= 14 else {
            return "Building your personal sleep and recovery baseline with every worn night."
        }
        let recent7 = worn.suffix(7)
        let prior7 = worn.dropLast(7).suffix(7)
        if let rHrv = mean(recent7.compactMap(\.inSleepHrvMean)),
           let pHrv = mean(prior7.compactMap(\.inSleepHrvMean)),
           rHrv > pHrv + 2.5 {
            return String(format: "7-day average overnight HRV climbed +%.1f ms versus the prior week (%.0f ms).", rHrv - pHrv, rHrv)
        }
        if let rFloor = mean(recent7.compactMap(\.nnHrBpm)),
           let pFloor = mean(prior7.compactMap(\.nnHrBpm)),
           rFloor < pFloor - 0.8 {
            return String(format: "7-day sleeping heart-rate floor cooled %.1f bpm lower than the prior week (%.1f bpm).", pFloor - rFloor, rFloor)
        }
        let under50Pct = 100.0 * Double(recent7.filter { ($0.nnHrBpm ?? 99.0) < 50.0 }.count) / Double(recent7.count)
        return String(format: "%.0f%% of your last 7 worn nights settled inside your calm under-50 bpm zone.", under50Pct)
    }

    // MARK: - Persistence Coding Helpers

    public static func decodePayload(from record: ExpertOnlineStateRecord?, expertId: String) -> ExpertOnlineStatePayload {
        guard let rec = record,
              let data = rec.stateJson.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(ExpertOnlineStatePayload.self, from: data) else {
            return ExpertOnlineStatePayload(expertId: expertId)
        }
        return decoded
    }

    private static func persistPayload(
        _ payload: ExpertOnlineStatePayload,
        repository: CorosRepository
    ) async throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        let jsonStr = String(data: data, encoding: .utf8) ?? "{}"
        let record = ExpertOnlineStateRecord(
            expertId: payload.expertId,
            stateJson: jsonStr,
            sampleCount: payload.sampleCount,
            lastTargetDate: payload.lastTargetDate,
            updatedAtEpoch: payload.updatedAtEpoch
        )
        try await repository.upsertExpertOnlineState(record)
    }

    private static func mean(_ arr: [Double]) -> Double? {
        guard !arr.isEmpty else { return nil }
        return (arr.reduce(0.0, +) / Double(arr.count)).finiteOrNil
    }
}
