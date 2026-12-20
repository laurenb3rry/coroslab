import Foundation
import XCTest
@testable import CorosLabCore

final class V10ExpertsAndBodyReviewTests: XCTestCase {

    override func tearDown() {
        PersonalProfileStore.resetToGenericDefaults()
        ExpertWeightsStore.resetToEmbeddedFallback()
        super.tearDown()
    }

    // MARK: - 1. PersonalProfileConfig Backward Compatibility & Privacy

    func testPersonalProfileBackwardCompatibilityAndV10Fields() throws {
        // Legacy JSON missing all 5 new v10 fields must decode without crashing
        let legacyJSON = """
        {
          "archiveMonths": 10.0,
          "medianFloorBpm": 51.0,
          "medianHrvMs": 80.0
        }
        """
        let decoded = try JSONDecoder().decode(PersonalProfileConfig.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(decoded.archiveMonths, 10.0)
        XCTAssertEqual(decoded.medianFloorBpm, 51.0)
        XCTAssertEqual(decoded.athleteDisplayName, "Athlete")
        XCTAssertEqual(decoded.athleteExpertTitle, "ATHLETE TWIN")
        XCTAssertEqual(decoded.bodyReviewCutoffDate, "2026-12-20")
        XCTAssertTrue(decoded.bodyReviewEnableMostRecentRun)
        XCTAssertTrue(decoded.bodyReviewExtraWorkoutIds.isEmpty)

        // Public example profile must remain strictly generic
        let resDir = Self.iosResourcesDir()
        let exampleURL = resDir.appendingPathComponent("personal_profile.example.json")
        if FileManager.default.fileExists(atPath: exampleURL.path) {
            XCTAssertTrue(PersonalProfileStore.load(from: exampleURL))
            let ex = PersonalProfileStore.current
            XCTAssertEqual(ex.athleteDisplayName, "Athlete")
            XCTAssertEqual(ex.athleteExpertTitle, "ATHLETE TWIN")
            XCTAssertTrue(ex.bodyReviewExtraWorkoutIds.isEmpty)
            XCTAssertTrue(ex.destinationDisplayAliases.isEmpty)
            XCTAssertTrue(ex.crashEpisodeStories.isEmpty)
        }

        // Optional local override file loads cleanly if present on host machine
        let localURL = resDir.appendingPathComponent("personal_profile.local.json")
        if FileManager.default.fileExists(atPath: localURL.path) {
            XCTAssertTrue(PersonalProfileStore.load(from: localURL))
            XCTAssertFalse(PersonalProfileStore.current.athleteExpertTitle.isEmpty)
            PersonalProfileStore.resetToGenericDefaults()
        }
    }

    // MARK: - 2. Canonical 33-Pad Body Region Catalog (17 Front + 16 Back)

    func testCanonicalBodyRegions33PadsExactContract() {
        XCTAssertEqual(CanonicalBodyRegion.frontCatalog.count, 17)
        XCTAssertEqual(CanonicalBodyRegion.backCatalog.count, 16)
        XCTAssertEqual(CanonicalBodyRegion.allCatalog.count, 33)
        XCTAssertEqual(CanonicalBodyRegion.byId.count, 33)

        let expectedFrontIds: [String] = [
            "front_shoulder_l", "front_shoulder_r",
            "front_chest_l", "front_chest_r",
            "front_arm_l", "front_arm_r",
            "front_core",
            "front_hip_flexor_l", "front_hip_flexor_r",
            "front_quad_l", "front_quad_r",
            "front_knee_l", "front_knee_r",
            "front_shin_l", "front_shin_r",
            "front_ankle_foot_l", "front_ankle_foot_r",
        ]
        let expectedBackIds: [String] = [
            "back_neck_traps",
            "back_shoulder_l", "back_shoulder_r",
            "back_lat_mid_l", "back_lat_mid_r",
            "back_arm_l", "back_arm_r",
            "back_lower_back",
            "back_glute_l", "back_glute_r",
            "back_hamstring_l", "back_hamstring_r",
            "back_calf_l", "back_calf_r",
            "back_achilles_heel_l", "back_achilles_heel_r",
        ]
        XCTAssertEqual(CanonicalBodyRegion.frontCatalog.map(\.regionId), expectedFrontIds)
        XCTAssertEqual(CanonicalBodyRegion.backCatalog.map(\.regionId), expectedBackIds)

        let calf = try! XCTUnwrap(BodyRegionSelection(regionId: "back_calf_l", severity: 5))
        XCTAssertEqual(calf.baseGroup, "calf")
        XCTAssertEqual(calf.side, .left)
        XCTAssertEqual(calf.severity, 2, "Severity must clamp to 1...2")
        XCTAssertTrue(calf.isSharp)
    }

    // MARK: - 3. NeuralInferenceKernel Exact Deterministic Forward-Pass Math

    func testNeuralInferenceKernelDeterministicForwardPassAndActivations() {
        XCTAssertEqual(NeuralInferenceKernel.applyActivation(-1.5, name: "relu"), 0.0, accuracy: 1e-12)
        XCTAssertEqual(NeuralInferenceKernel.applyActivation(2.25, name: "relu"), 2.25, accuracy: 1e-12)
        let x = 1.2
        XCTAssertEqual(NeuralInferenceKernel.applyActivation(x, name: "silu"), x / (1.0 + exp(-x)), accuracy: 1e-12)
        let geluRef = 0.5 * x * (1.0 + tanh(0.7978845608028654 * (x + 0.044715 * x * x * x)))
        XCTAssertEqual(NeuralInferenceKernel.applyActivation(x, name: "gelu"), geluRef, accuracy: 1e-12)
        XCTAssertEqual(NeuralInferenceKernel.applyActivation(x, name: "tanh"), tanh(x), accuracy: 1e-12)
        XCTAssertEqual(NeuralInferenceKernel.applyActivation(x, name: "sigmoid"), 1.0 / (1.0 + exp(-x)), accuracy: 1e-12)

        let head = ExpertHeadArtifact(
            headId: "test_head",
            taskType: "binary_classification",
            targetUnit: "prob",
            outputClip: [0.01, 0.99],
            features: [
                FeatureNormSpec(name: "f0", imputeValue: 10.0, mean: 10.0, std: 2.0, clipMin: -3.0, clipMax: 3.0, rawMin: 0.0, rawMax: 30.0),
                FeatureNormSpec(name: "f1", imputeValue: 5.0, mean: 5.0, std: 2.5, clipMin: -3.0, clipMax: 3.0, rawMin: nil, rawMax: nil),
            ],
            linearModel: LinearModelSpec(intercept: -0.25, weights: [0.8, -0.4], temperature: 1.0),
            mlpModel: MLPModelSpec(layers: [
                MLPLayerSpec(
                    inDim: 2, outDim: 2,
                    weights: [[0.5, -0.2], [0.1, 0.6]],
                    biases: [0.1, -0.1],
                    activation: "silu",
                    layerNorm: LayerNormSpec(gamma: [1.0, 1.0], beta: [0.0, 0.0], eps: 1e-5),
                    residualSkip: true
                ),
                MLPLayerSpec(
                    inDim: 2, outDim: 1,
                    weights: [[0.7, -0.3]],
                    biases: [0.05],
                    activation: "linear",
                    layerNorm: nil,
                    residualSkip: false
                ),
            ]),
            ensembleBlend: EnsembleBlendSpec(mlpWeight: 0.4, linearWeight: 0.6, onlineRlsWeight: 0.3),
            featureImportance: [
                FeatureImportanceSpec(feature: "f0", importance: 0.6, directionSign: 1.0, highLabel: "f0 high", lowLabel: "f0 low"),
                FeatureImportanceSpec(feature: "f1", importance: 0.4, directionSign: -1.0, highLabel: "f1 high", lowLabel: "f1 low"),
            ],
            onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 1])
        )

        let pred = NeuralInferenceKernel.predict(
            head: head,
            rawFeatures: ["f0": 14.0, "f1": Double.nan],
            onlineState: nil,
            higherIsBetter: false
        )

        let z0 = 2.0, z1 = 0.0
        let yLin = -0.25 + 0.8 * z0 - 0.4 * z1
        let pre0 = 0.1 + 0.5 * z0 - 0.2 * z1
        let pre1 = -0.1 + 0.1 * z0 + 0.6 * z1
        let mu = 0.5 * (pre0 + pre1)
        let vr = 0.5 * ((pre0 - mu) * (pre0 - mu) + (pre1 - mu) * (pre1 - mu))
        let ln0 = (pre0 - mu) / sqrt(vr + 1e-5)
        let ln1 = (pre1 - mu) / sqrt(vr + 1e-5)
        let h0 = (ln0 / (1.0 + exp(-ln0))) + z0
        let h1 = (ln1 / (1.0 + exp(-ln1))) + z1
        let yMlp = 0.05 + 0.7 * h0 - 0.3 * h1
        let expectedBase = 0.4 * yMlp + 0.6 * yLin
        let expectedProb = 1.0 / (1.0 + exp(-expectedBase))

        XCTAssertEqual(pred.rawLinear ?? .nan, yLin, accuracy: 1e-12)
        XCTAssertEqual(pred.rawMlp ?? .nan, yMlp, accuracy: 1e-12)
        XCTAssertEqual(pred.rawBase, expectedBase, accuracy: 1e-12)
        XCTAssertEqual(pred.value, expectedProb, accuracy: 1e-12)
        XCTAssertFalse(pred.usedOnlineAdaptation)
        XCTAssertEqual(pred.topDrivers.first?.feature, "f0")
        XCTAssertEqual(pred.topDrivers.first?.label, "f0 high")
    }

    // MARK: - 4. On-Device Online Continual Learning (RLS, EWMA, Bayesian Guardrails)

    func testOnlineRLSEWMABayesianAdaptationAndBoundedGuardrails() throws {
        let sleepArtifact = try XCTUnwrap(ExpertsModelBundle.embeddedFallback.artifact(for: .sleep))
        let floorHead = try XCTUnwrap(sleepArtifact.head(named: "tonight_floor_bpm"))
        let cfg = try XCTUnwrap(floorHead.onlineLearning)

        let feats: [String: Double] = [
            "nn_hr_bpm": 50.0,
            "nn_hr_roll7_bpm": 50.0,
            "onset_stress_60m_mean": 25.0,
            "in_sleep_stress_mean": 18.0,
            "cycle_trimp_lag0": 0.0,
        ]
        let basePred = NeuralInferenceKernel.predict(head: floorHead, rawFeatures: feats, onlineState: nil)

        var rlsState: RLSHeadOnlineState? = nil
        let targetFloor = basePred.value - 3.0
        for _ in 0..<16 {
            rlsState = NeuralInferenceKernel.applyRLSUpdate(
                state: rlsState,
                head: floorHead,
                rawFeatures: feats,
                yTrue: targetFloor
            )
        }
        let adaptedRls = try XCTUnwrap(rlsState)
        XCTAssertEqual(adaptedRls.nUpdates, 16)

        let wNorm = sqrt(adaptedRls.weights.reduce(0.0) { $0 + $1 * $1 })
        XCTAssertLessThanOrEqual(wNorm, cfg.maxWeightDriftL2 + 1e-9)
        let d = adaptedRls.weights.count
        for i in 0..<d {
            let diag = adaptedRls.pMatrix[i * d + i]
            XCTAssertGreaterThanOrEqual(diag, 1e-4 - 1e-12)
            XCTAssertLessThanOrEqual(diag, 2.0 + 1e-12)
            for j in (i + 1)..<d {
                XCTAssertEqual(adaptedRls.pMatrix[i * d + j], adaptedRls.pMatrix[j * d + i], accuracy: 1e-12)
            }
        }

        var payload = ExpertOnlineStatePayload(expertId: ExpertDomain.sleep.rawValue)
        payload.rlsHeads[floorHead.headId] = adaptedRls
        let adaptedPred = NeuralInferenceKernel.predict(head: floorHead, rawFeatures: feats, onlineState: payload)
        XCTAssertTrue(adaptedPred.usedOnlineAdaptation)
        XCTAssertLessThan(adaptedPred.value, basePred.value - 0.25)

        // Outlier stability check
        var outlierRls = adaptedRls
        for _ in 0..<10 {
            outlierRls = try XCTUnwrap(NeuralInferenceKernel.applyRLSUpdate(
                state: outlierRls,
                head: floorHead,
                rawFeatures: feats,
                yTrue: 999.0
            ))
        }
        let outlierNorm = sqrt(outlierRls.weights.reduce(0.0) { $0 + $1 * $1 })
        XCTAssertLessThanOrEqual(outlierNorm, cfg.maxWeightDriftL2 + 1e-9)
        XCTAssertTrue(outlierRls.weights.allSatisfy(\.isFinite))

        // EWMA convergence check
        var ewma: EWMAMetricOnlineState? = nil
        for _ in 0..<25 {
            ewma = NeuralInferenceKernel.applyEWMAUpdate(state: ewma, observedValue: 47.0, alpha: 0.15, priorMean: 52.0, priorStd: 4.0)
        }
        XCTAssertLessThan(ewma?.mean ?? 99.0, 47.5)

        // Bayesian soreness prior update + decay + clear increments
        let epoch1: Int64 = 1_797_000_000
        let epoch2: Int64 = epoch1 + 3 * 86_400
        let calfSel = try XCTUnwrap(BodyRegionSelection(regionId: "back_calf_l", severity: 2))
        var priors = NeuralInferenceKernel.applyBayesianSorenessUpdate(
            priors: [:], sportGroup: "running", selections: [calfSel], completedAtEpoch: epoch1
        )
        priors = NeuralInferenceKernel.applyBayesianSorenessUpdate(
            priors: priors, sportGroup: "running", selections: [calfSel], completedAtEpoch: epoch2
        )
        let calfPrior = try XCTUnwrap(priors["running:calf"])
        XCTAssertEqual(calfPrior.eventsWithin(days: 14, of: epoch2), 2)
        XCTAssertGreaterThan(calfPrior.posteriorSorenessProb, 0.35)
        XCTAssertGreaterThan(calfPrior.posteriorSharpProb, 0.30)
        let kneePrior = try XCTUnwrap(priors["running:knee"])
        XCTAssertGreaterThan(kneePrior.betaClear, 5.0, "Unselected sport-relevant region must increment betaClear")
    }

    // MARK: - 5. Running Stop Microstructure (Synthetic + Dynamic Seed Archive)

    func testRunningStopMicrostructureSyntheticRegimesAndSensorSanitization() {
        // Case A: Brief <=30s red-light watch pause + optical HR spike 218 bpm + 3s post-pause GCT ramp artifact
        let briefSeries = makeSyntheticRunSeries(
            totalMovingSec: 600,
            watchPauses: [(atMovingSec: 250, pauseDurSec: 18, hrDrop: 3.0, postGctShift: 0.0, postSpeedShift: 0.0)],
            unpausedWalks: [],
            includeGct: true,
            injectHrSpikeAt: 100
        )
        let briefRes = RunningStopMicrostructureEngine.analyze(telemetry: briefSeries, subSport: .roadRun)
        XCTAssertEqual(briefRes.shortStopCount, 1)
        XCTAssertEqual(briefRes.longBreakCount, 0)
        XCTAssertEqual(briefRes.fatigueClassification, .tacticalTrafficOnly)
        XCTAssertLessThanOrEqual(briefRes.events[0].hrPreBpm ?? 0, 200.0)

        // Case B: Two >30s walk breaks that reset GCT (-7 ms each time) and lift post-stop EF
        let resetSeries = makeSyntheticRunSeries(
            totalMovingSec: 900,
            watchPauses: [
                (atMovingSec: 300, pauseDurSec: 75, hrDrop: 20.0, postGctShift: -7.0, postSpeedShift: 0.16),
                (atMovingSec: 600, pauseDurSec: 80, hrDrop: 22.0, postGctShift: -13.5, postSpeedShift: 0.30),
            ],
            unpausedWalks: [],
            includeGct: true,
            injectHrSpikeAt: nil
        )
        let resetRes = RunningStopMicrostructureEngine.analyze(telemetry: resetSeries, subSport: .roadRun)
        XCTAssertEqual(resetRes.longBreakCount, 2)
        XCTAssertEqual(resetRes.shortStopCount, 0)
        XCTAssertNotNil(resetRes.meanPostStopGctDeltaMs)
        XCTAssertLessThan(resetRes.meanPostStopGctDeltaMs ?? 0.0, -5.0)
        XCTAssertGreaterThan(resetRes.meanPostStopEfDeltaPct ?? 0.0, 3.0)
        XCTAssertEqual(resetRes.fatigueClassification, .neuromuscularReset)

        // Case C: Trail run with 0% GCT/VO + unpaused uphill walk break
        let trailSeries = makeSyntheticRunSeries(
            totalMovingSec: 720,
            watchPauses: [(atMovingSec: 220, pauseDurSec: 65, hrDrop: 18.0, postGctShift: 0.0, postSpeedShift: 0.05)],
            unpausedWalks: [(startSec: 460, durSec: 50)],
            includeGct: false,
            injectHrSpikeAt: nil
        )
        let trailRes = RunningStopMicrostructureEngine.analyze(telemetry: trailSeries, subSport: .trailRun)
        XCTAssertEqual(trailRes.longBreakCount, 2)
        XCTAssertNil(trailRes.meanPostStopGctDeltaMs, "Trail runs without GCT must leave GCT delta nil")
        XCTAssertGreaterThan(trailRes.totalStoppedSec, 100.0)
    }

    func testRunningStopMicrostructureOnSeedArchiveRuns() async throws {
        guard let repo = try openTempSeedRepo() else {
            throw XCTSkip("Seed archive not present")
        }

        // Dynamically resolve newest run and newest road/trail runs from the archive
        let latestRunId = try await repo.mostRecentRunWorkoutId()
        let resolvedLatestId = try XCTUnwrap(latestRunId)
        let allWorkouts = try await repo.fetchWorkouts()

        let rawLatest = try await repo.fetchWorkoutInspection(workoutId: resolvedLatestId)
        let latestInspection = try XCTUnwrap(rawLatest)
        XCTAssertTrue(BodyReviewEligibility.isRunningWorkout(
            sport: latestInspection.summary.sport,
            subSport: latestInspection.summary.subSport
        ))
        let latestTel = try XCTUnwrap(latestInspection.telemetry1Hz)
        let latestSub = SportSubType(rawValue: latestInspection.summary.subSport) ?? .roadRun
        let latestStops = RunningStopMicrostructureEngine.analyze(
            telemetry: latestTel,
            subSport: latestSub,
            elapsedSec: latestInspection.summary.elapsedSec
        )
        XCTAssertFalse(latestStops.coachTakeaway.isEmpty)
        if latestSub == .trailRun {
            XCTAssertNil(latestStops.meanPostStopGctDeltaMs, "Trail runs without GCT dynamics must emit nil GCT delta")
        }

        if let roadWorkout = allWorkouts.first(where: { $0.subSport == "road_run" }) {
            let rawRoad = try await repo.fetchWorkoutInspection(workoutId: roadWorkout.workoutId)
            let roadInspection = try XCTUnwrap(rawRoad)
            let roadTel = try XCTUnwrap(roadInspection.telemetry1Hz)
            let roadStops = RunningStopMicrostructureEngine.analyze(
                telemetry: roadTel,
                subSport: .roadRun,
                elapsedSec: roadInspection.summary.elapsedSec
            )
            XCTAssertFalse(roadStops.coachTakeaway.isEmpty)
            if roadStops.longBreakCount > 0 {
                XCTAssertNotNil(roadStops.meanHrr30Bpm)
            }
        }
    }

    // MARK: - 6. Body Review Eligibility Rules

    func testBodyReviewEligibilityRules() {
        var profile = PersonalProfileConfig.genericDefaults
        profile.bodyReviewCutoffDate = "2026-12-20"
        profile.bodyReviewEnableMostRecentRun = true
        profile.bodyReviewExtraWorkoutIds = ["extra_override_id"]

        let latestRun = makeDummyWorkout(id: "run_latest", sport: "running", subSport: "trail_run", localDate: "2026-12-15")
        let oldRun = makeDummyWorkout(id: "run_old", sport: "running", subSport: "road_run", localDate: "2026-12-10")
        let futureSwim = makeDummyWorkout(id: "swim_future", sport: "swimming", subSport: "open_water_swim", localDate: "2026-12-20")
        let futureBike = makeDummyWorkout(id: "bike_future", sport: "cycling", subSport: "road_cycling", localDate: "2026-12-22")
        let futureBoxing = makeDummyWorkout(id: "box_future", sport: "boxing", subSport: "boxing", localDate: "2026-12-22")
        let overrideBike = makeDummyWorkout(id: "extra_override_id", sport: "cycling", subSport: "road_cycling", localDate: "2026-11-01")

        XCTAssertTrue(BodyReviewEligibility.isEligible(workout: latestRun, mostRecentRunWorkoutId: "run_latest", hasExistingReview: false, profile: profile))
        XCTAssertFalse(BodyReviewEligibility.isEligible(workout: oldRun, mostRecentRunWorkoutId: "run_latest", hasExistingReview: false, profile: profile))
        XCTAssertTrue(BodyReviewEligibility.isEligible(workout: oldRun, mostRecentRunWorkoutId: "run_latest", hasExistingReview: true, profile: profile))
        XCTAssertTrue(BodyReviewEligibility.isEligible(workout: futureSwim, mostRecentRunWorkoutId: "run_latest", hasExistingReview: false, profile: profile))
        XCTAssertTrue(BodyReviewEligibility.isEligible(workout: futureBike, mostRecentRunWorkoutId: "run_latest", hasExistingReview: false, profile: profile))
        XCTAssertFalse(BodyReviewEligibility.isEligible(workout: futureBoxing, mostRecentRunWorkoutId: "run_latest", hasExistingReview: false, profile: profile))
        XCTAssertTrue(BodyReviewEligibility.isEligible(workout: overrideBike, mostRecentRunWorkoutId: "run_latest", hasExistingReview: false, profile: profile))
    }

    // MARK: - 7. SportsDoctorEngine (All Sports, Zero-Soreness, Unilateral Asymmetry, Recurrence, BSI Red Flag)

    func testSportsDoctorEngineAcrossSportsZeroSorenessAsymmetryAndRecurrence() throws {
        let nowEpoch: Int64 = 1_797_500_000
        let run = makeDummyWorkout(id: "r1", sport: "running", subSport: "road_run", localDate: "2026-12-20", distanceM: 8850, ascentM: 130, descentM: 120)

        let clearDiag = SportsDoctorEngine.diagnose(
            workout: run,
            frontRegions: [],
            backRegions: [],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: [:],
            nowEpoch: nowEpoch
        )
        XCTAssertEqual(clearDiag.overallRiskTier, .green)
        XCTAssertEqual(clearDiag.headline, "Body Cleared Load Cleanly")
        XCTAssertNil(clearDiag.redFlagWatch)
        XCTAssertFalse(clearDiag.expertIntegrationSentence.isEmpty)

        let leftCalf = try XCTUnwrap(BodyRegionSelection(regionId: "back_calf_l", severity: 1))
        let calfDiag = SportsDoctorEngine.diagnose(
            workout: run,
            frontRegions: [],
            backRegions: [leftCalf],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: ["gct_drift_pct": 4.8, "long_break_count_gt30s": 2.0],
            nowEpoch: nowEpoch
        )
        XCTAssertEqual(calfDiag.primaryFinding.ruleId, "run_calf_gct_fade")
        XCTAssertTrue(calfDiag.primaryFinding.isUnilateral)
        XCTAssertFalse(calfDiag.primaryFinding.isRecurring)
        XCTAssertEqual(calfDiag.overallRiskTier, .amber)
        XCTAssertTrue(calfDiag.primaryFinding.mechanism.contains("+4.8%"))

        let priorReview = BodyReviewRecord(
            workoutId: "r0",
            sportType: "road_run",
            completedAtEpoch: nowEpoch - 4 * 86_400,
            frontRegions: [],
            backRegions: [leftCalf],
            doctorDiagnosis: nil,
            updatedAtEpoch: nowEpoch - 4 * 86_400
        )
        let recurringDiag = SportsDoctorEngine.diagnose(
            workout: run,
            frontRegions: [],
            backRegions: [leftCalf],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: ["gct_drift_pct": 4.8],
            recentReviews: [priorReview],
            nowEpoch: nowEpoch
        )
        XCTAssertTrue(recurringDiag.primaryFinding.isRecurring)
        XCTAssertEqual(recurringDiag.overallRiskTier, .coral)

        let sharpShin = try XCTUnwrap(BodyRegionSelection(regionId: "front_shin_r", severity: 2))
        let shinDiag = SportsDoctorEngine.diagnose(
            workout: run,
            frontRegions: [sharpShin],
            backRegions: [],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: ["cadence_spm": 152.0],
            nowEpoch: nowEpoch
        )
        XCTAssertEqual(shinDiag.overallRiskTier, .coral)
        XCTAssertNotNil(shinDiag.redFlagWatch)
        XCTAssertTrue((shinDiag.redFlagWatch ?? "").localizedCaseInsensitiveContains("bone-stress"))

        let swim = makeDummyWorkout(id: "s1", sport: "swimming", subSport: "open_water_swim", localDate: "2026-12-20", distanceM: 1500, durationSec: 2400)
        let shoulder = try XCTUnwrap(BodyRegionSelection(regionId: "front_shoulder_r", severity: 1))
        let swimDiag = SportsDoctorEngine.diagnose(
            workout: swim,
            frontRegions: [shoulder],
            backRegions: [],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: ["duration_min": 40.0, "dps_m_per_cycle": 1.95, "water_temp_c": 15.2],
            nowEpoch: nowEpoch
        )
        XCTAssertEqual(swimDiag.primaryFinding.ruleId, "swim_front_shoulder_impingement")

        let bike = makeDummyWorkout(id: "b1", sport: "cycling", subSport: "road_cycling", localDate: "2026-12-20", distanceM: 38000, durationSec: 7800, ascentM: 610)
        let knee = try XCTUnwrap(BodyRegionSelection(regionId: "front_knee_l", severity: 1))
        let bikeDiag = SportsDoctorEngine.diagnose(
            workout: bike,
            frontRegions: [knee],
            backRegions: [],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: ["ascent_m": 610.0, "duration_min": 130.0],
            nowEpoch: nowEpoch
        )
        XCTAssertEqual(bikeDiag.primaryFinding.ruleId, "bike_knee_climbing_torque")
    }

    // MARK: - 8. SQLite Persistence & Continual Learning Wiring Across ALL 5 Experts

    func testSQLiteBodyReviewAndOnlineStatePersistenceIdempotency() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("coros-v10-db-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let dbPath = tmpDir.appendingPathComponent("v10_test.sqlite").path
        let dbManager = try DatabaseManager(path: dbPath)
        let repo = CorosRepository(databaseManager: dbManager)

        let nowEpoch: Int64 = 1_797_600_000
        let run = makeDummyWorkout(id: "w_persist_1", sport: "running", subSport: "road_run", localDate: "2026-12-20")
        let calf = try XCTUnwrap(BodyRegionSelection(regionId: "back_calf_l", severity: 1))
        let knee = try XCTUnwrap(BodyRegionSelection(regionId: "front_knee_l", severity: 1))
        let diag = SportsDoctorEngine.diagnose(
            workout: run,
            frontRegions: [knee],
            backRegions: [calf],
            priorNight: nil,
            stopMicrostructure: nil,
            extractedFeatures: ["gct_drift_pct": 4.1],
            nowEpoch: nowEpoch
        )
        let review = BodyReviewRecord(
            workoutId: run.workoutId,
            sportType: run.subSport,
            completedAtEpoch: nowEpoch,
            frontRegions: [knee],
            backRegions: [calf],
            doctorDiagnosis: diag,
            reviewVersion: 1,
            updatedAtEpoch: nowEpoch
        )

        try await repo.upsertBodyReview(review)
        let rawFetched = try await repo.fetchBodyReview(workoutId: run.workoutId)
        let fetched = try XCTUnwrap(rawFetched)
        XCTAssertEqual(fetched, review)
        let reviewedIds = try await repo.fetchReviewedWorkoutIds()
        XCTAssertTrue(reviewedIds.contains(run.workoutId))
        let recent = try await repo.fetchRecentBodyReviews(limit: 5)
        XCTAssertEqual(recent.count, 1)

        let first = try await ExpertsOrchestrator.recordObservationAndAdapt(
            repository: repo,
            expertId: .sleep,
            observationId: "night:2026-12-20",
            targetDate: "2026-12-20",
            rawFeatures: ["nn_hr_bpm": 49.0, "onset_stress_60m_mean": 24.0],
            observedTargets: ["tonight_floor_bpm": 48.0],
            observedMetrics: ["nn_hr_bpm": 48.0]
        )
        XCTAssertEqual(first.sampleCount, 1)

        let second = try await ExpertsOrchestrator.recordObservationAndAdapt(
            repository: repo,
            expertId: .sleep,
            observationId: "night:2026-12-20",
            targetDate: "2026-12-20",
            rawFeatures: ["nn_hr_bpm": 49.0, "onset_stress_60m_mean": 24.0],
            observedTargets: ["tonight_floor_bpm": 48.0],
            observedMetrics: ["nn_hr_bpm": 48.0]
        )
        XCTAssertEqual(second.sampleCount, 1, "Duplicate observationId must NOT double-count online updates")

        let priors1 = try await ExpertsOrchestrator.recordBodyReviewAndUpdatePriors(repository: repo, review: review)
        XCTAssertEqual(priors1.sampleCount, 1)
        let priors2 = try await ExpertsOrchestrator.recordBodyReviewAndUpdatePriors(repository: repo, review: review)
        XCTAssertEqual(priors2.sampleCount, 1)

        let allStates = try await repo.fetchAllExpertOnlinePayloads()
        XCTAssertNotNil(allStates["sleep"])
        XCTAssertNotNil(allStates["sports_doctor_priors"])
    }

    func testAllFiveExpertsContinualLearningWiredIdempotently() async throws {
        guard let repo = try openTempSeedRepo() else {
            throw XCTSkip("Seed archive not present")
        }

        // 1. Ingest synthetic run, swim, and bike workouts via `upsertWorkoutWithTelemetry`
        //    -> must automatically adapt `.running`, `.swimming`, and `.cycling` online states!
        let runSeries = makeSyntheticRunSeries(
            totalMovingSec: 360,
            watchPauses: [(atMovingSec: 180, pauseDurSec: 50, hrDrop: 16.0, postGctShift: -4.0, postSpeedShift: 0.1)],
            unpausedWalks: [],
            includeGct: true,
            injectHrSpikeAt: nil
        )
        let runUpsert = WorkoutUpsertRecord(
            workoutId: "synth_cl_run_1",
            sport: "running",
            subSport: "road_run",
            modality: "road_trail_run",
            startUtcEpoch: 1_800_000_000,
            endUtcEpoch: 1_800_002_400,
            tzOffsetMin: -480,
            localDate: "2027-02-01",
            targetSleepBioDate: "2027-02-02",
            localStartHr: 9.0,
            localEndHr: 9.7,
            durationSec: 2400,
            elapsedSec: 2500,
            distanceM: 6400,
            avgHrBpm: 162.0,
            trimpExp: 72.0,
            avgSpeedMps: 2.75,
            avgCadence: 79.0,
            avgStanceTimeMs: 274.0,
            isOutdoor: true,
            recordCount: runSeries.count,
            parseWarnings: 0
        )
        let swimUpsert = WorkoutUpsertRecord(
            workoutId: "synth_cl_swim_1",
            sport: "swimming",
            subSport: "open_water_swim",
            modality: "open_water_swim",
            startUtcEpoch: 1_800_086_400,
            endUtcEpoch: 1_800_088_500,
            tzOffsetMin: -480,
            localDate: "2027-02-02",
            targetSleepBioDate: "2027-02-03",
            localStartHr: 8.5,
            localEndHr: 9.1,
            durationSec: 2100,
            distanceM: 1400,
            avgHrBpm: 108.0,
            trimpExp: 18.0,
            avgSpeedMps: 0.68,
            avgCadence: 18.0,
            isOutdoor: true,
            avgTempC: 15.6,
            recordCount: 100,
            parseWarnings: 0
        )
        let bikeUpsert = WorkoutUpsertRecord(
            workoutId: "synth_cl_bike_1",
            sport: "cycling",
            subSport: "road_cycling",
            modality: "road_cycling",
            startUtcEpoch: 1_800_172_800,
            endUtcEpoch: 1_800_180_000,
            tzOffsetMin: -480,
            localDate: "2027-02-03",
            targetSleepBioDate: "2027-02-04",
            localStartHr: 10.0,
            localEndHr: 12.0,
            durationSec: 7200,
            distanceM: 36000,
            totalAscentM: 580,
            avgHrBpm: 136.0,
            trimpExp: 175.0,
            avgSpeedMps: 5.0,
            isOutdoor: true,
            recordCount: 100,
            parseWarnings: 0
        )

        try await repo.upsertWorkoutWithTelemetry(workout: runUpsert, telemetry: runSeries, gpsPolyline: nil)
        try await repo.upsertWorkoutWithTelemetry(workout: swimUpsert, telemetry: nil, gpsPolyline: nil)
        try await repo.upsertWorkoutWithTelemetry(workout: bikeUpsert, telemetry: nil, gpsPolyline: nil)

        // Re-upserting the exact same run must be strictly idempotent (zero double-counting!)
        let runStateBeforeDup = try await repo.fetchExpertOnlineState(expertId: ExpertDomain.running.rawValue)
        let runSamplesBeforeDup = try XCTUnwrap(runStateBeforeDup).sampleCount
        XCTAssertEqual(runSamplesBeforeDup, 1)
        try await repo.upsertWorkoutWithTelemetry(workout: runUpsert, telemetry: runSeries, gpsPolyline: nil)
        let runStateAfterDup = try await repo.fetchExpertOnlineState(expertId: ExpertDomain.running.rawValue)
        XCTAssertEqual(runStateAfterDup?.sampleCount, runSamplesBeforeDup)

        // 2. Recompute recent worn dates (including next-night pairing for synthetic swim & bike)
        //    -> must adapt `.sleep` (incl. delayed crash_3d_prob), `.athleteTwin` (incl. 7d horizon),
        //       plus `.swimming` (`recovery_boost_prob`) and `.cycling` (`next_night_floor_delta_bpm`, `sleep_hangover_prob`)!
        let allNights = try await repo.fetchAllDailyNights()
        let recentWornDates = allNights.filter(\.hasMainSleep).suffix(10).map(\.bioDate)
        let latestWornDate = try XCTUnwrap(recentWornDates.last)

        // Pair synthetic swim & bike directly onto `latestWornDate` so `applyOnlineUpdateIfNew` updates next-night targets too
        let pairedSwim = WorkoutUpsertRecord(
            workoutId: "synth_cl_swim_paired",
            sport: "swimming",
            subSport: "open_water_swim",
            modality: "open_water_swim",
            startUtcEpoch: 1_796_800_000,
            endUtcEpoch: 1_796_802_100,
            tzOffsetMin: -480,
            localDate: latestWornDate,
            targetSleepBioDate: latestWornDate,
            localStartHr: 8.5,
            durationSec: 2100,
            distanceM: 1400,
            avgHrBpm: 106.0,
            trimpExp: 16.0,
            avgSpeedMps: 0.70,
            avgCadence: 18.0,
            isOutdoor: true,
            avgTempC: 15.8,
            recordCount: 10,
            parseWarnings: 0
        )
        let pairedBike = WorkoutUpsertRecord(
            workoutId: "synth_cl_bike_paired",
            sport: "cycling",
            subSport: "road_cycling",
            modality: "road_cycling",
            startUtcEpoch: 1_796_800_000,
            endUtcEpoch: 1_796_807_200,
            tzOffsetMin: -480,
            localDate: latestWornDate,
            targetSleepBioDate: latestWornDate,
            localStartHr: 10.0,
            durationSec: 7200,
            distanceM: 35000,
            totalAscentM: 560,
            avgHrBpm: 138.0,
            trimpExp: 170.0,
            avgSpeedMps: 4.9,
            isOutdoor: true,
            recordCount: 10,
            parseWarnings: 0
        )
        try await repo.upsertWorkoutWithTelemetry(workout: pairedSwim, telemetry: nil, gpsPolyline: nil)
        try await repo.upsertWorkoutWithTelemetry(workout: pairedBike, telemetry: nil, gpsPolyline: nil)

        try await ExpertsOrchestrator.applyOnlineUpdateIfNew(repository: repo, bioDates: recentWornDates)
        let statesAfterFirst = try await repo.fetchAllExpertOnlinePayloads()

        // All 5 ML experts must now have live adapted RLS & EWMA state persisted in SQLite!
        for domain in ExpertDomain.allCases {
            let state = try XCTUnwrap(statesAfterFirst[domain.rawValue], "Missing online state for \(domain.rawValue)")
            XCTAssertGreaterThan(state.sampleCount, 0, "\(domain.rawValue) must record >= 1 online adaptation")
            XCTAssertFalse(state.rlsHeads.isEmpty, "\(domain.rawValue) must update >= 1 RLS head")
        }

        // Verify delayed & cross-night heads specifically updated
        let sleepState = try XCTUnwrap(statesAfterFirst["sleep"])
        XCTAssertNotNil(sleepState.rlsHeads["tonight_floor_bpm"])
        XCTAssertNotNil(sleepState.rlsHeads["crash_3d_prob"])
        let twinState = try XCTUnwrap(statesAfterFirst["athlete_twin"])
        XCTAssertNotNil(twinState.rlsHeads["holistic_readiness_score"])
        XCTAssertNotNil(twinState.rlsHeads["overreaching_7d_prob"])
        let bikeState = try XCTUnwrap(statesAfterFirst["cycling"])
        XCTAssertNotNil(bikeState.rlsHeads["durability_score"])
        XCTAssertNotNil(bikeState.rlsHeads["next_night_floor_delta_bpm"])
        XCTAssertNotNil(bikeState.rlsHeads["sleep_hangover_prob"])
        let swimState = try XCTUnwrap(statesAfterFirst["swimming"])
        XCTAssertNotNil(swimState.rlsHeads["swim_efficiency_score"])
        XCTAssertNotNil(swimState.rlsHeads["recovery_boost_prob"])

        // Re-running `applyOnlineUpdateIfNew` on the exact same dates must be 100% idempotent!
        try await ExpertsOrchestrator.applyOnlineUpdateIfNew(repository: repo, bioDates: recentWornDates)
        let statesAfterRepeat = try await repo.fetchAllExpertOnlinePayloads()
        for domain in ExpertDomain.allCases {
            XCTAssertEqual(
                statesAfterRepeat[domain.rawValue]?.sampleCount,
                statesAfterFirst[domain.rawValue]?.sampleCount,
                "Repeat online update for \(domain.rawValue) must not double-count"
            )
        }
    }

    // MARK: - 9. Inter-Expert Council (Workout & Sleep Evaluation + Tier-1 Safety Veto)

    func testInterExpertCouncilWorkoutAndSleepReportsAndZeroSlop() throws {
        var profile = PersonalProfileConfig.genericDefaults
        profile.athleteExpertTitle = "CUSTOM TWIN TITLE"

        let nowEpoch: Int64 = 1_797_700_000
        let run = makeDummyWorkout(id: "w_run_council", sport: "running", subSport: "road_run", localDate: "2026-12-20", distanceM: 8047, durationSec: 2700, ascentM: 120)
        let swim = makeDummyWorkout(id: "w_swim_council", sport: "swimming", subSport: "open_water_swim", localDate: "2026-12-19", distanceM: 1400, durationSec: 2100)
        let bike = makeDummyWorkout(id: "w_bike_council", sport: "cycling", subSport: "road_cycling", localDate: "2026-12-18", distanceM: 36000, durationSec: 7800, ascentM: 610)
        let workouts = [run, swim, bike]

        let prior = PriorNightSleepJoin(
            bioDate: "2026-12-20",
            hoursSinceWake: 3.0,
            nnHrBpm: 51.8,
            isBelow50bpmSaturation: false,
            hrHrvAntiphaseR: -0.56,
            seesawState: .reactive,
            lemursNadirBinPct: 83.0,
            hrvZscore28d: -0.9,
            sleepDebt3dMin: 260.0,
            isPostReturnWindow: false
        )

        let sharpShin = try XCTUnwrap(BodyRegionSelection(regionId: "front_shin_l", severity: 2))
        let diag = SportsDoctorEngine.diagnose(
            workout: run,
            frontRegions: [sharpShin],
            backRegions: [],
            priorNight: prior,
            stopMicrostructure: nil,
            extractedFeatures: ["cadence_spm": 150.0],
            nowEpoch: nowEpoch
        )
        let review = BodyReviewRecord(
            workoutId: run.workoutId,
            sportType: run.subSport,
            completedAtEpoch: nowEpoch,
            frontRegions: [sharpShin],
            backRegions: [],
            doctorDiagnosis: diag,
            updatedAtEpoch: nowEpoch
        )

        let runTel = makeSyntheticRunSeries(
            totalMovingSec: 600,
            watchPauses: [(atMovingSec: 300, pauseDurSec: 70, hrDrop: 18.0, postGctShift: -5.0, postSpeedShift: 0.12)],
            unpausedWalks: [],
            includeGct: true,
            injectHrSpikeAt: nil
        )
        let runReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
            record: WorkoutInspectionRecord(summary: run, telemetry1Hz: runTel, priorNight: prior),
            allNights: [],
            allWorkouts: workouts,
            bodyReview: review,
            recentReviews: [review],
            onlineStates: [:],
            bundle: .embeddedFallback,
            profile: profile
        )
        XCTAssertEqual(runReport.leadExpert.expertId, .running)
        XCTAssertEqual(runReport.athleteTwinBrief.title, "CUSTOM TWIN TITLE")
        XCTAssertEqual(runReport.conference.arbitrationTier, 1, "Coral Sports Doctor finding must trigger Tier-1 safety veto")
        XCTAssertNotNil(runReport.stopMicrostructure)
        XCTAssertNotNil(runReport.sportsDoctorDiagnosis)

        let swimReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
            record: WorkoutInspectionRecord(summary: swim, telemetry1Hz: nil, priorNight: nil),
            allNights: [],
            allWorkouts: workouts,
            bodyReview: nil,
            recentReviews: [],
            onlineStates: [:],
            bundle: .embeddedFallback,
            profile: profile
        )
        XCTAssertEqual(swimReport.leadExpert.expertId, .swimming)

        let bikeReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
            record: WorkoutInspectionRecord(summary: bike, telemetry1Hz: nil, priorNight: nil),
            allNights: [],
            allWorkouts: workouts,
            bodyReview: nil,
            recentReviews: [],
            onlineStates: [:],
            bundle: .embeddedFallback,
            profile: profile
        )
        XCTAssertEqual(bikeReport.leadExpert.expertId, .cycling)

        let snap = makeTestSnapshot(nnHr: 48.2, hrv: 96.0, stress: 24.0, diff7d: 11.4, slope3h: -1.3, isPostReturn: false, isTrough: false)
        let sleepReport = ExpertsOrchestrator.evaluateSleepCouncil(
            snapshot: snap,
            nightRow: nil,
            allNights: [],
            allWorkouts: workouts,
            recentReviews: [],
            onlineStates: [:],
            bundle: .embeddedFallback,
            profile: profile
        )
        XCTAssertEqual(sleepReport.sleepExpert.expertId, .sleep)
        XCTAssertEqual(sleepReport.athleteTwin.title, "CUSTOM TWIN TITLE")
        XCTAssertEqual(sleepReport.conference.arbitrationTier, 5)
        XCTAssertNotNil(sleepReport.sleepQualityScore)
        XCTAssertNotNil(sleepReport.holisticReadinessScore)

        var textsToScan: [(String, String)] = []
        for report in [runReport, swimReport, bikeReport] {
            textsToScan.append(("lead_head", report.leadExpert.headline))
            textsToScan.append(("lead_sum", report.leadExpert.coachSummary))
            textsToScan.append(("lead_move", report.leadExpert.actionableMove))
            textsToScan.append(("sleep_sum", report.sleepExpertBrief.coachSummary))
            textsToScan.append(("twin_sum", report.athleteTwinBrief.coachSummary))
            textsToScan.append(("conf_head", report.conference.consensusHeadline))
            textsToScan.append(("conf_sum", report.conference.consensusSummary))
            textsToScan.append(("improving", report.whatsImproving))
            textsToScan.append(("matters", report.whatMattersMost))
            textsToScan.append(("next", report.nextSessionTarget))
            if let s = report.stopMicrostructure {
                textsToScan.append(("stop_takeaway", s.coachTakeaway))
            }
            if let d = report.sportsDoctorDiagnosis {
                textsToScan.append(("doc_head", d.headline))
                textsToScan.append(("doc_sum", d.clinicalSummary))
                textsToScan.append(("doc_int", d.expertIntegrationSentence))
                textsToScan.append(("doc_adj", d.nextSessionAdjustment))
                if let rf = d.redFlagWatch { textsToScan.append(("doc_rf", rf)) }
            }
        }
        textsToScan.append(("sleep_rep_head", sleepReport.sleepExpert.headline))
        textsToScan.append(("sleep_rep_sum", sleepReport.sleepExpert.coachSummary))
        textsToScan.append(("sleep_rep_twin", sleepReport.athleteTwin.coachSummary))
        textsToScan.append(("sleep_rep_target", sleepReport.tonightTarget))

        for rule in ExpertsModelBundle.embeddedFallback.sportsDoctorGraph.rules {
            textsToScan.append(("rule_\(rule.ruleId)_head", rule.headline))
            textsToScan.append(("rule_\(rule.ruleId)_mech", rule.physiologicalMechanism))
            textsToScan.append(("rule_\(rule.ruleId)_diff", rule.differentialCheck))
            textsToScan.append(("rule_\(rule.ruleId)_adj", rule.nextSessionAdjustment))
            if let rf = rule.redFlagWatch { textsToScan.append(("rule_\(rule.ruleId)_rf", rf)) }
            for step in rule.recoveryProtocol {
                textsToScan.append(("rule_\(rule.ruleId)_step", step))
            }
        }
        for (_, art) in ExpertsModelBundle.embeddedFallback.experts {
            for head in art.heads {
                for fi in head.featureImportance {
                    textsToScan.append(("fi_\(fi.feature)_hi", fi.highLabel))
                    textsToScan.append(("fi_\(fi.feature)_lo", fi.lowLabel))
                }
            }
        }

        for (origin, text) in textsToScan {
            for banned in PersonalResearchEngine.bannedSlopTokens {
                XCTAssertFalse(
                    text.localizedCaseInsensitiveContains(banned),
                    "Banned slop token '\(banned)' found in \(origin): \(text)"
                )
            }
        }
    }

    // MARK: - 10. Zero-PII Public Fallback Verification (Dynamic Runtime Token Check)

    func testZeroPIIInEmbeddedFallbackAndExampleBundle() async throws {
        // Verify embeddedFallback and genericDefaults are purely synthetic & non-personal
        let fallback = ExpertsModelBundle.embeddedFallback
        XCTAssertTrue(fallback.isExampleFallback)
        XCTAssertEqual(fallback.experts.count, 5)
        for (k, art) in fallback.experts {
            XCTAssertEqual(art.trainingSampleCount, 0, "embeddedFallback \(k) must report 0 personal training samples")
        }

        let defaults = PersonalProfileConfig.genericDefaults
        XCTAssertEqual(defaults.athleteDisplayName, "Athlete")
        XCTAssertEqual(defaults.athleteExpertTitle, "ATHLETE TWIN")
        XCTAssertTrue(defaults.destinationDisplayAliases.isEmpty)
        XCTAssertTrue(defaults.crashEpisodeStories.isEmpty)
        XCTAssertTrue(defaults.bodyReviewExtraWorkoutIds.isEmpty)

        // Dynamically harvest personal tokens from gitignored local files when present on host
        var dynamicPersonalTokens: [String] = []
        let localProfileURL = Self.iosResourcesDir().appendingPathComponent("personal_profile.local.json")
        if FileManager.default.fileExists(atPath: localProfileURL.path),
           let data = try? Data(contentsOf: localProfileURL),
           let localProfile = try? JSONDecoder().decode(PersonalProfileConfig.self, from: data) {
            if localProfile.athleteDisplayName != defaults.athleteDisplayName {
                dynamicPersonalTokens.append(localProfile.athleteDisplayName)
            }
            if localProfile.athleteExpertTitle != defaults.athleteExpertTitle {
                dynamicPersonalTokens.append(localProfile.athleteExpertTitle)
            }
            if localProfile.cyclingHillsName != defaults.cyclingHillsName {
                dynamicPersonalTokens.append(localProfile.cyclingHillsName)
            }
            if localProfile.cyclingRegionShort != defaults.cyclingRegionShort {
                dynamicPersonalTokens.append(localProfile.cyclingRegionShort)
            }
            for (k, _) in localProfile.destinationDisplayAliases where k.count >= 4 {
                dynamicPersonalTokens.append(k)
            }
            if let crashId = localProfile.defaultSelectedCrashId, !crashId.isEmpty {
                dynamicPersonalTokens.append(crashId)
            }
        }

        if let repo = try openTempSeedRepo(),
           let latestId = try await repo.mostRecentRunWorkoutId() {
            dynamicPersonalTokens.append(latestId)
        }

        let fallbackData = try JSONEncoder().encode(fallback)
        let fallbackStr = String(data: fallbackData, encoding: .utf8) ?? ""
        for token in dynamicPersonalTokens {
            XCTAssertFalse(
                fallbackStr.localizedCaseInsensitiveContains(token),
                "Personal token from local profile leaked into embeddedFallback"
            )
        }

        let exampleWeightsURL = Self.iosResourcesDir().appendingPathComponent("experts_weights.example.json")
        if FileManager.default.fileExists(atPath: exampleWeightsURL.path) {
            let raw = try String(contentsOf: exampleWeightsURL, encoding: .utf8)
            for token in dynamicPersonalTokens {
                XCTAssertFalse(
                    raw.localizedCaseInsensitiveContains(token),
                    "Personal token from local profile leaked into experts_weights.example.json"
                )
            }
            XCTAssertTrue(ExpertWeightsStore.load(from: exampleWeightsURL, isLocal: false))
            XCTAssertTrue(ExpertWeightsStore.current.isExampleFallback)
            XCTAssertEqual(ExpertWeightsStore.current.experts.count, 5)
            for (k, art) in ExpertWeightsStore.current.experts {
                XCTAssertEqual(art.trainingSampleCount, 0, "example bundle \(k) must report 0 personal training samples")
            }
        }

        let exampleProfileURL = Self.iosResourcesDir().appendingPathComponent("personal_profile.example.json")
        if FileManager.default.fileExists(atPath: exampleProfileURL.path) {
            let raw = try String(contentsOf: exampleProfileURL, encoding: .utf8)
            for token in dynamicPersonalTokens {
                XCTAssertFalse(
                    raw.localizedCaseInsensitiveContains(token),
                    "Personal token from local profile leaked into personal_profile.example.json"
                )
            }
        }
    }

    // MARK: - 11. Python <-> Swift Forward-Pass Numerical Parity (< 1e-6)

    func testPythonSwiftForwardPassNumericalParity() throws {
        let repoRoot = Self.repoRootDir()
        let parityURL = repoRoot.appendingPathComponent("data/gold/v10_ml_training_results.json")
        let localWeightsURL = Self.iosResourcesDir().appendingPathComponent("experts_weights.local.json")
        let exampleWeightsURL = Self.iosResourcesDir().appendingPathComponent("experts_weights.example.json")

        guard FileManager.default.fileExists(atPath: parityURL.path),
              FileManager.default.fileExists(atPath: localWeightsURL.path),
              FileManager.default.fileExists(atPath: exampleWeightsURL.path) else {
            throw XCTSkip("ML training artifacts not yet exported")
        }

        let localBundle = try JSONDecoder().decode(ExpertsModelBundle.self, from: Data(contentsOf: localWeightsURL))
        let exampleBundle = try JSONDecoder().decode(ExpertsModelBundle.self, from: Data(contentsOf: exampleWeightsURL))
        XCTAssertEqual(localBundle.experts.count, 5)
        XCTAssertEqual(exampleBundle.experts.count, 5)

        for (bundleName, bundle) in [("local", localBundle), ("example", exampleBundle)] {
            for rule in bundle.sportsDoctorGraph.rules {
                let joined = "\(rule.headline) \(rule.physiologicalMechanism) \(rule.differentialCheck) \(rule.nextSessionAdjustment) \(rule.redFlagWatch ?? "") \(rule.recoveryProtocol.joined(separator: " "))"
                for banned in PersonalResearchEngine.bannedSlopTokens {
                    XCTAssertFalse(
                        joined.localizedCaseInsensitiveContains(banned),
                        "Banned token '\(banned)' in \(bundleName) rule \(rule.ruleId)"
                    )
                }
            }
            for (_, art) in bundle.experts {
                for head in art.heads {
                    for fi in head.featureImportance {
                        for banned in PersonalResearchEngine.bannedSlopTokens {
                            XCTAssertFalse(fi.highLabel.localizedCaseInsensitiveContains(banned), "Banned token '\(banned)' in \(bundleName) \(fi.feature) highLabel")
                            XCTAssertFalse(fi.lowLabel.localizedCaseInsensitiveContains(banned), "Banned token '\(banned)' in \(bundleName) \(fi.feature) lowLabel")
                        }
                    }
                }
            }
        }

        let rawObj = try JSONSerialization.jsonObject(with: Data(contentsOf: parityURL)) as? [String: Any]
        let vectors = (rawObj?["parity_test_vectors"] as? [[String: Any]])
            ?? (rawObj?["parity_vectors"] as? [[String: Any]])
            ?? []
        XCTAssertGreaterThanOrEqual(vectors.count, 10, "Expected >= 10 Python parity vectors")

        var maxAbsError = 0.0
        var checkedCount = 0

        for vec in vectors {
            let vectorId = (vec["vector_id"] as? String) ?? "unknown"
            let bundleKind = (vec["bundle"] as? String) ?? (vec["bundle_type"] as? String) ?? "local"
            let bundle = bundleKind.lowercased().contains("example") ? exampleBundle : localBundle
            guard let expertId = (vec["expert_id"] as? String) ?? (vec["expert"] as? String),
                  let headId = (vec["head_id"] as? String) ?? (vec["head"] as? String),
                  let rawInputDict = (vec["input_features"] as? [String: Any])
                    ?? (vec["features"] as? [String: Any])
                    ?? (vec["inputs"] as? [String: Any]),
                  let artifact = bundle.experts[expertId],
                  let head = artifact.head(named: headId) else {
                XCTFail("Could not resolve parity vector \(vectorId)")
                continue
            }

            var features: [String: Double] = [:]
            for (k, v) in rawInputDict {
                if let d = v as? Double, d.isFinite {
                    features[k] = d
                } else if let n = v as? NSNumber {
                    let d = n.doubleValue
                    if d.isFinite { features[k] = d }
                }
            }

            var onlinePayload: ExpertOnlineStatePayload? = nil
            if let rlsDict = vec["online_rls_state"] as? [String: Any],
               let rawWeights = rlsDict["weights"] as? [Any] {
                let weights = rawWeights.compactMap { ($0 as? NSNumber)?.doubleValue }
                let nObs = (rlsDict["n_obs"] as? NSNumber)?.intValue ?? 0
                var payload = ExpertOnlineStatePayload(expertId: expertId)
                payload.rlsHeads[headId] = RLSHeadOnlineState(
                    headId: headId,
                    weights: weights,
                    pMatrix: [],
                    nUpdates: nObs
                )
                onlinePayload = payload
            }

            let pred = NeuralInferenceKernel.predict(head: head, rawFeatures: features, onlineState: onlinePayload)
            let expectedDict = (vec["expected"] as? [String: Any]) ?? vec

            if let expZ = (expectedDict["standardized_z"] as? [Any])?.compactMap({ ($0 as? NSNumber)?.doubleValue }) {
                XCTAssertEqual(pred.zScores.count, expZ.count, "z-score length mismatch on \(vectorId)")
                for (i, ez) in expZ.enumerated() where i < pred.zScores.count {
                    let err = abs(pred.zScores[i] - ez)
                    maxAbsError = max(maxAbsError, err)
                    XCTAssertLessThan(err, 1e-6, "z[\(i)] mismatch on \(vectorId): swift=\(pred.zScores[i]) py=\(ez)")
                }
            }
            if let expLin = (expectedDict["linear_raw"] as? NSNumber)?.doubleValue, let gotLin = pred.rawLinear {
                let err = abs(gotLin - expLin)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "linear_raw mismatch on \(vectorId): swift=\(gotLin) py=\(expLin)")
            }
            if let expMlp = (expectedDict["mlp_raw"] as? NSNumber)?.doubleValue, let gotMlp = pred.rawMlp {
                let err = abs(gotMlp - expMlp)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "mlp_raw mismatch on \(vectorId): swift=\(gotMlp) py=\(expMlp)")
            }
            if let expBlend = (expectedDict["blended_raw"] as? NSNumber)?.doubleValue {
                let err = abs(pred.rawBase - expBlend)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "blended_raw mismatch on \(vectorId): swift=\(pred.rawBase) py=\(expBlend)")
            }
            if let expAlpha = (expectedDict["online_alpha"] as? NSNumber)?.doubleValue {
                let err = abs(pred.onlineBlendAlpha - expAlpha)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "online_alpha mismatch on \(vectorId): swift=\(pred.onlineBlendAlpha) py=\(expAlpha)")
            }
            if let expDelta = (expectedDict["online_delta"] as? NSNumber)?.doubleValue {
                let err = abs(pred.onlineDelta - expDelta)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "online_delta mismatch on \(vectorId): swift=\(pred.onlineDelta) py=\(expDelta)")
            }
            if let expComb = (expectedDict["combined_raw"] as? NSNumber)?.doubleValue {
                let err = abs(pred.rawCombined - expComb)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "combined_raw mismatch on \(vectorId): swift=\(pred.rawCombined) py=\(expComb)")
            }
            if let expFinal = (expectedDict["final_output"] as? NSNumber)?.doubleValue
                ?? (expectedDict["expected_output"] as? NSNumber)?.doubleValue {
                let err = abs(pred.value - expFinal)
                maxAbsError = max(maxAbsError, err)
                XCTAssertLessThan(err, 1e-6, "final_output mismatch on \(vectorId): swift=\(pred.value) py=\(expFinal)")
                checkedCount += 1
            }
        }

        XCTAssertEqual(checkedCount, vectors.count, "Every parity vector must be checked")
        XCTAssertGreaterThanOrEqual(checkedCount, 10, "Must verify >= 10 Python<->Swift parity vectors")
        XCTAssertLessThan(maxAbsError, 1e-6, "Max Python<->Swift forward-pass error was \(maxAbsError)")
        print("[V10 PARITY] Verified \(checkedCount)/\(vectors.count) vectors (local + example + online RLS) — maxAbsError = \(String(format: "%.3e", maxAbsError))")
    }

    // MARK: - 12. End-to-End Dynamic Seed Archive + Local Trained Weights Across All 5 Experts & Clinical Rules

    func testEndToEndLocalWeightsOnSeedWorkoutsAndSleepNights() async throws {
        let localWeightsURL = Self.iosResourcesDir().appendingPathComponent("experts_weights.local.json")
        let localProfileURL = Self.iosResourcesDir().appendingPathComponent("personal_profile.local.json")
        guard FileManager.default.fileExists(atPath: localWeightsURL.path),
              let repo = try openTempSeedRepo() else {
            throw XCTSkip("Local weights or seed archive not present")
        }

        XCTAssertTrue(ExpertWeightsStore.load(from: localWeightsURL, isLocal: true))
        XCTAssertTrue(ExpertWeightsStore.isUsingLocalWeights)
        if FileManager.default.fileExists(atPath: localProfileURL.path) {
            XCTAssertTrue(PersonalProfileStore.load(from: localProfileURL))
        }
        let bundle = ExpertWeightsStore.current
        let profile = PersonalProfileStore.current
        XCTAssertGreaterThanOrEqual(bundle.sportsDoctorGraph.rules.count, 30)

        let allNights = try await repo.fetchAllDailyNights()
        let allWorkouts = try await repo.fetchWorkouts()

        var outputsToScan: [String] = []
        var sampleReview: BodyReviewRecord? = nil

        // 1. Trail run (0% GCT/VO) + Body Review on calf/knee
        if let trailSummary = allWorkouts.first(where: { $0.subSport == "trail_run" }) {
            let rawTrail = try await repo.fetchWorkoutInspection(workoutId: trailSummary.workoutId)
            let trail = try XCTUnwrap(rawTrail)
            let trailStops = trail.telemetry1Hz.map {
                RunningStopMicrostructureEngine.analyze(telemetry: $0, subSport: .trailRun, elapsedSec: trail.summary.elapsedSec)
            }
            let trailFeats = ExpertsOrchestrator.extractRunningFeatures(
                workout: trail.summary, telemetry: trail.telemetry1Hz, priorNight: trail.priorNight, stopResult: trailStops
            )
            let calfL = try XCTUnwrap(BodyRegionSelection(regionId: "back_calf_l", severity: 1))
            let kneeR = try XCTUnwrap(BodyRegionSelection(regionId: "front_knee_r", severity: 1))
            let trailDiag = SportsDoctorEngine.diagnose(
                workout: trail.summary,
                frontRegions: [kneeR],
                backRegions: [calfL],
                priorNight: trail.priorNight,
                stopMicrostructure: trailStops,
                extractedFeatures: trailFeats,
                graph: bundle.sportsDoctorGraph
            )
            XCTAssertFalse(trailDiag.headline.isEmpty)
            XCTAssertFalse(trailDiag.expertIntegrationSentence.isEmpty)
            XCTAssertNotEqual(trailDiag.primaryFinding.ruleId, "run_calf_gct_fade", "Trail run must not match road/track-only GCT rule")

            let rev = BodyReviewRecord(
                workoutId: trail.summary.workoutId,
                sportType: trail.summary.subSport,
                completedAtEpoch: trail.summary.endUtcEpoch + 300,
                frontRegions: [kneeR],
                backRegions: [calfL],
                doctorDiagnosis: trailDiag,
                updatedAtEpoch: trail.summary.endUtcEpoch + 300
            )
            sampleReview = rev

            let trailReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
                record: trail,
                allNights: allNights,
                allWorkouts: allWorkouts,
                bodyReview: rev,
                recentReviews: [rev],
                onlineStates: [:],
                bundle: bundle,
                profile: profile
            )
            XCTAssertEqual(trailReport.leadExpert.expertId, .running)
            XCTAssertNotNil(trailReport.stopMicrostructure)
            XCTAssertNotNil(trailReport.sportsDoctorDiagnosis)
            outputsToScan.append(contentsOf: [
                trailReport.leadExpert.headline, trailReport.leadExpert.coachSummary, trailReport.leadExpert.actionableMove,
                trailReport.sleepExpertBrief.coachSummary, trailReport.athleteTwinBrief.coachSummary,
                trailReport.conference.consensusHeadline, trailReport.conference.consensusSummary,
                trailReport.whatsImproving, trailReport.whatMattersMost, trailReport.nextSessionTarget,
                trailDiag.headline, trailDiag.clinicalSummary, trailDiag.expertIntegrationSentence,
            ])
        }

        // 2. Road run
        if let roadSummary = allWorkouts.first(where: { $0.subSport == "road_run" }) {
            let rawRoad = try await repo.fetchWorkoutInspection(workoutId: roadSummary.workoutId)
            let road = try XCTUnwrap(rawRoad)
            let roadReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
                record: road,
                allNights: allNights,
                allWorkouts: allWorkouts,
                bodyReview: nil,
                recentReviews: [],
                onlineStates: [:],
                bundle: bundle,
                profile: profile
            )
            XCTAssertEqual(roadReport.leadExpert.expertId, .running)
            outputsToScan.append(contentsOf: [roadReport.leadExpert.coachSummary, roadReport.stopMicrostructure?.coachTakeaway ?? ""])
        }

        // 3. Open-water swim & road cycling
        if let swimSummary = allWorkouts.first(where: { $0.subSport == "open_water_swim" }) {
            let rawSwim = try await repo.fetchWorkoutInspection(workoutId: swimSummary.workoutId)
            let swim = try XCTUnwrap(rawSwim)
            let swimReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
                record: swim, allNights: allNights, allWorkouts: allWorkouts, bodyReview: nil, bundle: bundle, profile: profile
            )
            XCTAssertEqual(swimReport.leadExpert.expertId, .swimming)
            outputsToScan.append(contentsOf: [swimReport.leadExpert.coachSummary, swimReport.whatsImproving])
        }
        if let bikeSummary = allWorkouts.first(where: { $0.subSport == "road_cycling" }) {
            let rawBike = try await repo.fetchWorkoutInspection(workoutId: bikeSummary.workoutId)
            let bike = try XCTUnwrap(rawBike)
            let bikeReport = ExpertsOrchestrator.evaluateWorkoutCouncil(
                record: bike, allNights: allNights, allWorkouts: allWorkouts, bodyReview: nil, bundle: bundle, profile: profile
            )
            XCTAssertEqual(bikeReport.leadExpert.expertId, .cycling)
            outputsToScan.append(contentsOf: [bikeReport.leadExpert.coachSummary, bikeReport.whatsImproving])
        }

        // 4. Latest worn night Sleep + Athlete Twin council
        let latestWorn = try XCTUnwrap(allNights.last(where: { $0.hasMainSleep }))
        let snap = makeTestSnapshot(
            nnHr: latestWorn.nnHrBpm ?? 49.0,
            hrv: latestWorn.inSleepHrvMean ?? 94.0,
            stress: latestWorn.onsetStress60mMean ?? 26.0,
            diff7d: latestWorn.hrvRmssdDiff7d ?? 11.0,
            slope3h: latestWorn.hrDipSlopeFirst3h ?? -1.2,
            isPostReturn: latestWorn.isPostReturnWindow,
            isTrough: latestWorn.isStrainTrough
        )
        let sleepReport = ExpertsOrchestrator.evaluateSleepCouncil(
            snapshot: snap,
            nightRow: latestWorn,
            allNights: allNights,
            allWorkouts: allWorkouts,
            recentReviews: sampleReview.map { [$0] } ?? [],
            onlineStates: [:],
            bundle: bundle,
            profile: profile
        )
        XCTAssertEqual(sleepReport.athleteTwin.title, profile.athleteExpertTitle)
        XCTAssertNotNil(sleepReport.predictedTonightFloorBpm)
        XCTAssertNotNil(sleepReport.sleepQualityScore)
        XCTAssertNotNil(sleepReport.holisticReadinessScore)
        outputsToScan.append(contentsOf: [sleepReport.sleepExpert.coachSummary, sleepReport.athleteTwin.coachSummary, sleepReport.tonightTarget])

        for text in outputsToScan {
            for banned in PersonalResearchEngine.bannedSlopTokens {
                XCTAssertFalse(text.localizedCaseInsensitiveContains(banned), "Banned token '\(banned)' in archive output: \(text)")
            }
        }
    }

    // MARK: - Helpers

    private static func iosResourcesDir() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // CorosLabCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // CorosLabCore
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // ios
            .appendingPathComponent("CorosLab/Resources")
    }

    private static func repoRootDir() -> URL {
        iosResourcesDir()
            .deletingLastPathComponent() // CorosLab
            .deletingLastPathComponent() // ios
            .deletingLastPathComponent() // repo root
    }

    private func openTempSeedRepo() throws -> CorosRepository? {
        let seedGzURL = Self.iosResourcesDir().appendingPathComponent("coros_seed.sqlite.gz")
        guard FileManager.default.fileExists(atPath: seedGzURL.path) else { return nil }
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("coros-v10-seed-\(UUID().uuidString)")
        let destURL = tmpDir.appendingPathComponent("live.sqlite")
        let dbManager = try DatabaseManager.openOrUnpackSeed(seedGzipURL: seedGzURL, destinationURL: destURL)
        return CorosRepository(databaseManager: dbManager)
    }

    private func makeSyntheticRunSeries(
        totalMovingSec: Int,
        watchPauses: [(atMovingSec: Int, pauseDurSec: Int, hrDrop: Double, postGctShift: Double, postSpeedShift: Double)],
        unpausedWalks: [(startSec: Int, durSec: Int)],
        includeGct: Bool,
        injectHrSpikeAt: Int?
    ) -> Telemetry1HzSeries {
        var dtRel: [Int16] = []
        var tRel: [Int] = []
        var hr: [Double?] = []
        var speed: [Double?] = []
        var effort: [Double?] = []
        var cad: [Double?] = []
        var gct: [Double?] = []
        var vo: [Double?] = []
        var vr: [Double?] = []
        var step: [Double?] = []
        var pwr: [Double?] = []
        var alt: [Double?] = []
        var dist: [Double?] = []
        var temp: [Double?] = []

        var curT = 0
        var curDist = 0.0
        var activeGctShift = 0.0
        var activeSpeedShift = 0.0
        var activeHrShift = 0.0
        var rampLeft = 0

        for m in 0..<totalMovingSec {
            var dt: Int16 = 1
            if let pause = watchPauses.first(where: { $0.atMovingSec == m }) {
                dt = Int16(pause.pauseDurSec)
                activeGctShift = pause.postGctShift
                activeSpeedShift = pause.postSpeedShift
                activeHrShift = -pause.hrDrop
                rampLeft = 3
            }

            if m == 0 {
                dt = 0
                curT = 0
            } else {
                curT += Int(dt)
            }

            let inWalk = unpausedWalks.contains { m >= $0.startSec && m < ($0.startSec + $0.durSec) }
            let spd = inWalk ? 1.05 : (2.80 + activeSpeedShift)
            let cadRpm = inWalk ? 48.0 : 80.0
            var hrVal = inWalk ? 148.0 : (176.0 + activeHrShift)
            if let sp = injectHrSpikeAt, abs(m - sp) <= 5 {
                hrVal = 218.0
            }
            if activeHrShift < -4.0 && !inWalk {
                activeHrShift = min(-4.0, activeHrShift + 0.5)
            }
            curDist += (dt == 1 ? spd : 0.0)

            var gctVal: Double? = includeGct ? (288.0 + activeGctShift) : nil
            if rampLeft > 0 {
                if includeGct { gctVal = 110.0 }
                rampLeft -= 1
            }

            dtRel.append(dt)
            tRel.append(curT)
            hr.append(hrVal)
            speed.append(spd)
            effort.append(spd)
            cad.append(cadRpm)
            gct.append(gctVal)
            vo.append(includeGct ? 88.0 : nil)
            vr.append(includeGct ? 9.8 : nil)
            step.append(1120.0)
            pwr.append(240.0)
            alt.append(20.0)
            dist.append(curDist)
            temp.append(nil)
        }

        return Telemetry1HzSeries(
            t0UtcEpoch: 1_797_000_000,
            dtRelSec: dtRel,
            tRelSec: tRel,
            heartRateBpm: hr,
            speedMps: speed,
            effortPaceMps: effort,
            cadence: cad,
            stanceTimeMs: gct,
            verticalOscMm: vo,
            verticalRatioPct: vr,
            stepLengthMm: step,
            powerW: pwr,
            altitudeM: alt,
            distanceM: dist,
            temperatureC: temp
        )
    }

    private func makeDummyWorkout(
        id: String,
        sport: String,
        subSport: String,
        localDate: String,
        distanceM: Double = 6500,
        durationSec: Double = 2400,
        ascentM: Double = 50,
        descentM: Double = 50
    ) -> WorkoutSummaryRow {
        WorkoutSummaryRow(
            workoutId: id,
            sport: sport,
            subSport: subSport,
            modality: subSport,
            locationName: nil,
            sportTypeCode: nil,
            startUtcEpoch: 1_797_000_000,
            endUtcEpoch: 1_797_000_000 + Int64(durationSec),
            tzOffsetMin: -480,
            localDate: localDate,
            targetSleepBioDate: localDate,
            localStartHr: 9.0,
            localEndHr: 10.0,
            durationSec: durationSec,
            elapsedSec: durationSec + 60,
            distanceM: distanceM,
            caloriesKcal: 450,
            totalAscentM: ascentM,
            totalDescentM: descentM,
            avgHrBpm: sport == "swimming" ? 108.0 : 158.0,
            maxHrBpm: 184.0,
            minHrBpm: 95.0,
            z1Z2Sec: durationSec * 0.4,
            z3Sec: durationSec * 0.3,
            z4Z5Sec: durationSec * 0.3,
            trimpExp: sport == "cycling" ? 175.0 : 75.0,
            avgSpeedMps: distanceM / max(durationSec, 1.0),
            avgEffortPaceMps: distanceM / max(durationSec, 1.0),
            avgPowerW: nil,
            avgCadence: sport == "swimming" ? 18.0 : 79.0,
            efficiencyFactor: 1.05,
            efficiencyMetric: nil,
            aerobicDecouplingPct: 3.5,
            avgStanceTimeMs: sport == "running" && subSport != "trail_run" ? 276.0 : nil,
            stanceTimeDriftPct: sport == "running" && subSport != "trail_run" ? 2.8 : nil,
            avgVerticalOscMm: sport == "running" && subSport != "trail_run" ? 86.0 : nil,
            avgVerticalRatioPct: sport == "running" && subSport != "trail_run" ? 9.6 : nil,
            avgStepLengthMm: 1120.0,
            isOutdoor: true,
            startLat: nil,
            startLon: nil,
            avgTempC: sport == "swimming" ? 15.6 : nil,
            minRecordTempC: sport == "swimming" ? 15.2 : nil,
            solarElevationDeg: nil,
            outdoorDaylightMin: nil,
            coldWaterDose: sport == "swimming" ? 150.0 : nil,
            recordCount: 1000,
            parseWarnings: 0,
            polyline5: nil,
            gpsBbox: nil,
            hrStartBpm: nil,
            hrDeltaFirst180sBpm: nil,
            tauOnSec: nil,
            hrr60CleanBpm: nil,
            runEffGapEf: nil,
            swimEffTempAdj: nil,
            cycleEffElevAdj: nil,
            sportEffZscore: nil,
            pctHrmax: 80.0,
            z1Z2Pct: 40.0,
            z3Pct: 30.0,
            z4Z5Pct: 30.0,
            intensityClass: nil,
            hasRunningBiomech: sport == "running" && subSport != "trail_run",
            gctMeanMs: sport == "running" && subSport != "trail_run" ? 276.0 : nil,
            gctFirst25Ms: nil,
            gctLast25Ms: nil,
            gctDriftPct: sport == "running" && subSport != "trail_run" ? 2.8 : nil,
            dutyFactorMean: nil,
            dutyFactorDriftPct: nil,
            kVertMorinMean: nil,
            kVertMorinDriftPct: nil,
            kVertObsMean: nil,
            kVertObsDriftPct: nil,
            cadenceSpmMean: sport == "running" ? 158.0 : nil,
            cadenceDriftPct: -1.2,
            swimDpsMPerCycle: sport == "swimming" ? 2.25 : nil,
            swimStrokeRateCpm: sport == "swimming" ? 18.0 : nil,
            swimWaterTempC: sport == "swimming" ? 15.6 : nil
        )
    }

    private func makeTestSnapshot(
        nnHr: Double,
        hrv: Double,
        stress: Double,
        diff7d: Double,
        slope3h: Double,
        isPostReturn: Bool,
        isTrough: Bool
    ) -> DailyStateSnapshot {
        let eq = CrashAndForecastEngine.computeEquilibriumVector(
            bioDate: "2026-12-20",
            onsetStress60m: stress,
            inSleepStressMean: stress * 0.7,
            hrvZscore28d: isTrough ? -1.5 : 0.3,
            hrvRmssdDiff7d: diff7d,
            hrDipSlopeFirst3h: slope3h,
            nnHrBpm: nnHr,
            isPostReturnWindow: isPostReturn,
            cycleTrimpLag0: 0.0,
            cycleTrimp72hMax: 0.0,
            isStrainTrough: isTrough
        )
        return DailyStateSnapshot(
            bioDate: "2026-12-20",
            hasMainSleep: true,
            mainStartUtcEpoch: 1_797_650_000,
            mainEndUtcEpoch: 1_797_678_000,
            tzOffsetMin: -480,
            asleepMin: 455.0,
            deepMin: 70.0,
            lightMin: 300.0,
            remMin: 85.0,
            awakeMin: 12.0,
            lateC3C5RemMin: 52.0,
            nnHrBpm: nnHr,
            isBelow50Floor: nnHr < 50.0,
            hrvMeanMs: hrv,
            hrvZscore28d: isTrough ? -1.5 : 0.3,
            hrvRmssdDiff7d: diff7d,
            hrDipSlopeFirst3h: slope3h,
            hrHrvAntiphaseR: -0.15,
            lemursNadirBinPct: 58.0,
            onsetStress60mMean: stress,
            inSleepStressMean: stress * 0.7,
            markovEntropyRate: 0.38,
            sleepDebt3dMin: 40.0,
            pdlmoHr: 22.0,
            absMistimingHr: 0.4,
            isTravelAway: false,
            isPostReturnWindow: isPostReturn,
            daysSinceReturn: nil,
            isStrainTrough: isTrough,
            hasNap: false,
            napTotalMin: nil,
            cycleTrimpLag0: 0.0,
            cycleTrimp72hMax: 0.0,
            lastHighTrimpCycleEndUtc: nil,
            tonightFloorForecastBpm: nnHr - 0.3,
            tonightFloorBandBpm: 2.3,
            equilibrium: eq,
            verdictLine: "Rested",
            seesawVerdictLine: "Calm"
        )
    }
}
