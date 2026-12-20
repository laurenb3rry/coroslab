import Foundation

// MARK: - Sports Doctor Clinical Diagnostic Engine (Section 2.8 + v10_research_sports_med.md)

/// Pure-Swift clinical sports-medicine synthesizer combining:
/// 1. Interactive Front + Back Body Review region selections (side-aware, sore vs sharp),
/// 2. Unilateral vs bilateral asymmetry detection,
/// 3. 14-day Bayesian & review-history recurrence escalation,
/// 4. Sport-specific 1-Hz telemetry features & Running Stop Microstructure,
/// 5. Prior-night sleep/HRV context,
/// 6. Clinical diagnostic rules from `experts_weights.*.json` (`sports_doctor_graph.rules`).
public enum SportsDoctorEngine: Sendable {

    private static let highRiskBsiBaseGroups: Set<String> = ["shin", "hip_flexor", "ankle_foot"]

    public static func diagnose(
        workout: WorkoutSummaryRow,
        frontRegions: [BodyRegionSelection],
        backRegions: [BodyRegionSelection],
        priorNight: PriorNightSleepJoin?,
        stopMicrostructure: RunningStopMicrostructureResult?,
        extractedFeatures: [String: Double],
        recentReviews: [BodyReviewRecord] = [],
        sorenessPriors: [String: BayesianSorenessPrior] = [:],
        graph: SportsDoctorGraphSpec = ExpertWeightsStore.current.sportsDoctorGraph,
        nowEpoch: Int64 = Int64(Date().timeIntervalSince1970)
    ) -> SportsDoctorDiagnosis {
        let allSelections = frontRegions + backRegions
        let sportGroup = BodyReviewEligibility.canonicalSportGroup(sport: workout.sport, subSport: workout.subSport)

        // Zero-soreness positive resilience diagnosis
        if allSelections.isEmpty {
            return buildAllClearDiagnosis(
                workout: workout,
                sportGroup: sportGroup,
                priorNight: priorNight,
                stopMicrostructure: stopMicrostructure,
                nowEpoch: nowEpoch
            )
        }

        // Enrich feature dictionary with live stop/sleep signals for condition matching
        var features = extractedFeatures
        if let stops = stopMicrostructure {
            features["short_stop_count_le30s"] = Double(stops.shortStopCount)
            features["long_break_count_gt30s"] = Double(stops.longBreakCount)
            features["total_stopped_sec"] = stops.totalStoppedSec
            features["pause_ratio_pct"] = stops.stoppedPctOfElapsed
            if let v = stops.meanHrr30Bpm { features["mean_hrr30_bpm"] = v }
            if let v = stops.meanPostStopGctDeltaMs { features["post_stop_gct_delta_ms"] = v }
            if let v = stops.meanPostStopEfDeltaPct { features["post_stop_ef_delta_pct"] = v }
            if let v = stops.withinBoutEfDriftPct { features["within_bout_ef_drift_pct"] = v }
        }
        if let pn = priorNight {
            if let v = pn.nnHrBpm { features["prior_nn_hr_bpm"] = v }
            if let v = pn.hrvZscore28d {
                features["prior_hrv_zscore_28d"] = v
                features["prior_night_hrv_z28"] = v
            }
            if let v = pn.lemursNadirBinPct { features["prior_lemurs_nadir_pct"] = v }
            if let v = pn.sleepDebt3dMin { features["prior_sleep_debt_3d_min"] = v }
            if let v = pn.hrHrvAntiphaseR { features["prior_antiphase_r"] = v }
        }

        // Group selections by baseGroup to compute asymmetry, sharpest severity, and 14d recurrence
        struct GroupContext {
            let baseGroup: String
            let selections: [BodyRegionSelection]
            let isUnilateral: Bool
            let hasSharp: Bool
            let priorCount14d: Int
            let isRecurring: Bool
            let regionLabels: [String]
            let friendlyAreaPhrase: String
        }

        let groupedRaw = Dictionary(grouping: allSelections, by: \.baseGroup)
        var contextsByGroup: [String: GroupContext] = [:]
        let windowSec = Int64(max(1, graph.recurrenceWindowDays)) * 86_400
        let cutoffEpoch = nowEpoch - windowSec
        let escalationPriorCount = max(1, graph.recurrenceEscalationThreshold - 1)

        for (baseGroup, sels) in groupedRaw {
            let sides = Set(sels.map(\.side))
            let hasLeft = sides.contains(.left)
            let hasRight = sides.contains(.right)
            let isUnilateral = (hasLeft != hasRight) && !sides.contains(.center)
            let hasSharp = sels.contains { $0.isSharp }

            // Count prior workouts within recurrence window touching the same baseGroup
            var priorReviewIds = Set<String>()
            for rev in recentReviews where rev.workoutId != workout.workoutId && rev.completedAtEpoch >= cutoffEpoch && rev.completedAtEpoch <= nowEpoch {
                if rev.allRegions.contains(where: { $0.baseGroup == baseGroup }) {
                    priorReviewIds.insert(rev.workoutId)
                }
            }
            let priorFromPriors = sorenessPriors["\(sportGroup):\(baseGroup)"]?
                .eventsWithin(days: graph.recurrenceWindowDays, of: nowEpoch) ?? 0
            let priorCount = max(priorReviewIds.count, priorFromPriors)
            let isRecurring = priorCount >= escalationPriorCount

            let labels = sels.map(\.displayName).sorted()
            let baseName = CanonicalBodyRegion.baseGroupDisplayName(baseGroup)
            let friendlyArea: String
            if hasLeft && hasRight {
                friendlyArea = "both \(baseName.lowercased())s"
            } else if hasLeft {
                friendlyArea = "left \(baseName.lowercased())"
            } else if hasRight {
                friendlyArea = "right \(baseName.lowercased())"
            } else {
                friendlyArea = baseName.lowercased()
            }

            contextsByGroup[baseGroup] = GroupContext(
                baseGroup: baseGroup,
                selections: sels,
                isUnilateral: isUnilateral,
                hasSharp: hasSharp,
                priorCount14d: priorCount,
                isRecurring: isRecurring,
                regionLabels: labels,
                friendlyAreaPhrase: friendlyArea
            )
        }

        let selectedGroups = Set(contextsByGroup.keys)
        let sleepStrained = isSleepRecoveryStrained(priorNight: priorNight)

        // Score all sport-compatible rules in graph.rules
        struct ScoredCandidate {
            let score: Double
            let primaryGroup: String
            let finding: ClinicalFinding
            let evidenceTags: [String]
        }

        let sportTags = matchingSportTags(sport: workout.sport, subSport: workout.subSport, sportGroup: sportGroup)
        var bestByGroup: [String: ScoredCandidate] = [:]

        for rule in graph.rules {
            let ruleSports = Set(rule.sports.map { $0.lowercased() })
            if !ruleSports.isEmpty && ruleSports.isDisjoint(with: sportTags) {
                continue
            }
            let reqGroups = Set(rule.requiredBaseGroups)
            let matchedReq = reqGroups.intersection(selectedGroups)
            guard !matchedReq.isEmpty else { continue }

            // Prefer rules where all required groups are satisfied
            let allReqSatisfied = matchedReq.count == reqGroups.count
            let secGroups = Set(rule.secondaryBaseGroups)
            let matchedSec = secGroups.intersection(selectedGroups)

            // Evaluate telemetry conditions
            var condScore = 0.0
            var matchedEvidenceSnippets: [String] = []
            var evidenceTags: [String] = []
            for cond in rule.telemetryConditions {
                if let val = features[cond.feature].finiteOrNil,
                   evaluateCondition(value: val, op: cond.op, threshold: cond.threshold) {
                    condScore += cond.weight
                    let rendered = renderTemplate(cond.evidenceTemplate, features: features)
                    if !rendered.isEmpty {
                        matchedEvidenceSnippets.append(rendered)
                    }
                    if let tag = compactTag(for: cond.feature, value: val) {
                        evidenceTags.append(tag)
                    }
                }
            }

            guard let primaryGroup = rule.requiredBaseGroups.first(where: { contextsByGroup[$0] != nil }),
                  let ctx = contextsByGroup[primaryGroup] else {
                continue
            }

            let anySharpInMatched = matchedReq.union(matchedSec).contains { contextsByGroup[$0]?.hasSharp == true }
            let anyRecurringInMatched = matchedReq.union(matchedSec).contains { contextsByGroup[$0]?.isRecurring == true }
            let anyUnilateralInMatched = matchedReq.union(matchedSec).contains { contextsByGroup[$0]?.isUnilateral == true }

            var score = Double(matchedReq.count) * (allReqSatisfied ? 2.5 : 1.2)
            score += Double(matchedSec.count) * 0.75
            score += condScore
            if rule.asymmetrySensitive && anyUnilateralInMatched { score += 0.65 }
            if anyRecurringInMatched { score += 0.85 }
            if anySharpInMatched { score += 0.50 }

            // Compute escalated clinical risk tier
            var tier = rule.baseRiskTier
            if anySharpInMatched && rule.severityEscalationOnSharp {
                tier = tier.escalated
            }
            if anyRecurringInMatched {
                tier = tier.escalated
                evidenceTags.append("RECURRING 14D")
            }
            if sleepStrained && (tier == .amber || anySharpInMatched || anyRecurringInMatched) {
                tier = tier.escalated
            } else if sleepStrained && tier == .green {
                tier = .amber
            }
            if sportGroup == "running" && anySharpInMatched && !matchedReq.isDisjoint(with: highRiskBsiBaseGroups) {
                tier = .coral
                evidenceTags.append("BONE STRESS SCREEN")
            }

            // Build evidence phrase & polish mechanism
            let evidenceText: String
            if !matchedEvidenceSnippets.isEmpty {
                evidenceText = joinEvidenceSnippets(matchedEvidenceSnippets)
            } else {
                evidenceText = fallbackSessionEvidence(workout: workout, sportGroup: sportGroup, stopMicrostructure: stopMicrostructure)
            }

            var mechanism = rule.physiologicalMechanism.replacingOccurrences(of: "{evidence}", with: evidenceText)
            mechanism = normalizeSentenceSpacing(mechanism)
            if anyUnilateralInMatched && rule.asymmetrySensitive {
                mechanism += " Because this showed up on one side (\(ctx.friendlyAreaPhrase)), pay attention to left-right symmetry rather than brushing it off as even workout stiffness."
                evidenceTags.append("ONE-SIDED")
            }
            if anyRecurringInMatched {
                mechanism += " This same zone has flagged repeatedly over the last \(graph.recurrenceWindowDays) days, pointing to cumulative tissue load."
            }
            if sleepStrained {
                mechanism += " Lower overnight recovery heading into this session also reduces tissue resilience."
                evidenceTags.append("STRAINED SLEEP")
            }

            var differential = rule.differentialCheck
            if anySharpInMatched {
                differential = "You marked sharp pain here—treat this with extra caution over routine muscle tightness. " + differential
                evidenceTags.append("SHARP PAIN")
            }

            let matchedRegionLabels = matchedReq.union(matchedSec)
                .compactMap { contextsByGroup[$0]?.regionLabels }
                .flatMap { $0 }
                .sorted()

            var redFlag = rule.redFlagWatch
            if sportGroup == "running" && anySharpInMatched && !matchedReq.isDisjoint(with: highRiskBsiBaseGroups) {
                redFlag = "Zero-tolerance bone-stress rule: stop running immediately if pain is pinpoint on bone, hurts when hopping on one leg, or aches at night, and get a sports-medicine evaluation."
            }

            let finding = ClinicalFinding(
                ruleId: rule.ruleId,
                regionLabels: matchedRegionLabels.isEmpty ? ctx.regionLabels : matchedRegionLabels,
                riskTier: tier,
                isUnilateral: anyUnilateralInMatched,
                isRecurring: anyRecurringInMatched,
                headline: rule.headline,
                mechanism: mechanism,
                differentialCheck: differential,
                recoveryProtocol: rule.recoveryProtocol,
                nextSessionAdjustment: rule.nextSessionAdjustment,
                redFlagWatch: redFlag
            )

            let candidate = ScoredCandidate(
                score: score,
                primaryGroup: primaryGroup,
                finding: finding,
                evidenceTags: deduplicatePreservingOrder(evidenceTags)
            )
            if let existing = bestByGroup[primaryGroup] {
                if candidate.score > existing.score {
                    bestByGroup[primaryGroup] = candidate
                }
            } else {
                bestByGroup[primaryGroup] = candidate
            }
        }

        // Ensure every selected baseGroup is represented (fallback synthesis if not covered by rules)
        for (baseGroup, ctx) in contextsByGroup where bestByGroup[baseGroup] == nil {
            let fallbackFinding = buildFallbackFinding(
                baseGroup: baseGroup,
                regionLabels: ctx.regionLabels,
                friendlyArea: ctx.friendlyAreaPhrase,
                isUnilateral: ctx.isUnilateral,
                isRecurring: ctx.isRecurring,
                hasSharp: ctx.hasSharp,
                sleepStrained: sleepStrained,
                workout: workout,
                sportGroup: sportGroup,
                stopMicrostructure: stopMicrostructure
            )
            bestByGroup[baseGroup] = ScoredCandidate(
                score: ctx.hasSharp ? 2.0 : 1.0,
                primaryGroup: baseGroup,
                finding: fallbackFinding,
                evidenceTags: ctx.hasSharp ? ["SHARP PAIN"] : []
            )
        }

        // Rank findings by risk tier (coral > amber > green), then score
        let ranked = bestByGroup.values.sorted { lhs, rhs in
            if lhs.finding.riskTier != rhs.finding.riskTier {
                return lhs.finding.riskTier > rhs.finding.riskTier
            }
            return lhs.score > rhs.score
        }

        let primary = ranked[0]
        let secondaryCandidates = Array(ranked.dropFirst().prefix(3))
        let secondaryFindings = secondaryCandidates.map(\.finding)

        let overallRisk = ranked.map(\.finding.riskTier).max() ?? primary.finding.riskTier

        // Aggregate evidence tags (deduplicated, max 5)
        var allTags: [String] = []
        var seenTags = Set<String>()
        for cand in [primary] + secondaryCandidates {
            for tag in cand.evidenceTags where seenTags.insert(tag).inserted {
                allTags.append(tag)
            }
        }
        if allTags.isEmpty {
            allTags = buildDefaultEvidenceTags(workout: workout, sportGroup: sportGroup, stopMicrostructure: stopMicrostructure)
        }

        // Aggregate deduplicated recovery protocol (max 4 bullets)
        var protocolSteps: [String] = []
        var seenSteps = Set<String>()
        for f in [primary.finding] + secondaryFindings {
            for step in f.recoveryProtocol where seenSteps.insert(step).inserted {
                protocolSteps.append(step)
                if protocolSteps.count >= 4 { break }
            }
            if protocolSteps.count >= 4 { break }
        }

        // Synthesize cohesive multi-region clinical summary & Page 0 expertIntegrationSentence
        let areaNames = ranked.compactMap { contextsByGroup[$0.primaryGroup]?.friendlyAreaPhrase }
        let joinedAreas = naturalList(areaNames)

        let clinicalSummary: String
        if secondaryFindings.isEmpty {
            clinicalSummary = primary.finding.mechanism
        } else {
            clinicalSummary = "Primary focus is your \(joinedAreas): \(primary.finding.mechanism)"
        }

        let integrationSentence = buildExpertIntegrationSentence(
            overallRisk: overallRisk,
            joinedAreas: joinedAreas,
            primary: primary.finding,
            hasSharp: allSelections.contains { $0.isSharp },
            anyRecurring: ranked.contains { $0.finding.isRecurring }
        )

        let redFlag = ranked.compactMap(\.finding.redFlagWatch).first(where: { !$0.isEmpty })

        return SportsDoctorDiagnosis(
            generatedAtEpoch: nowEpoch,
            overallRiskTier: overallRisk,
            headline: primary.finding.headline,
            clinicalSummary: clinicalSummary,
            expertIntegrationSentence: integrationSentence,
            primaryFinding: primary.finding,
            secondaryFindings: secondaryFindings,
            telemetryEvidenceTags: Array(allTags.prefix(5)),
            recoveryProtocol: protocolSteps,
            nextSessionAdjustment: primary.finding.nextSessionAdjustment,
            redFlagWatch: overallRisk == .green && !allSelections.contains(where: \.isSharp) ? nil : redFlag
        )
    }

    // MARK: - Zero-Soreness Positive Resilience Diagnosis

    private static func buildAllClearDiagnosis(
        workout: WorkoutSummaryRow,
        sportGroup: String,
        priorNight: PriorNightSleepJoin?,
        stopMicrostructure: RunningStopMicrostructureResult?,
        nowEpoch: Int64
    ) -> SportsDoctorDiagnosis {
        let durMin = Int((workout.durationSec / 60.0).rounded())
        let sessionDesc: String
        switch sportGroup {
        case "running":
            let mi = (workout.distanceM ?? 0.0) / 1609.344
            let asc = Int((workout.totalAscentM ?? 0.0).rounded())
            if mi >= 0.5 && asc >= 80 {
                sessionDesc = String(format: "%.1f miles and %d m of climbing", mi, asc)
            } else if mi >= 0.5 {
                sessionDesc = String(format: "%.1f miles (%d min)", mi, durMin)
            } else {
                sessionDesc = "\(durMin) minutes of running"
            }
        case "swimming":
            let yds = Int(((workout.distanceM ?? 0.0) * 1.09361).rounded())
            if let tempC = workout.swimWaterTempC ?? workout.avgTempC {
                sessionDesc = String(format: "%d yd (%d min) in %.1f°C water", yds, durMin, tempC)
            } else {
                sessionDesc = "\(durMin) minutes in the water"
            }
        case "cycling":
            let mi = (workout.distanceM ?? 0.0) / 1609.344
            let asc = Int((workout.totalAscentM ?? 0.0).rounded())
            sessionDesc = String(format: "%.1f miles and %d m of climbing", mi, asc)
        default:
            sessionDesc = "\(durMin) minutes of training"
        }

        let stopBonus: String
        if let stops = stopMicrostructure, stops.longBreakCount > 0 {
            stopBonus = " Your pacing breaks protected leg spring without leaving localized hot spots."
        } else {
            stopBonus = ""
        }

        let sleepBonus: String
        if let pn = priorNight, (pn.hrvZscore28d ?? 0.0) < -0.6 {
            sleepBonus = " Even coming off a lighter recovery night, your joints and muscles held form cleanly."
        } else {
            sleepBonus = ""
        }

        let mechanism = "Zero sore or painful areas logged after \(sessionDesc).\(stopBonus)\(sleepBonus) Your musculoskeletal load tolerance matched today's demand cleanly."
        let finding = ClinicalFinding(
            ruleId: "all_clear_resilience",
            regionLabels: ["Full Body Clear"],
            riskTier: .green,
            isUnilateral: false,
            isRecurring: false,
            headline: "Body Cleared Load Cleanly",
            mechanism: mechanism,
            differentialCheck: "No joint, tendon, or muscle warning flags reported. Mild whole-body tiredness over the next 24 hours is normal training adaptation.",
            recoveryProtocol: [
                "Rehydrate and pair carbohydrates with protein within 60 minutes.",
                "Protect 7.5+ hours of calm sleep tonight to lock in today's adaptation.",
            ],
            nextSessionAdjustment: "Full green light for your next planned session—let overnight heart rate and HRV guide intensity tomorrow.",
            redFlagWatch: nil
        )

        return SportsDoctorDiagnosis(
            generatedAtEpoch: nowEpoch,
            overallRiskTier: .green,
            headline: "Body Cleared Load Cleanly",
            clinicalSummary: mechanism,
            expertIntegrationSentence: "Body check came back completely clear—your muscles and joints absorbed \(sessionDesc) with zero lingering hot spots.",
            primaryFinding: finding,
            secondaryFindings: [],
            telemetryEvidenceTags: ["ALL CLEAR", "\(durMin) MIN LOAD"],
            recoveryProtocol: finding.recoveryProtocol,
            nextSessionAdjustment: finding.nextSessionAdjustment,
            redFlagWatch: nil
        )
    }

    // MARK: - Fallback Rule Synthesis & Formatting Helpers

    private static func buildFallbackFinding(
        baseGroup: String,
        regionLabels: [String],
        friendlyArea: String,
        isUnilateral: Bool,
        isRecurring: Bool,
        hasSharp: Bool,
        sleepStrained: Bool,
        workout: WorkoutSummaryRow,
        sportGroup: String,
        stopMicrostructure: RunningStopMicrostructureResult?
    ) -> ClinicalFinding {
        let areaTitle = CanonicalBodyRegion.baseGroupDisplayName(baseGroup)
        var tier: ClinicalRiskTier = hasSharp ? .coral : .amber
        if isRecurring || (sleepStrained && hasSharp) {
            tier = .coral
        } else if !hasSharp && !isRecurring && !isUnilateral && !sleepStrained {
            tier = .green
        }
        let evidence = fallbackSessionEvidence(workout: workout, sportGroup: sportGroup, stopMicrostructure: stopMicrostructure)
        var mech = "Your \(friendlyArea) absorbed concentrated mechanical work during \(evidence)."
        if isUnilateral {
            mech += " Single-sided soreness points toward subtle left-right loading asymmetry."
        }
        if isRecurring {
            mech += " Repeated flags here over the last two weeks point to accumulating local stress."
        }

        return ClinicalFinding(
            ruleId: "fallback_\(sportGroup)_\(baseGroup)",
            regionLabels: regionLabels,
            riskTier: tier,
            isUnilateral: isUnilateral,
            isRecurring: isRecurring,
            headline: "\(areaTitle) Local Load Response",
            mechanism: mech,
            differentialCheck: hasSharp
                ? "Sharp localized pain warrants unloading rather than pushing through."
                : "Broad stiffness that warms up and settles within 24 hours reflects routine training load; lingering focal soreness calls for an extra recovery day.",
            recoveryProtocol: [
                "Use gentle mobility, light isometric holds, and full hydration today.",
                "Protect 7.5+ hours of calm sleep tonight to accelerate local tissue repair.",
            ],
            nextSessionAdjustment: tier == .coral
                ? "Rest the irritated area from heavy loading for 48–72 hours and switch to pain-free cross-training."
                : "Ease volume by 20% on your next session and re-check comfort during warm-up.",
            redFlagWatch: tier == .coral
                ? "Stop provocative loading and consult a sports medicine clinician if sharp pain persists at rest or worsens over the next 24–48 hours."
                : nil
        )
    }

    private static func buildExpertIntegrationSentence(
        overallRisk: ClinicalRiskTier,
        joinedAreas: String,
        primary: ClinicalFinding,
        hasSharp: Bool,
        anyRecurring: Bool
    ) -> String {
        switch overallRisk {
        case .coral:
            let qualifier = hasSharp ? "sharp soreness" : (anyRecurring ? "recurring soreness" : "high-load soreness")
            return "Sports Doctor flagged \(qualifier) in your \(joinedAreas) (\(primary.headline.lowercased()))—\(lowercaseFirst(primary.nextSessionAdjustment))"
        case .amber:
            return "Body check noted \(joinedAreas) load (\(primary.headline.lowercased()))—\(lowercaseFirst(primary.nextSessionAdjustment))"
        case .green:
            return "Body check logged mild \(joinedAreas) work consistent with normal adaptation—\(lowercaseFirst(primary.nextSessionAdjustment))"
        }
    }

    private static func matchingSportTags(sport: String, subSport: String, sportGroup: String) -> Set<String> {
        // Keep subSport exact (e.g. trail_run vs road_run) while allowing generic group-level rules ("running"/"swimming"/"cycling").
        [sport.lowercased(), subSport.lowercased(), sportGroup.lowercased()]
    }

    private static func isSleepRecoveryStrained(priorNight: PriorNightSleepJoin?) -> Bool {
        guard let pn = priorNight else { return false }
        if (pn.hrvZscore28d ?? 0.0) <= -0.75 { return true }
        if (pn.lemursNadirBinPct ?? 0.0) > 80.0 { return true }
        if (pn.sleepDebt3dMin ?? 0.0) >= 250.0 { return true }
        return false
    }

    private static func evaluateCondition(value: Double, op: String, threshold: Double) -> Bool {
        guard value.isFinite, threshold.isFinite else { return false }
        switch op.lowercased() {
        case "gte", ">=": return value >= threshold
        case "gt", ">": return value > threshold
        case "lte", "<=": return value <= threshold
        case "lt", "<": return value < threshold
        case "eq", "==": return abs(value - threshold) <= 1e-6
        case "abs_gte": return abs(value) >= threshold
        default: return false
        }
    }

    /// Formats Python-style placeholders `{feature}`, `{feature:+.1f}`, `{feature:.0f}`, `{feature:.2f}`.
    public static func renderTemplate(_ template: String, features: [String: Double]) -> String {
        var result = ""
        var idx = template.startIndex
        while idx < template.endIndex {
            if template[idx] == "{",
               let close = template[idx...].firstIndex(of: "}") {
                let inner = String(template[template.index(after: idx)..<close])
                let parts = inner.split(separator: ":", maxSplits: 1)
                let key = String(parts[0])
                let fmt = parts.count > 1 ? String(parts[1]) : ".1f"
                if let val = features[key].finiteOrNil {
                    result += formatNumber(val, spec: fmt)
                } else {
                    result += "--"
                }
                idx = template.index(after: close)
            } else {
                result.append(template[idx])
                idx = template.index(after: idx)
            }
        }
        return result
    }

    private static func formatNumber(_ value: Double, spec: String) -> String {
        switch spec {
        case "+.1f": return String(format: "%+.1f", value)
        case ".1f": return String(format: "%.1f", value)
        case "+.0f": return String(format: "%+.0f", value)
        case ".0f": return String(format: "%.0f", value)
        case "+.2f": return String(format: "%+.2f", value)
        case ".2f": return String(format: "%.2f", value)
        default: return String(format: "%.1f", value)
        }
    }

    private static func compactTag(for feature: String, value: Double) -> String? {
        switch feature {
        case "gct_drift_pct", "gct_speed_adj_drift_pct":
            return String(format: "GCT %+.1f%%", value)
        case "long_break_count_gt30s":
            return String(format: "%.0f WALK BREAKS", value)
        case "ascent_m":
            return String(format: "+%.0f M CLIMB", value)
        case "descent_m":
            return String(format: "-%.0f M DESCENT", value)
        case "cadence_spm":
            return String(format: "%.0f SPM", value)
        case "cadence_drift_pct":
            return String(format: "CADENCE %+.1f%%", value)
        case "vertical_ratio_pct":
            return String(format: "BOUNCE %.1f%%", value)
        case "water_temp_c":
            return String(format: "%.1f°C WATER", value)
        case "dps_m_per_cycle":
            return String(format: "DPS %.2f M", value)
        case "duration_min":
            return String(format: "%.0f MIN", value)
        case "distance_mi":
            return String(format: "%.1f MI", value)
        case "is_track_run":
            return "TRACK SPEED"
        case "is_trail_run":
            return "TRAIL TERRAIN"
        case "is_open_water":
            return "OPEN WATER"
        default:
            return nil
        }
    }

    private static func buildDefaultEvidenceTags(
        workout: WorkoutSummaryRow,
        sportGroup: String,
        stopMicrostructure: RunningStopMicrostructureResult?
    ) -> [String] {
        var tags: [String] = []
        let durMin = Int((workout.durationSec / 60.0).rounded())
        tags.append("\(durMin) MIN")
        if let asc = workout.totalAscentM.finiteOrNil, asc >= 60 {
            tags.append(String(format: "+%.0f M CLIMB", asc))
        }
        if let stops = stopMicrostructure, stops.longBreakCount > 0 {
            tags.append("\(stops.longBreakCount) WALK BREAKS")
        }
        if sportGroup == "swimming", let temp = (workout.swimWaterTempC ?? workout.avgTempC).finiteOrNil {
            tags.append(String(format: "%.1f°C WATER", temp))
        }
        return tags
    }

    private static func fallbackSessionEvidence(
        workout: WorkoutSummaryRow,
        sportGroup: String,
        stopMicrostructure: RunningStopMicrostructureResult?
    ) -> String {
        let durMin = Int((workout.durationSec / 60.0).rounded())
        switch sportGroup {
        case "running":
            let mi = (workout.distanceM ?? 0.0) / 1609.344
            let asc = Int((workout.totalAscentM ?? 0.0).rounded())
            if let stops = stopMicrostructure, stops.longBreakCount > 0, asc >= 80 {
                return String(format: "you covered %.1f miles with %d m of climbing and %d walk breaks", mi, asc, stops.longBreakCount)
            }
            if asc >= 80 {
                return String(format: "you handled %.1f miles across %d m of rolling terrain", mi, asc)
            }
            return String(format: "you logged %.1f miles over %d minutes", max(0.5, mi), durMin)
        case "swimming":
            if let temp = (workout.swimWaterTempC ?? workout.avgTempC).finiteOrNil {
                return String(format: "you swam %d continuous minutes in %.1f°C water", durMin, temp)
            }
            return "you swam \(durMin) minutes"
        case "cycling":
            let asc = Int((workout.totalAscentM ?? 0.0).rounded())
            let mi = (workout.distanceM ?? 0.0) / 1609.344
            return String(format: "you rode %.1f miles with %d m of climbing over %d minutes", mi, asc, durMin)
        default:
            return "today's \(durMin)-minute session"
        }
    }

    private static func joinEvidenceSnippets(_ snippets: [String]) -> String {
        let clean = snippets.prefix(3).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !clean.isEmpty else { return "" }
        if clean.count == 1 { return clean[0] }
        if clean.count == 2 {
            let second = clean[1]
            if second.lowercased().hasPrefix("with ") {
                return "\(clean[0]), \(second)"
            }
            return "\(clean[0]) and \(second)"
        }
        return "\(clean[0]), \(clean[1]), and \(clean[2])"
    }

    private static func naturalList(_ items: [String]) -> String {
        let unique = deduplicatePreservingOrder(items)
        switch unique.count {
        case 0: return "selected areas"
        case 1: return unique[0]
        case 2: return "\(unique[0]) and \(unique[1])"
        default: return unique.dropLast().joined(separator: ", ") + ", and " + (unique.last ?? "")
        }
    }

    private static func deduplicatePreservingOrder(_ items: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for item in items where seen.insert(item).inserted {
            out.append(item)
        }
        return out
    }

    private static func normalizeSentenceSpacing(_ text: String) -> String {
        text
            .replacingOccurrences(of: "  ", with: " ")
            .replacingOccurrences(of: " ,", with: ",")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func lowercaseFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        if text.hasPrefix("STOP ") || text.hasPrefix("Do NOT") { return text }
        return first.lowercased() + text.dropFirst()
    }
}
