import Foundation

// MARK: - Deterministic Forward-Pass Result (Python <-> Swift < 1e-6 Parity)

public struct NeuralHeadPrediction: Sendable, Equatable {
    public let headId: String
    public let rawLinear: Double?
    public let rawMlp: Double?
    public let rawBase: Double
    public let onlineDelta: Double
    public let onlineBlendAlpha: Double
    public let rawCombined: Double
    public let value: Double
    public let usedOnlineAdaptation: Bool
    public let zScores: [Double]
    public let topDrivers: [ExpertDriverAttribution]

    public init(
        headId: String,
        rawLinear: Double?,
        rawMlp: Double?,
        rawBase: Double,
        onlineDelta: Double,
        onlineBlendAlpha: Double,
        rawCombined: Double,
        value: Double,
        usedOnlineAdaptation: Bool,
        zScores: [Double],
        topDrivers: [ExpertDriverAttribution]
    ) {
        self.headId = headId
        self.rawLinear = rawLinear.finiteOrNil
        self.rawMlp = rawMlp.finiteOrNil
        self.rawBase = rawBase.isFinite ? rawBase : 0.0
        self.onlineDelta = onlineDelta.isFinite ? onlineDelta : 0.0
        self.onlineBlendAlpha = onlineBlendAlpha.isFinite ? onlineBlendAlpha : 0.0
        self.rawCombined = rawCombined.isFinite ? rawCombined : 0.0
        self.value = value.isFinite ? value : 0.0
        self.usedOnlineAdaptation = usedOnlineAdaptation
        self.zScores = zScores
        self.topDrivers = topDrivers
    }
}

// MARK: - Pure-Swift Deterministic Neural Inference & Online Learning Kernel

/// Implements Section 2.3 (deterministic forward-pass math matching Python to `< 1e-6`)
/// and Section 2.6 (on-device RLS, EWMA, and Bayesian Beta-Binomial continual learning).
public enum NeuralInferenceKernel: Sendable {

    // MARK: - 1. Feature Standardization

    public static func standardize(
        features: [FeatureNormSpec],
        rawValues: [String: Double]
    ) -> [Double] {
        var z = [Double]()
        z.reserveCapacity(features.count)
        for spec in features {
            var raw = rawValues[spec.name].finiteOrNil ?? spec.imputeValue
            if !raw.isFinite { raw = 0.0 }
            if let rMin = spec.rawMin, rMin.isFinite {
                raw = max(raw, rMin)
            }
            if let rMax = spec.rawMax, rMax.isFinite {
                raw = min(raw, rMax)
            }
            let mean = spec.mean.isFinite ? spec.mean : 0.0
            let denom = max(spec.std.isFinite ? spec.std : 1.0, 1e-6)
            let standardized = (raw - mean) / denom
            let clamped = min(spec.clipMax, max(spec.clipMin, standardized))
            z.append(clamped.isFinite ? clamped : 0.0)
        }
        return z
    }

    // MARK: - 2. Dense / LayerNorm / Residual MLP Forward Pass

    public static func evaluateLinear(
        _ spec: LinearModelSpec,
        z: [Double]
    ) -> Double {
        var acc = spec.intercept.isFinite ? spec.intercept : 0.0
        let count = min(spec.weights.count, z.count)
        for i in 0..<count {
            let w = spec.weights[i]
            let zi = z[i]
            if w.isFinite && zi.isFinite {
                acc += w * zi
            }
        }
        return acc
    }

    public static func evaluateMLP(
        _ spec: MLPModelSpec,
        z: [Double]
    ) -> Double? {
        guard !spec.layers.isEmpty else { return nil }
        var x = z
        for layer in spec.layers {
            let outDim = layer.outDim
            let inDim = layer.inDim
            guard outDim > 0, layer.weights.count == outDim, layer.biases.count == outDim else {
                return nil
            }
            var y = [Double](repeating: 0.0, count: outDim)
            for r in 0..<outDim {
                var sum = layer.biases[r]
                let row = layer.weights[r]
                let cols = min(inDim, min(row.count, x.count))
                for c in 0..<cols {
                    sum += row[c] * x[c]
                }
                y[r] = sum
            }

            if let ln = layer.layerNorm {
                let countD = Double(outDim)
                let mu = y.reduce(0.0, +) / countD
                var varSum = 0.0
                for v in y {
                    let d = v - mu
                    varSum += d * d
                }
                let variance = varSum / countD
                let invStd = 1.0 / sqrt(variance + max(ln.eps, 1e-12))
                for r in 0..<outDim {
                    let g = r < ln.gamma.count ? ln.gamma[r] : 1.0
                    let b = r < ln.beta.count ? ln.beta[r] : 0.0
                    y[r] = g * ((y[r] - mu) * invStd) + b
                }
            }

            for r in 0..<outDim {
                y[r] = applyActivation(y[r], name: layer.activation)
            }

            if layer.residualSkip && inDim == outDim && x.count == outDim {
                for r in 0..<outDim {
                    y[r] += x[r]
                }
            }

            x = y
        }
        return x.first.finiteOrNil
    }

    @inline(__always)
    public static func applyActivation(_ v: Double, name: String) -> Double {
        guard v.isFinite else { return 0.0 }
        switch name.lowercased() {
        case "linear", "identity", "none", "":
            return v
        case "relu":
            return max(0.0, v)
        case "silu", "swish":
            let neg = min(500.0, max(-500.0, -v))
            return v / (1.0 + exp(neg))
        case "gelu":
            // Exact PyTorch approximate='tanh' GELU
            return 0.5 * v * (1.0 + tanh(0.7978845608028654 * (v + 0.044715 * v * v * v)))
        case "tanh":
            return tanh(v)
        case "sigmoid":
            return sigmoid(v)
        default:
            return v
        }
    }

    @inline(__always)
    public static func sigmoid(_ v: Double) -> Double {
        guard v.isFinite else { return 0.5 }
        let clamped = min(40.0, max(-40.0, v))
        return 1.0 / (1.0 + exp(-clamped))
    }

    // MARK: - 3. Complete Head Evaluation (Ensemble + Online RLS + Local Attribution)

    public static func predict(
        head: ExpertHeadArtifact,
        rawFeatures: [String: Double],
        onlineState: ExpertOnlineStatePayload? = nil,
        higherIsBetter: Bool = true
    ) -> NeuralHeadPrediction {
        let z = standardize(features: head.features, rawValues: rawFeatures)
        let yLin: Double? = head.linearModel.map { evaluateLinear($0, z: z) }.flatMap(\.finiteOrNil)
        let yMlp: Double? = head.mlpModel.flatMap { evaluateMLP($0, z: z) }.flatMap(\.finiteOrNil)

        let rawBase: Double
        if let m = yMlp, let l = yLin {
            let wMlp = max(0.0, head.ensembleBlend.mlpWeight)
            let wLin = max(0.0, head.ensembleBlend.linearWeight)
            let denom = max(wMlp + wLin, 1e-6)
            rawBase = (wMlp * m + wLin * l) / denom
        } else if let m = yMlp {
            rawBase = m
        } else if let l = yLin {
            rawBase = l
        } else {
            rawBase = 0.0
        }

        // Online RLS residual correction with smooth sample ramp
        var onlineDelta = 0.0
        var alphaOn = 0.0
        var usedOnline = false
        if let cfg = head.onlineLearning,
           cfg.enabled,
           let rls = onlineState?.rlsHeads[head.headId],
           rls.nUpdates > 0 {
            let phi = buildCompactPhi(z: z, indices: cfg.compactFeatureIndices)
            if rls.weights.count == phi.count {
                var dotVal = 0.0
                for i in 0..<phi.count {
                    dotVal += rls.weights[i] * phi[i]
                }
                if dotVal.isFinite {
                    onlineDelta = min(cfg.residualClip, max(-cfg.residualClip, dotVal))
                    let ramp = Double(rls.nUpdates) / Double(max(1, cfg.rampSamples))
                    alphaOn = min(max(0.0, cfg.maxOnlineBlend), max(0.0, ramp))
                    usedOnline = alphaOn > 0.0
                }
            }
        }

        let rawCombined = (rawBase + alphaOn * onlineDelta).finiteOrNil ?? (yLin ?? 0.0)
        let transformed = finalizeOutput(raw: rawCombined, head: head, fallbackLinear: yLin)
        let drivers = computeTopDrivers(head: head, z: z, higherIsBetter: higherIsBetter)

        return NeuralHeadPrediction(
            headId: head.headId,
            rawLinear: yLin,
            rawMlp: yMlp,
            rawBase: rawBase,
            onlineDelta: onlineDelta,
            onlineBlendAlpha: alphaOn,
            rawCombined: rawCombined,
            value: transformed,
            usedOnlineAdaptation: usedOnline,
            zScores: z,
            topDrivers: drivers
        )
    }

    private static func finalizeOutput(
        raw: Double,
        head: ExpertHeadArtifact,
        fallbackLinear: Double?
    ) -> Double {
        let candidate: Double
        if raw.isFinite {
            candidate = raw
        } else if let lin = fallbackLinear, lin.isFinite {
            candidate = lin
        } else {
            candidate = 0.0
        }

        var out: Double
        if head.taskType == "binary_classification" {
            let temp = max(head.linearModel?.temperature ?? 1.0, 1e-3)
            out = sigmoid(candidate / temp)
        } else {
            out = candidate
        }

        if let clip = head.outputClip, clip.count == 2, clip[0].isFinite, clip[1].isFinite, clip[0] <= clip[1] {
            out = min(clip[1], max(clip[0], out))
        }

        if !out.isFinite {
            return head.taskType == "binary_classification" ? 0.5 : 0.0
        }
        return out
    }

    public static func computeTopDrivers(
        head: ExpertHeadArtifact,
        z: [Double],
        higherIsBetter: Bool,
        limit: Int = 3
    ) -> [ExpertDriverAttribution] {
        guard !head.featureImportance.isEmpty, !head.features.isEmpty else { return [] }
        let idxByName = Dictionary(
            uniqueKeysWithValues: head.features.enumerated().map { ($0.element.name, $0.offset) }
        )

        struct Candidate {
            let feature: String
            let label: String
            let impact: Double
            let absImpact: Double
            let absZ: Double
            let tone: LensAccentTone
        }

        var strongCandidates: [Candidate] = []
        var fallbackCandidates: [Candidate] = []

        for spec in head.featureImportance {
            guard let idx = idxByName[spec.feature], idx < z.count else { continue }
            let zi = z[idx]
            guard zi.isFinite else { continue }
            let impact = zi * spec.directionSign * spec.importance
            let absImpact = abs(impact)
            let absZ = abs(zi)

            let label: String
            if zi >= 0.0 {
                label = spec.highLabel
            } else {
                label = spec.lowLabel
            }

            let isHelpful = higherIsBetter ? (impact >= 0.0) : (impact <= 0.0)
            let tone: LensAccentTone
            if isHelpful {
                tone = .mint
            } else if absZ >= 1.4 {
                tone = .coral
            } else {
                tone = .amber
            }

            let cand = Candidate(
                feature: spec.feature,
                label: label,
                impact: impact,
                absImpact: absImpact,
                absZ: absZ,
                tone: tone
            )
            if absZ >= 0.40 {
                strongCandidates.append(cand)
            } else if absZ >= 0.15 {
                fallbackCandidates.append(cand)
            }
        }

        strongCandidates.sort { $0.absImpact > $1.absImpact }
        var chosen = Array(strongCandidates.prefix(limit))
        if chosen.count < min(2, limit) {
            fallbackCandidates.sort { $0.absImpact > $1.absImpact }
            for cand in fallbackCandidates where chosen.count < limit {
                chosen.append(cand)
            }
        }

        return chosen.map {
            ExpertDriverAttribution(
                feature: $0.feature,
                label: $0.label,
                impactScore: $0.impact,
                tone: $0.tone
            )
        }
    }

    // MARK: - 4. On-Device Continual Learning Updaters (Section 2.6)

    public static func buildCompactPhi(z: [Double], indices: [Int]) -> [Double] {
        var phi = [Double]()
        let cappedIndices = Array(indices.prefix(7)) // d <= 8 including bias
        phi.reserveCapacity(cappedIndices.count + 1)
        for idx in cappedIndices {
            let val = (idx >= 0 && idx < z.count && z[idx].isFinite) ? z[idx] : 0.0
            phi.append(val)
        }
        phi.append(1.0) // intercept bias term
        return phi
    }

    /// Sherman-Morrison exponentially-weighted RLS residual update with L2 weight drift ceiling,
    /// symmetric covariance update, diagonal floor/ceiling `[1e-4, 2.0]`, and Adaptive Conformal tracking.
    public static func applyRLSUpdate(
        state: RLSHeadOnlineState?,
        head: ExpertHeadArtifact,
        rawFeatures: [String: Double],
        yTrue: Double
    ) -> RLSHeadOnlineState? {
        guard yTrue.isFinite,
              let cfg = head.onlineLearning,
              cfg.enabled else {
            return state
        }

        let z = standardize(features: head.features, rawValues: rawFeatures)
        let phi = buildCompactPhi(z: z, indices: cfg.compactFeatureIndices)
        let d = phi.count

        var current = state ?? RLSHeadOnlineState.initial(
            headId: head.headId,
            dimension: d,
            initialPDiag: cfg.initialPDiag
        )
        if current.weights.count != d || current.pMatrix.count != d * d {
            current = RLSHeadOnlineState.initial(
                headId: head.headId,
                dimension: d,
                initialPDiag: cfg.initialPDiag
            )
        }

        let basePred = predict(head: head, rawFeatures: rawFeatures, onlineState: nil)
        let yBase = basePred.rawBase

        var dotWPhi = 0.0
        for i in 0..<d {
            dotWPhi += current.weights[i] * phi[i]
        }

        let rawTargetResidual: Double
        if head.taskType == "binary_classification" {
            // Bounded IRLS logit-space innovation for yTrue in [0, 1]
            let yClamped = min(1.0, max(0.0, yTrue))
            let pCur = sigmoid(yBase + dotWPhi)
            let fisher = max(pCur * (1.0 - pCur), 0.08)
            rawTargetResidual = dotWPhi + (yClamped - pCur) / fisher
        } else {
            rawTargetResidual = yTrue - yBase
        }

        let clipBound = max(0.1, cfg.residualClip)
        let innovation = min(clipBound, max(-clipBound, rawTargetResidual - dotWPhi))
        guard innovation.isFinite else { return current }

        // P_phi = P * phi
        var pPhi = [Double](repeating: 0.0, count: d)
        for r in 0..<d {
            var s = 0.0
            let rowOff = r * d
            for c in 0..<d {
                s += current.pMatrix[rowOff + c] * phi[c]
            }
            pPhi[r] = s
        }

        let lambda = min(0.999, max(0.90, cfg.forgettingFactor))
        var phiPPhi = 0.0
        for i in 0..<d {
            phiPPhi += phi[i] * pPhi[i]
        }
        let denom = max(lambda + phiPPhi, 1e-6)

        // Gain k = P_phi / denom
        var k = [Double](repeating: 0.0, count: d)
        for i in 0..<d {
            k[i] = pPhi[i] / denom
        }

        // Update weights + L2 drift guardrail
        var newWeights = [Double](repeating: 0.0, count: d)
        var normSq = 0.0
        for i in 0..<d {
            let w = current.weights[i] + k[i] * innovation
            newWeights[i] = w.isFinite ? w : current.weights[i]
            normSq += newWeights[i] * newWeights[i]
        }
        let norm2 = sqrt(normSq)
        let maxNorm = max(0.1, cfg.maxWeightDriftL2)
        if norm2 > maxNorm {
            let scale = maxNorm / norm2
            for i in 0..<d {
                newWeights[i] *= scale
            }
        }

        // Update P = (P - outer(k, P_phi)) / lambda, enforce symmetry & diagonal bounds [1e-4, 2.0]
        var newP = [Double](repeating: 0.0, count: d * d)
        for r in 0..<d {
            for c in 0..<d {
                let rawVal = (current.pMatrix[r * d + c] - k[r] * pPhi[c]) / lambda
                newP[r * d + c] = rawVal.isFinite ? rawVal : (r == c ? cfg.initialPDiag : 0.0)
            }
        }
        for r in 0..<d {
            for c in (r + 1)..<d {
                let sym = 0.5 * (newP[r * d + c] + newP[c * d + r])
                newP[r * d + c] = sym
                newP[c * d + r] = sym
            }
            newP[r * d + r] = min(2.0, max(1e-4, newP[r * d + r]))
        }

        // Track EWMA squared residual & Adaptive Conformal Inference (ACI) residual window
        let absErr = abs(innovation)
        let ewmaAlpha = min(0.5, max(0.01, cfg.ewmaAlpha))
        let newEwmaSq = current.nUpdates == 0
            ? (innovation * innovation)
            : ((1.0 - ewmaAlpha) * current.ewmaResidualSq + ewmaAlpha * innovation * innovation)

        var residuals = current.recentAbsResiduals
        // Compute previous conformal quantile before appending
        var nextAciAlpha = current.aciAlpha
        if residuals.count >= 10 {
            let sorted = residuals.sorted()
            let qIdx = min(sorted.count - 1, max(0, Int(Double(sorted.count - 1) * (1.0 - current.aciAlpha))))
            let qPrev = sorted[qIdx]
            let errFlag = absErr > qPrev ? 1.0 : 0.0
            nextAciAlpha = min(0.40, max(0.02, current.aciAlpha + 0.02 * (0.15 - errFlag)))
        }
        residuals.append(absErr)
        if residuals.count > 60 {
            residuals.removeFirst(residuals.count - 60)
        }

        return RLSHeadOnlineState(
            headId: head.headId,
            weights: newWeights,
            pMatrix: newP,
            nUpdates: current.nUpdates + 1,
            ewmaResidualSq: newEwmaSq.isFinite ? newEwmaSq : current.ewmaResidualSq,
            recentAbsResiduals: residuals,
            aciAlpha: nextAciAlpha
        )
    }

    /// EWMA personal reference tracker update (`mean_new = (1-a)*mean_old + a*x`).
    public static func applyEWMAUpdate(
        state: EWMAMetricOnlineState?,
        observedValue: Double,
        alpha: Double = 0.08,
        priorMean: Double? = nil,
        priorStd: Double? = nil
    ) -> EWMAMetricOnlineState {
        guard observedValue.isFinite else {
            return state ?? EWMAMetricOnlineState(
                mean: priorMean ?? 0.0,
                variance: pow(priorStd ?? 1.0, 2),
                n: 0
            )
        }
        let a = min(0.5, max(0.005, alpha.isFinite ? alpha : 0.08))
        guard let prev = state, prev.n > 0 else {
            if let pm = priorMean.finiteOrNil {
                let pVar = pow(max(priorStd.finiteOrNil ?? 1.0, 1e-3), 2)
                let newMean = (1.0 - a) * pm + a * observedValue
                let diff = observedValue - pm
                let newVar = (1.0 - a) * pVar + a * diff * diff
                return EWMAMetricOnlineState(mean: newMean, variance: newVar, n: 1)
            }
            return EWMAMetricOnlineState(mean: observedValue, variance: pow(priorStd.finiteOrNil ?? 1.0, 2), n: 1)
        }
        let newMean = (1.0 - a) * prev.mean + a * observedValue
        let diff = observedValue - prev.mean
        let newVar = (1.0 - a) * prev.variance + a * diff * diff
        return EWMAMetricOnlineState(mean: newMean, variance: newVar, n: prev.n + 1)
    }

    /// Bayesian Beta-Binomial soreness/injury prior update with gentle exponential decay (`0.97`).
    public static func applyBayesianSorenessUpdate(
        priors: [String: BayesianSorenessPrior],
        sportGroup: String,
        selections: [BodyRegionSelection],
        completedAtEpoch: Int64,
        decay: Double = 0.97,
        retentionDays: Int = 60
    ) -> [String: BayesianSorenessPrior] {
        let sport = sportGroup.lowercased()
        let d = min(1.0, max(0.80, decay))
        let cutoffEpoch = completedAtEpoch - Int64(retentionDays) * 86_400

        var updated = priors

        // Decay existing priors for this sport group and prune old timestamps
        for (key, var prior) in updated where key.hasPrefix("\(sport):") {
            prior.alphaSore = max(0.5, prior.alphaSore * d)
            prior.betaClear = max(0.5, prior.betaClear * d)
            prior.alphaSharp = max(0.25, prior.alphaSharp * d)
            prior.betaNonSharp = max(0.5, prior.betaNonSharp * d)
            prior.recentEventEpochs = prior.recentEventEpochs
                .filter { $0 >= cutoffEpoch }
                .suffix(10)
                .map { $0 }
            updated[key] = prior
        }

        // Group selected base groups & sharpest severity per group
        var selectedSeverityByGroup: [String: Int] = [:]
        for sel in selections {
            let prev = selectedSeverityByGroup[sel.baseGroup] ?? 0
            selectedSeverityByGroup[sel.baseGroup] = max(prev, sel.severity)
        }

        // Update selected regions
        for (baseGroup, severity) in selectedSeverityByGroup {
            let key = "\(sport):\(baseGroup)"
            var prior = updated[key] ?? BayesianSorenessPrior()
            prior.alphaSore += 1.0
            if severity >= 2 {
                prior.alphaSharp += 1.0
            } else {
                prior.betaNonSharp += 1.0
            }
            if !prior.recentEventEpochs.contains(completedAtEpoch) {
                prior.recentEventEpochs.append(completedAtEpoch)
                prior.recentEventEpochs.sort()
                if prior.recentEventEpochs.count > 10 {
                    prior.recentEventEpochs.removeFirst(prior.recentEventEpochs.count - 10)
                }
            }
            updated[key] = prior
        }

        // Update unselected sport-relevant regions with betaClear += 1.0
        for baseGroup in CanonicalBodyRegion.sportRelevantBaseGroups(for: sport) where selectedSeverityByGroup[baseGroup] == nil {
            let key = "\(sport):\(baseGroup)"
            var prior = updated[key] ?? BayesianSorenessPrior()
            prior.betaClear += 1.0
            updated[key] = prior
        }

        return updated
    }
}
