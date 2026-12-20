import SwiftUI
import CorosLabCore

// MARK: - Off-Main-Thread Prepared Detail Snapshot (Sendable)

private struct PreparedWorkoutDetail: Sendable {
    let record: WorkoutInspectionRecord
    let topoModel: TopoPathModel
    let waveSeries: WorkoutWaveSeries
    let drift: CardiacDriftCurveResult?
    let biomech: RunningBiomechanicsResult?
    let stopMicrostructure: RunningStopMicrostructureResult?
    let baySwim: BaySwimMetricsResult?
    let cyclingRecovery: CyclingRecoveryResult?
    let brief: WorkoutPhysiologyBrief

    static func compute(
        record: WorkoutInspectionRecord,
        nowEpoch: Int64
    ) -> PreparedWorkoutDetail {
        let summary = record.summary
        let subType = SportSubType(rawValue: summary.subSport) ?? .other
        let decodedPoints: [GPSPoint]
        if let poly = summary.polyline5, !poly.isEmpty {
            decodedPoints = Polyline5.decode(poly)
        } else {
            decodedPoints = []
        }

        let drift: CardiacDriftCurveResult?
        let biomech: RunningBiomechanicsResult?
        let stopMicrostructure: RunningStopMicrostructureResult?
        let baySwim: BaySwimMetricsResult?
        if let tel = record.telemetry1Hz, tel.count > 0 {
            drift = ActivityAnalyticsEngine.computeCardiacDriftCurve(telemetry: tel, subSport: subType)
            if subType == .roadRun || subType == .trackRun {
                biomech = ActivityAnalyticsEngine.computeRunningBiomechanics(telemetry: tel, subSport: subType)
            } else {
                biomech = nil
            }
            if BodyReviewEligibility.isRunningWorkout(sport: summary.sport, subSport: summary.subSport) {
                stopMicrostructure = RunningStopMicrostructureEngine.analyze(
                    telemetry: tel,
                    subSport: subType,
                    elapsedSec: summary.elapsedSec
                )
            } else {
                stopMicrostructure = nil
            }
            if subType == .openWaterSwim {
                baySwim = ActivityAnalyticsEngine.computeBaySwimMetrics(
                    telemetry: tel,
                    sessionAvgTempC: summary.swimWaterTempC ?? summary.avgTempC,
                    durationSec: summary.durationSec
                )
            } else {
                baySwim = nil
            }
        } else {
            drift = nil
            biomech = nil
            stopMicrostructure = nil
            baySwim = nil
        }

        let cyclingRecovery: CyclingRecoveryResult?
        if subType == .roadCycling, let trimp = summary.trimpExp.finiteOrNil {
            cyclingRecovery = ActivityAnalyticsEngine.computeCyclingRecovery(
                trimp: trimp,
                endUtcEpoch: summary.endUtcEpoch,
                nowEpoch: nowEpoch
            )
        } else {
            cyclingRecovery = nil
        }

        // Priority 0 Bug #1 Guardrail: ONLY pass water temp for open_water_swim!
        let waterTemp: Double? = (subType == .openWaterSwim)
            ? (baySwim?.waterTempAvgC ?? summary.swimWaterTempC ?? summary.avgTempC)
            : nil

        let topoModel = TopoPathModel.build(
            gpsPoints: decodedPoints,
            telemetry: record.telemetry1Hz,
            subSport: summary.subSport,
            waterTempC: waterTemp,
            trackRepCount: biomech?.trackReps.count ?? 0
        )
        let waveSeries = WorkoutWaveSeries.build(
            telemetry: record.telemetry1Hz,
            subSport: summary.subSport
        )

        let brief = PersonalResearchEngine.buildWorkoutBrief(
            summary: summary,
            priorNight: record.priorNight,
            drift: drift,
            biomech: biomech,
            baySwim: baySwim,
            cyclingRecovery: cyclingRecovery
        )

        return PreparedWorkoutDetail(
            record: record,
            topoModel: topoModel,
            waveSeries: waveSeries,
            drift: drift,
            biomech: biomech,
            stopMicrostructure: stopMicrostructure,
            baySwim: baySwim,
            cyclingRecovery: cyclingRecovery,
            brief: brief
        )
    }
}

// MARK: - WorkoutDetailView (Expansive, Non-Stacked Single-Activity Intelligence)

public struct WorkoutDetailView: View {
    public let workoutId: String
    public let store: any TrainingDataProviding
    public let bodyReviewEligibility: WorkoutBodyReviewBadgeState
    public let bodyReviewRecord: BodyReviewRecord?
    public let onOpenBodyReview: (() -> Void)?
    public let onInspectionPrepared: ((WorkoutInspectionRecord, RunningStopMicrostructureResult?) -> Void)?
    public let onBack: () -> Void

    @State private var detail: PreparedWorkoutDetail? = nil
    @State private var expertReport: WorkoutExpertReport? = nil
    @State private var isLoadingDetail: Bool = true
    @State private var loadFailed: Bool = false

    public init(
        workoutId: String,
        store: any TrainingDataProviding,
        bodyReviewEligibility: WorkoutBodyReviewBadgeState = .ineligible,
        bodyReviewRecord: BodyReviewRecord? = nil,
        onOpenBodyReview: (() -> Void)? = nil,
        onInspectionPrepared: ((WorkoutInspectionRecord, RunningStopMicrostructureResult?) -> Void)? = nil,
        onBack: @escaping () -> Void
    ) {
        self.workoutId = workoutId
        self.store = store
        self.bodyReviewEligibility = bodyReviewEligibility
        self.bodyReviewRecord = bodyReviewRecord
        self.onOpenBodyReview = onOpenBodyReview
        self.onInspectionPrepared = onInspectionPrepared
        self.onBack = onBack
    }

    private var summaryFallback: WorkoutSummaryRow? {
        detail?.record.summary ?? store.workouts.first(where: { $0.workoutId == workoutId })
    }

    public var body: some View {
        VStack(spacing: 0) {
            topNavigationBar

            if let prepared = detail {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        // Location + recorded watch-timezone clock
                        Text(subtitleClockLine(for: prepared.record.summary))
                            .font(CorosFonts.headerIndex)
                            .tracking(1.1)
                            .foregroundStyle(CorosColors.secondaryText)
                            .padding(.horizontal, 20)
                            .padding(.top, 14)

                        // 1. Floating pure white 3D elevation route path over dot-grid
                        FloatingTopoPathView(
                            model: prepared.topoModel,
                            subSport: prepared.record.summary.subSport
                        )
                        .frame(height: 224)
                        .workoutFlowSwipeExcluded()
                        .padding(.top, 4)

                        // 2. Centered boxless 2x2 core metrics
                        metricsBlock(for: prepared)
                            .padding(.horizontal, 16)
                            .padding(.top, 6)

                        // 3. Scrubbable 1-Hz HR & Pace/Speed wave
                        WorkoutWaveChartView(
                            subSport: prepared.record.summary.subSport,
                            wave: prepared.waveSeries,
                            drift: prepared.drift,
                            baySwim: prepared.baySwim,
                            biomech: prepared.biomech,
                            fallbackDecouplingPct: prepared.record.summary.aerobicDecouplingPct,
                            fallbackGctDriftPct: prepared.record.summary.gctDriftPct ?? prepared.record.summary.stanceTimeDriftPct
                        )
                        .workoutFlowSwipeExcluded()
                        .padding(.horizontal, 20)
                        .padding(.top, 18)

                        // 3b. Integrated Sports Doctor Block (shown automatically when Body Review is completed)
                        if let diag = bodyReviewRecord?.doctorDiagnosis {
                            HairlineDivider()
                                .padding(.horizontal, 20)
                                .padding(.top, 18)

                            integratedSportsDoctorSection(diagnosis: diag)
                                .padding(.horizontal, 20)
                                .padding(.top, 16)
                        }

                        // 4. Inter-Expert Council Coaching Readout (Sport Expert + Sleep Expert + Personal Twin)
                        if let report = expertReport {
                            HairlineDivider()
                                .padding(.horizontal, 20)
                                .padding(.top, 18)

                            interExpertCouncilSection(report: report)
                                .padding(.horizontal, 20)
                                .padding(.top, 16)
                        }

                        // 4b. Running Stop & Pause Microstructure (<=30s red lights vs >30s walk breaks & resets)
                        if let stops = expertReport?.stopMicrostructure ?? prepared.stopMicrostructure {
                            HairlineDivider()
                                .padding(.horizontal, 20)
                                .padding(.top, 18)

                            stopMicrostructureSection(stops: stops, subSport: prepared.record.summary.subSport)
                                .padding(.horizontal, 20)
                                .padding(.top, 16)
                        }

                        // 5. Directly below: WHAT THIS SESSION MEANT (Prior Sleep + Tonight's Sleep)
                        HairlineDivider()
                            .padding(.horizontal, 20)
                            .padding(.top, 18)

                        whatThisSessionMeantSection(brief: prepared.brief)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)

                        // 5. Sport-Specific Breakdown (Effort Bar / Redline Bar / Mechanics / Track Reps)
                        HairlineDivider()
                            .padding(.horizontal, 20)

                        sportBreakdownSection(for: prepared)
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            .padding(.bottom, 34)
                    }
                }
            } else if isLoadingDetail {
                VStack(spacing: 12) {
                    Spacer()
                    ProgressView()
                        .tint(CorosColors.secondaryText)
                    Text("DECODING 1-HZ TELEMETRY")
                        .font(CorosFonts.microLabel)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.mutedLabel)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else if loadFailed {
                VStack(spacing: 10) {
                    Spacer()
                    Text("WORKOUT RECORD UNAVAILABLE")
                        .font(CorosFonts.headerTitle)
                        .foregroundStyle(CorosColors.secondaryText)
                    Button("RETURN TO ATLAS", action: onBack)
                        .font(CorosFonts.microLabel)
                        .foregroundStyle(CorosColors.primaryText)
                        .padding(.top, 6)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(CorosColors.background.ignoresSafeArea())
        .task(id: workoutId) {
            isLoadingDetail = true
            loadFailed = false
            detail = nil

            guard let record = await store.loadWorkoutInspection(workoutId: workoutId) else {
                isLoadingDetail = false
                loadFailed = true
                return
            }

            let nowEpoch = Int64(Date().timeIntervalSince1970)
            let computed = await Task.detached(priority: .userInitiated) {
                PreparedWorkoutDetail.compute(record: record, nowEpoch: nowEpoch)
            }.value

            if !Task.isCancelled {
                detail = computed
                isLoadingDetail = false
                onInspectionPrepared?(computed.record, computed.stopMicrostructure)
                expertReport = await store.evaluateWorkoutCouncil(
                    record: computed.record,
                    bodyReview: bodyReviewRecord,
                    stopMicrostructure: computed.stopMicrostructure
                )
            }
        }
        .onChange(of: bodyReviewRecord) { _, _ in
            guard let prepared = detail else { return }
            Task {
                let updated = await store.evaluateWorkoutCouncil(
                    record: prepared.record,
                    bodyReview: bodyReviewRecord,
                    stopMicrostructure: prepared.stopMicrostructure
                )
                if !Task.isCancelled {
                    expertReport = updated
                }
            }
        }
    }

    // MARK: - Inter-Expert Council Coaching Section

    private func interExpertCouncilSection(report: WorkoutExpertReport) -> some View {
        let lead = report.leadExpert
        let leadAccent = CorosColors.accent(for: lead.tone)
        let conf = report.conference

        return VStack(alignment: .leading, spacing: 14) {
            // Lead Sport Expert Header + ML Score
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .center, spacing: 8) {
                    Text(lead.title)
                        .font(CorosFonts.microAxis)
                        .tracking(1.3)
                        .foregroundStyle(leadAccent)

                    if lead.usedOnlineAdaptation {
                        Text("ADAPTIVE")
                            .font(.system(size: 8.0, weight: .medium, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(CorosColors.mutedLabel)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.6))
                    }

                    Spacer(minLength: 6)

                    if let scoreLabel = lead.primaryScoreLabel, !scoreLabel.isEmpty {
                        Text(scoreLabel.uppercased())
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(leadAccent)
                    } else if let score = lead.primaryScore {
                        Text("\(Int(score.rounded())) / 100")
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(leadAccent)
                    }
                }

                Text(conf.consensusHeadline)
                    .font(.system(size: 15.5, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(lead.coachSummary)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.primaryText.opacity(0.90))
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)

                // Top ML Drivers Strip
                if !lead.topDrivers.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(lead.topDrivers.prefix(3)) { driver in
                                let dColor = CorosColors.accent(for: driver.tone)
                                HStack(spacing: 4.5) {
                                    Circle().fill(dColor).frame(width: 5, height: 5)
                                    Text(driver.label)
                                        .font(.system(size: 10.5, weight: .regular, design: .default))
                                        .foregroundStyle(CorosColors.secondaryText)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.7))
                            }
                        }
                    }
                    .workoutFlowSwipeExcluded()
                    .padding(.top, 2)
                }
            }

            // What's Improving + Next-Session Target
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Rectangle().fill(CorosColors.mint.opacity(0.75)).frame(width: 1.5)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("WHAT'S IMPROVING")
                            .font(CorosFonts.microAxis)
                            .tracking(1.1)
                            .foregroundStyle(CorosColors.mint)
                        Text(report.whatsImproving)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.secondaryText)
                            .lineSpacing(2.2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(alignment: .top, spacing: 10) {
                    Rectangle().fill(leadAccent.opacity(0.85)).frame(width: 1.5)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("NEXT SESSION TARGET")
                            .font(CorosFonts.microAxis)
                            .tracking(1.1)
                            .foregroundStyle(leadAccent)
                        Text(report.nextSessionTarget)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                            .lineSpacing(2.2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            // Inter-Expert Conference Notes (Sleep Expert + Athlete Twin)
            VStack(alignment: .leading, spacing: 9) {
                Text("EXPERT CONFERENCE")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)

                conferenceNoteRow(
                    title: report.sleepExpertBrief.title,
                    accent: CorosColors.deepBlue,
                    note: conf.sleepExpertNote
                )

                conferenceNoteRow(
                    title: report.athleteTwinBrief.title,
                    accent: CorosColors.bayCyan,
                    note: conf.athleteTwinNote
                )
            }
            .padding(.top, 2)
        }
        .accessibilityIdentifier("workout_detail_expert_council")
    }

    private func conferenceNoteRow(title: String, accent: Color, note: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(accent)
                .frame(width: 5.5, height: 5.5)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(accent)
                Text(note)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Running Stop & Pause Microstructure Breakdown

    private func stopMicrostructureSection(stops: RunningStopMicrostructureResult, subSport: String) -> some View {
        let patternColor = CorosColors.accent(for: stops.fatigueClassification.tone)
        let isTrack = (subSport == "track_run")

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("STOP & PAUSE MICROSTRUCTURE")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.primaryText)

                Spacer(minLength: 6)

                Text(stops.fatigueClassification.displayLabel)
                    .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                    .tracking(0.7)
                    .foregroundStyle(patternColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            // Compact 4-column boxless readout (<=30s traffic vs >30s breaks vs stopped time vs HRR30)
            HStack(spacing: 8) {
                if isTrack {
                    stopMetricCell(value: "\(stops.trackRestCount)", label: "TRACK RESTS", color: CorosColors.primaryText)
                } else {
                    stopMetricCell(value: "\(stops.shortStopCount)", label: "<=30S STOPS", color: CorosColors.secondaryText)
                    stopMetricCell(value: "\(stops.longBreakCount)", label: ">30S BREAKS", color: stops.longBreakCount > 0 ? CorosColors.amber : CorosColors.mint)
                }

                stopMetricCell(
                    value: formatStoppedDuration(stops.totalStoppedSec),
                    label: String(format: "PAUSED %.0f%%", stops.stoppedPctOfElapsed),
                    color: CorosColors.primaryText
                )

                if let hrr30 = stops.meanHrr30Bpm {
                    stopMetricCell(
                        value: String(format: "-%.0f", abs(hrr30)),
                        label: "HRR 30S BPM",
                        color: CorosColors.mint
                    )
                } else if let firstMi = stops.firstStopDistanceMi {
                    stopMetricCell(
                        value: String(format: "%.1f MI", firstMi),
                        label: "FIRST STOP",
                        color: CorosColors.secondaryText
                    )
                } else {
                    stopMetricCell(value: "0", label: "BREAKS", color: CorosColors.mint)
                }
            }

            // Pre/Post-Stop Mechanics & Efficiency Reset Tags (when available)
            let resetTags = buildStopResetTags(stops)
            if !resetTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(resetTags, id: \.label) { tag in
                            HStack(spacing: 4) {
                                Text(tag.label)
                                    .foregroundStyle(CorosColors.mutedLabel)
                                Text(tag.value)
                                    .foregroundStyle(tag.color)
                            }
                            .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.7))
                        }
                    }
                }
                .workoutFlowSwipeExcluded()
            }

            Text(stops.coachTakeaway)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2.4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("workout_detail_stop_microstructure")
    }

    private func stopMetricCell(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 16, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(CorosColors.mutedLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private struct StopResetTag {
        let label: String
        let value: String
        let color: Color
    }

    private func buildStopResetTags(_ stops: RunningStopMicrostructureResult) -> [StopResetTag] {
        var tags: [StopResetTag] = []
        if let gctDelta = stops.meanPostStopGctDeltaMs {
            let sign = gctDelta > 0 ? "+" : ""
            tags.append(StopResetTag(
                label: "POST-STOP STEP",
                value: String(format: "%@%.1fMS", sign, gctDelta),
                color: gctDelta <= 0 ? CorosColors.mint : CorosColors.amber
            ))
        }
        if let efDelta = stops.meanPostStopEfDeltaPct {
            let sign = efDelta > 0 ? "+" : ""
            tags.append(StopResetTag(
                label: "PACE/HR RESET",
                value: String(format: "%@%.1f%%", sign, efDelta),
                color: efDelta >= 0 ? CorosColors.mint : CorosColors.amber
            ))
        }
        if let boutDrift = stops.withinBoutEfDriftPct {
            let sign = boutDrift > 0 ? "+" : ""
            tags.append(StopResetTag(
                label: "IN-BOUT DRIFT",
                value: String(format: "%@%.1f%%", sign, boutDrift),
                color: boutDrift > 6.0 ? CorosColors.coral : (boutDrift > 3.5 ? CorosColors.amber : CorosColors.mint)
            ))
        }
        if let longestMi = stops.longestContinuousBoutMi, longestMi > 0.1 {
            tags.append(StopResetTag(
                label: "LONGEST BOUT",
                value: String(format: "%.2f MI", longestMi),
                color: CorosColors.secondaryText
            ))
        }
        return tags
    }

    private func formatStoppedDuration(_ sec: Double) -> String {
        let total = max(0, Int(sec.rounded()))
        if total == 0 { return "0S" }
        let m = total / 60
        let s = total % 60
        if m == 0 { return "\(s)S" }
        return String(format: "%dM %02dS", m, s)
    }

    // MARK: - Integrated Sports Doctor Block (Appears Live Once Body Review Completes)

    private func integratedSportsDoctorSection(diagnosis diag: SportsDoctorDiagnosis) -> some View {
        let riskColor = CorosColors.accent(for: diag.overallRiskTier.accentTone)
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Circle()
                    .fill(riskColor)
                    .frame(width: 6.5, height: 6.5)
                    .shadow(color: riskColor.opacity(0.6), radius: 4)

                Text("SPORTS DOCTOR · \(diag.overallRiskTier.badgeLabel)")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(riskColor)

                Spacer(minLength: 8)

                if let openMap = onOpenBodyReview {
                    Button {
                        CorosHaptics.light()
                        openMap()
                    } label: {
                        HStack(spacing: 4) {
                            Text("BODY MAP")
                                .font(CorosFonts.microAxis)
                                .tracking(1.0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9.5, weight: .semibold))
                        }
                        .foregroundStyle(CorosColors.primaryText)
                        .contentShape(Rectangle())
                        .padding(.vertical, 3)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("workout_detail_open_body_map_inline")
                }
            }

            Text(diag.headline)
                .font(.system(size: 14.5, weight: .semibold, design: .default))
                .foregroundStyle(CorosColors.primaryText)

            Text(diag.expertIntegrationSentence)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2.4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("workout_detail_sports_doctor_block")
    }

    // MARK: - Below-Wave Module 1: What This Session Meant

    private func whatThisSessionMeantSection(brief: WorkoutPhysiologyBrief) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("WHAT THIS SESSION MEANT")
                .font(CorosFonts.microAxis)
                .tracking(1.3)
                .foregroundStyle(CorosColors.primaryText)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Circle().fill(CorosColors.deepBlue).frame(width: 5.5, height: 5.5).padding(.top, 5)
                    Text(brief.sleepInSessionSentence)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(alignment: .top, spacing: 8) {
                    Circle().fill(CorosColors.mint).frame(width: 5.5, height: 5.5).padding(.top, 5)
                    Text(brief.tonightSleepSentence)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.secondaryText)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Below-Wave Module 2: Sport-Specific Breakdown

    private func sportBreakdownSection(for prepared: PreparedWorkoutDetail) -> some View {
        let s = prepared.record.summary
        let brief = prepared.brief

        return VStack(alignment: .leading, spacing: 14) {
            Text(brief.sportHeadline)
                .font(CorosFonts.microAxis)
                .tracking(1.3)
                .foregroundStyle(CorosColors.primaryText)

            // Sport-specific visual bar (Road Run Effort Zone Bar or Cycling Recovery Redline Gauge)
            if s.subSport == "road_run" || s.subSport == "trail_run" {
                runEffortZoneBar(summary: s)
            } else if s.subSport == "road_cycling" {
                cyclingRedlineGauge(trimp: s.trimpExp.finiteOrNil ?? 0)
            }

            // Concise self-explanatory breakdown rows (zero jargon)
            VStack(spacing: 0) {
                ForEach(brief.items) { item in
                    let accent = CorosColors.accent(for: item.tone)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(item.label)
                                .font(.system(size: 10.0, weight: .medium, design: .monospaced))
                                .tracking(0.9)
                                .foregroundStyle(CorosColors.mutedLabel)
                            Spacer()
                            Text(item.value)
                                .font(.system(size: 13.0, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(accent)
                        }
                        Text(item.detail)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.secondaryText)
                            .lineSpacing(2)
                    }
                    .padding(.vertical, 10)

                    HairlineDivider()
                }
            }
        }
    }

    private func runEffortZoneBar(summary s: WorkoutSummaryRow) -> some View {
        let z12 = max(0, s.z1Z2Sec.finiteOrNil ?? 0)
        let z3 = max(0, s.z3Sec.finiteOrNil ?? 0)
        let z45 = max(0, s.z4Z5Sec.finiteOrNil ?? 0)
        let total = max(1, z12 + z3 + z45)
        let f12 = z12 / total
        let f3 = z3 / total
        let f45 = z45 / total

        return VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let w = max(1, geo.size.width)
                HStack(spacing: 2) {
                    if f12 > 0.01 { RoundedRectangle(cornerRadius: 2).fill(CorosColors.deepBlue).frame(width: max(3, w * f12 - 2)) }
                    if f3 > 0.01 { RoundedRectangle(cornerRadius: 2).fill(CorosColors.mint).frame(width: max(3, w * f3 - 2)) }
                    if f45 > 0.01 { RoundedRectangle(cornerRadius: 2).fill(CorosColors.coral).frame(width: max(3, w * f45)) }
                }
            }
            .frame(height: 6.5)

            HStack(spacing: 12) {
                zoneMiniDot(color: CorosColors.deepBlue, label: String(format: "EASY Z1–2 %.0f%%", f12 * 100))
                zoneMiniDot(color: CorosColors.mint, label: String(format: "STEADY Z3 %.0f%%", f3 * 100))
                zoneMiniDot(color: CorosColors.coral, label: String(format: "HARD Z4–5 %.0f%%", f45 * 100))
                Spacer()
            }
        }
    }

    private func cyclingRedlineGauge(trimp: Double) -> some View {
        let maxScale = 260.0
        let posFrac = min(1.0, max(0.0, trimp / maxScale))
        let f140 = 140.0 / maxScale
        let f200 = 200.0 / maxScale

        return VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let w = max(1, geo.size.width)
                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 2).fill(CorosColors.mint.opacity(0.35)).frame(width: w * f140 - 1)
                        RoundedRectangle(cornerRadius: 2).fill(CorosColors.amber.opacity(0.45)).frame(width: w * (f200 - f140) - 2)
                        RoundedRectangle(cornerRadius: 2).fill(CorosColors.coral.opacity(0.50)).frame(width: max(4, w * (1.0 - f200) - 1))
                    }
                    .frame(height: 6.5)

                    Circle()
                        .fill(CorosColors.primaryText)
                        .frame(width: 11, height: 11)
                        .shadow(color: CorosColors.primaryText.opacity(0.6), radius: 4)
                        .offset(x: max(0, min(w - 11, w * posFrac - 5.5)))
                }
            }
            .frame(height: 12)

            HStack {
                Text("<140 SAFE")
                    .foregroundStyle(CorosColors.mint)
                Spacer()
                Text("140–199 · 2-DAY DRAG")
                    .foregroundStyle(CorosColors.amber)
                Spacer()
                Text("200+ · 3-DAY")
                    .foregroundStyle(CorosColors.coral)
            }
            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
        }
    }

    private func zoneMiniDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 5.5, height: 5.5)
            Text(label)
                .font(.system(size: 8.8, weight: .regular, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(CorosColors.secondaryText)
        }
    }

    // MARK: - Pure OLED Custom Back Header

    private var topNavigationBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button(action: onBack) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(CorosColors.primaryText)
                        Text("04")
                            .font(CorosFonts.headerIndex)
                            .foregroundStyle(CorosColors.mutedLabel)
                        Text("TRAINING")
                            .font(CorosFonts.headerTitle)
                            .tracking(1.4)
                            .foregroundStyle(CorosColors.primaryText)
                    }
                    .contentShape(Rectangle())
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("workout_detail_back")

                Spacer(minLength: 8)

                if bodyReviewEligibility != .ineligible, let openReview = onOpenBodyReview {
                    let isDone = (bodyReviewEligibility == .completed)
                    let dotColor = isDone ? CorosColors.mint : CorosColors.amber
                    let labelText = isDone ? "BODY MAP" : "BODY REVIEW"
                    Button {
                        CorosHaptics.light()
                        openReview()
                    } label: {
                        HStack(spacing: 5.5) {
                            Circle()
                                .fill(dotColor)
                                .frame(width: 6, height: 6)
                                .shadow(color: dotColor.opacity(0.55), radius: 3)
                            Text(labelText)
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .tracking(1.0)
                                .foregroundStyle(CorosColors.primaryText)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(dotColor)
                        }
                        .padding(.horizontal, 9.5)
                        .padding(.vertical, 5)
                        .overlay(
                            Capsule()
                                .stroke(dotColor.opacity(0.55), lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(isDone ? "workout_detail_body_map_button" : "workout_detail_body_review_button")
                } else if let iso = summaryFallback?.localDate, !iso.isEmpty {
                    Text(CorosFormat.shortMonthDay(iso))
                        .font(CorosFonts.headerIndex)
                        .tracking(1.0)
                        .foregroundStyle(CorosColors.mutedLabel)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 6)

            HairlineDivider()
                .padding(.horizontal, 20)
        }
    }

    // MARK: - Sport-Specific Boxless 2x2 Centered Metrics

    @ViewBuilder
    private func metricsBlock(for prepared: PreparedWorkoutDetail) -> some View {
        let s = prepared.record.summary
        switch s.subSport {
        case "road_run":
            roadRunMetrics(summary: s, biomech: prepared.biomech)
        case "trail_run":
            trailRunMetrics(summary: s)
        case "open_water_swim":
            baySwimMetrics(summary: s, baySwim: prepared.baySwim)
        case "road_cycling":
            cyclingMetrics(summary: s, recovery: prepared.cyclingRecovery)
        case "track_run":
            trackRunMetrics(summary: s, biomech: prepared.biomech, priorNight: prepared.record.priorNight)
        default:
            genericWorkoutMetrics(summary: s)
        }
    }

    private func roadRunMetrics(summary s: WorkoutSummaryRow, biomech: RunningBiomechanicsResult?) -> some View {
        let distMi = CorosFormat.miles(fromMeters: s.distanceM).map { String(format: "%.2f", $0) } ?? "--"
        let pace = CorosFormat.paceMinPerMile(speedMps: s.avgSpeedMps)
        let avgHr = s.avgHrBpm.finiteOrNil.map { "\(Int($0.rounded()))" } ?? "--"
        let pctLabel = pctHrMaxLabel(summary: s)
        let gctVal = (biomech?.gctMeanMs ?? s.gctMeanMs ?? s.avgStanceTimeMs).finiteOrNil
            .map { "\(Int($0.rounded()))" } ?? "--"

        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: distMi, unitOrDelta: "MI", deltaColor: CorosColors.primaryText, label: "DISTANCE")
                CenteredMetricCell(valueText: pace, unitOrDelta: "/MI", deltaColor: CorosColors.primaryText, label: "PACE")
            }
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: avgHr, unitOrDelta: "BPM", deltaColor: CorosColors.primaryText, label: pctLabel)
                CenteredMetricCell(valueText: gctVal, unitOrDelta: "MS", deltaColor: CorosColors.primaryText, label: "GROUND TIME")
            }
        }
    }

    private func trailRunMetrics(summary s: WorkoutSummaryRow) -> some View {
        let distMi = CorosFormat.miles(fromMeters: s.distanceM).map { String(format: "%.2f", $0) } ?? "--"
        let effortSpeed = s.avgEffortPaceMps.finiteOrNil ?? s.avgSpeedMps.finiteOrNil
        let effortPace = CorosFormat.paceMinPerMile(speedMps: effortSpeed)
        let avgHr = s.avgHrBpm.finiteOrNil.map { "\(Int($0.rounded()))" } ?? "--"
        let ascentFt = CorosFormat.feet(fromMeters: s.totalAscentM).map { "\(Int($0.rounded()))" } ?? "--"

        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: distMi, unitOrDelta: "MI", deltaColor: CorosColors.primaryText, label: "DISTANCE")
                CenteredMetricCell(valueText: effortPace, unitOrDelta: "/MI", deltaColor: CorosColors.primaryText, label: s.avgEffortPaceMps.finiteOrNil != nil ? "EFFORT PACE" : "PACE")
            }
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: avgHr, unitOrDelta: "BPM", deltaColor: CorosColors.primaryText, label: pctHrMaxLabel(summary: s))
                CenteredMetricCell(valueText: ascentFt, unitOrDelta: "FT", deltaColor: CorosColors.primaryText, label: "ASCENT")
            }
        }
    }

    private func baySwimMetrics(summary s: WorkoutSummaryRow, baySwim: BaySwimMetricsResult?) -> some View {
        let distYd = CorosFormat.yards(fromMeters: s.distanceM).map { "\(Int($0.rounded()))" } ?? "--"
        let tempVal = CorosFormat.fahrenheit(fromCelsius: baySwim?.waterTempAvgC ?? s.swimWaterTempC ?? s.avgTempC)
            .map { String(format: "%.1f", $0) } ?? "--"
        let diveDelta = (baySwim?.hrDelta0To30sTo120To180sBpm ?? s.hrDeltaFirst180sBpm).finiteOrNil
        let diveText = diveDelta.map { $0 > 0 ? String(format: "+%.0f", $0) : String(format: "%.0f", $0) } ?? "--"
        let diveColor = (diveDelta ?? 0) < 0 ? CorosColors.bayCyan : CorosColors.primaryText
        let dpsVal = CorosFormat.yards(fromMeters: baySwim?.dpsMPerCycle ?? s.swimDpsMPerCycle)
            .map { String(format: "%.2f", $0) } ?? "--"

        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: distYd, unitOrDelta: "YD", deltaColor: CorosColors.primaryText, label: "DISTANCE")
                CenteredMetricCell(valueText: tempVal, unitOrDelta: "°F", valueColor: CorosColors.bayCyan, deltaColor: CorosColors.bayCyan, label: "WATER TEMP")
            }
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: diveText, unitOrDelta: "BPM", valueColor: diveColor, deltaColor: CorosColors.primaryText, label: "0–3M DIVE DROP")
                CenteredMetricCell(valueText: dpsVal, unitOrDelta: "YD/CYC", deltaColor: CorosColors.primaryText, label: "STROKE LENGTH")
            }
        }
    }

    private func cyclingMetrics(summary s: WorkoutSummaryRow, recovery: CyclingRecoveryResult?) -> some View {
        let distMi = CorosFormat.miles(fromMeters: s.distanceM).map { String(format: "%.1f", $0) } ?? "--"
        let ascentFt = CorosFormat.feet(fromMeters: s.totalAscentM).map { "\(Int($0.rounded()))" } ?? "--"
        let trimp = s.trimpExp.finiteOrNil
        let trimpText = trimp.map { "\(Int($0.rounded()))" } ?? "--"
        let band = TrimRedlineBand.classify(trimp: trimp)

        let loadColor: Color
        let loadLabel: String
        let recText: String
        let recUnit: String?
        let recColor: Color
        switch band {
        case .redlineGe200:
            loadColor = CorosColors.coral; loadLabel = "WORKOUT LOAD · REDLINE"; recText = "72"; recUnit = "H"; recColor = CorosColors.coral
        case .caution140To199:
            loadColor = CorosColors.amber; loadLabel = "WORKOUT LOAD · CAUTION"; recText = "48"; recUnit = "H"; recColor = CorosColors.amber
        case .safeLt140:
            loadColor = CorosColors.primaryText; loadLabel = "WORKOUT LOAD · SAFE"; recText = "CLEAR"; recUnit = nil; recColor = CorosColors.mint
        }

        let recLabel = (recovery?.isRecoveryActive == true)
            ? "SLEEP TAIL · \(Int(recovery!.remainingHr.rounded(.up)))H LEFT"
            : "SLEEP RECOVERY TAIL"

        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: distMi, unitOrDelta: "MI", deltaColor: CorosColors.primaryText, label: "DISTANCE")
                CenteredMetricCell(valueText: ascentFt, unitOrDelta: "FT", deltaColor: CorosColors.primaryText, label: "ASCENT")
            }
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: trimpText, unitOrDelta: nil, valueColor: loadColor, deltaColor: loadColor, label: loadLabel)
                CenteredMetricCell(valueText: recText, unitOrDelta: recUnit, valueColor: recColor, deltaColor: recColor, label: recLabel)
            }
        }
    }

    private func trackRunMetrics(
        summary s: WorkoutSummaryRow,
        biomech: RunningBiomechanicsResult?,
        priorNight: PriorNightSleepJoin?
    ) -> some View {
        let reps = biomech?.trackReps ?? []
        let repValue: String
        let repUnit: String?
        if !reps.isEmpty {
            let validDistsYd = reps.compactMap { CorosFormat.yards(fromMeters: $0.distanceM) }
            if !validDistsYd.isEmpty {
                let avgYd = validDistsYd.reduce(0, +) / Double(validDistsYd.count)
                let roundedYd = Int((avgYd / 50.0).rounded() * 50.0)
                if roundedYd >= 100 {
                    repValue = "\(reps.count)×\(roundedYd)"; repUnit = "YD"
                } else {
                    repValue = "\(reps.count)"; repUnit = "REPS"
                }
            } else {
                repValue = "\(reps.count)"; repUnit = "REPS"
            }
        } else if let mi = CorosFormat.miles(fromMeters: s.distanceM) {
            repValue = String(format: "%.2f", mi); repUnit = "MI"
        } else {
            repValue = "--"; repUnit = nil
        }

        let avgPace = CorosFormat.paceMinPerMile(speedMps: s.avgSpeedMps)
        let driftVal = (biomech?.gctDriftPct ?? s.gctDriftPct ?? s.stanceTimeDriftPct).finiteOrNil
        let driftText = driftVal.map { $0 > 0 ? String(format: "+%.1f", $0) : String(format: "%.1f", $0) } ?? "--"
        let driftColor = (driftVal ?? 0) > 6.0 ? CorosColors.coral : CorosColors.primaryText

        let nadirPct = priorNight?.lemursNadirBinPct.finiteOrNil
        let nadirText = nadirPct.map { "\(Int($0.rounded()))" } ?? "--"
        let nadirColor: Color = (nadirPct ?? 0) > 80.0 ? CorosColors.amber : CorosColors.primaryText

        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: repValue, unitOrDelta: repUnit, deltaColor: CorosColors.primaryText, label: reps.isEmpty ? "DISTANCE" : "REPS / DIST")
                CenteredMetricCell(valueText: avgPace, unitOrDelta: "/MI", deltaColor: CorosColors.primaryText, label: "AVG PACE")
            }
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: driftText, unitOrDelta: "%", valueColor: driftColor, deltaColor: driftColor, label: "STRIDE FADE")
                CenteredMetricCell(valueText: nadirText, unitOrDelta: nadirPct != nil ? "%" : nil, valueColor: nadirColor, deltaColor: nadirColor, label: "PRIOR HR BOTTOM")
            }
        }
    }

    private func genericWorkoutMetrics(summary s: WorkoutSummaryRow) -> some View {
        let durMin = CorosFormat.durationHM(s.durationSec / 60.0)
        let distText: String
        let distUnit: String?
        let distLabel: String
        if let mi = CorosFormat.miles(fromMeters: s.distanceM), mi >= 0.06 {
            distText = String(format: "%.2f", mi); distUnit = "MI"; distLabel = "DISTANCE"
        } else if let kcal = s.caloriesKcal.finiteOrNil {
            distText = "\(Int(kcal.rounded()))"; distUnit = "KCAL"; distLabel = "ENERGY"
        } else {
            distText = "--"; distUnit = nil; distLabel = "DISTANCE"
        }
        let avgHr = s.avgHrBpm.finiteOrNil.map { "\(Int($0.rounded()))" } ?? "--"
        let trimp = s.trimpExp.finiteOrNil.map { "\(Int($0.rounded()))" } ?? "--"

        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: durMin, label: "DURATION")
                CenteredMetricCell(valueText: distText, unitOrDelta: distUnit, deltaColor: CorosColors.primaryText, label: distLabel)
            }
            HStack(spacing: 12) {
                CenteredMetricCell(valueText: avgHr, unitOrDelta: "BPM", deltaColor: CorosColors.primaryText, label: pctHrMaxLabel(summary: s))
                CenteredMetricCell(valueText: trimp, unitOrDelta: nil, deltaColor: CorosColors.primaryText, label: "WORKOUT LOAD")
            }
        }
    }

    private func subtitleClockLine(for s: WorkoutSummaryRow) -> String {
        let rawName = (s.locationName?.isEmpty == false ? s.locationName! : (SportSubType(rawValue: s.subSport)?.displayName ?? s.subSport))
        let clockStr: String
        if let startHr = s.localStartHr.finiteOrNil {
            clockStr = WatchClock.format12HourClock(startHr)
        } else {
            clockStr = formatEpoch12Hour(epochSeconds: s.startUtcEpoch, tzOffsetMin: s.tzOffsetMin)
        }
        return "\(rawName.uppercased()) · \(clockStr)"
    }

    private func formatEpoch12Hour(epochSeconds: Int64, tzOffsetMin: Int) -> String {
        let date = Date(timeIntervalSince1970: Double(epochSeconds))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = WatchClock.timeZone(offsetMinutes: tzOffsetMin)
        let comps = cal.dateComponents([.hour, .minute], from: date)
        let h24 = comps.hour ?? 0
        let m = comps.minute ?? 0
        let ampm = h24 >= 12 ? "PM" : "AM"
        let h12 = h24 % 12 == 0 ? 12 : h24 % 12
        return String(format: "%d:%02d %@", h12, m, ampm)
    }

    private func pctHrMaxLabel(summary s: WorkoutSummaryRow) -> String {
        if let pct = s.pctHrmax.finiteOrNil, pct > 0 {
            return "\(Int(pct.rounded()))% MAX HR"
        }
        if let hr = s.avgHrBpm.finiteOrNil {
            let pct = (hr / LockedModelRegistry.defaultLocked.hrMaxBpm) * 100.0
            if pct.isFinite, pct > 0 {
                return "\(Int(pct.rounded()))% MAX HR"
            }
        }
        return "AVG HR"
    }
}
