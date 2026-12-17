import Foundation

// MARK: - Kronauer Circadian Input / Output Types

public struct KronauerOutdoorWorkoutInput: Codable, Sendable, Equatable {
    public let startUtcEpoch: Int64
    public let endUtcEpoch: Int64
    public let solarElevationDeg: Double

    public init(startUtcEpoch: Int64, endUtcEpoch: Int64, solarElevationDeg: Double) {
        self.startUtcEpoch = startUtcEpoch
        self.endUtcEpoch = endUtcEpoch
        self.solarElevationDeg = solarElevationDeg
    }
}

public struct KronauerDayInput: Codable, Sendable, Equatable {
    public let bioDate: String
    public let tzOffsetMin: Int
    public let hasMainSleep: Bool
    public let sleepMidpointLocalHr: Double?
    public let sleepOnsetLocalHr: Double?
    public let sleepSegments: [(startUtcEpoch: Int64, endUtcEpoch: Int64)]
    public let outdoorWorkouts: [KronauerOutdoorWorkoutInput]
    public let latDeg: Double?
    public let lonDeg: Double?

    public init(
        bioDate: String,
        tzOffsetMin: Int = -480,
        hasMainSleep: Bool,
        sleepMidpointLocalHr: Double? = nil,
        sleepOnsetLocalHr: Double? = nil,
        sleepSegments: [(startUtcEpoch: Int64, endUtcEpoch: Int64)] = [],
        outdoorWorkouts: [KronauerOutdoorWorkoutInput] = [],
        latDeg: Double? = nil,
        lonDeg: Double? = nil
    ) {
        self.bioDate = bioDate
        self.tzOffsetMin = tzOffsetMin
        self.hasMainSleep = hasMainSleep
        self.sleepMidpointLocalHr = sleepMidpointLocalHr.finiteOrNil
        self.sleepOnsetLocalHr = sleepOnsetLocalHr.finiteOrNil
        self.sleepSegments = sleepSegments
        self.outdoorWorkouts = outdoorWorkouts
        self.latDeg = latDeg.finiteOrNil
        self.lonDeg = lonDeg.finiteOrNil
    }

    enum CodingKeys: String, CodingKey {
        case bioDate, tzOffsetMin, hasMainSleep, sleepMidpointLocalHr, sleepOnsetLocalHr
        case sleepSegmentStarts, sleepSegmentEnds, outdoorWorkouts, latDeg, lonDeg
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        bioDate = try c.decode(String.self, forKey: .bioDate)
        tzOffsetMin = try c.decode(Int.self, forKey: .tzOffsetMin)
        hasMainSleep = try c.decode(Bool.self, forKey: .hasMainSleep)
        sleepMidpointLocalHr = try c.decodeIfPresent(Double.self, forKey: .sleepMidpointLocalHr).finiteOrNil
        sleepOnsetLocalHr = try c.decodeIfPresent(Double.self, forKey: .sleepOnsetLocalHr).finiteOrNil
        let starts = try c.decodeIfPresent([Int64].self, forKey: .sleepSegmentStarts) ?? []
        let ends = try c.decodeIfPresent([Int64].self, forKey: .sleepSegmentEnds) ?? []
        sleepSegments = zip(starts, ends).map { ($0, $1) }
        outdoorWorkouts = try c.decodeIfPresent([KronauerOutdoorWorkoutInput].self, forKey: .outdoorWorkouts) ?? []
        latDeg = try c.decodeIfPresent(Double.self, forKey: .latDeg).finiteOrNil
        lonDeg = try c.decodeIfPresent(Double.self, forKey: .lonDeg).finiteOrNil
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(bioDate, forKey: .bioDate)
        try c.encode(tzOffsetMin, forKey: .tzOffsetMin)
        try c.encode(hasMainSleep, forKey: .hasMainSleep)
        try c.encodeIfPresent(sleepMidpointLocalHr, forKey: .sleepMidpointLocalHr)
        try c.encodeIfPresent(sleepOnsetLocalHr, forKey: .sleepOnsetLocalHr)
        try c.encode(sleepSegments.map(\.startUtcEpoch), forKey: .sleepSegmentStarts)
        try c.encode(sleepSegments.map(\.endUtcEpoch), forKey: .sleepSegmentEnds)
        try c.encode(outdoorWorkouts, forKey: .outdoorWorkouts)
        try c.encodeIfPresent(latDeg, forKey: .latDeg)
        try c.encodeIfPresent(lonDeg, forKey: .lonDeg)
    }

    public static func == (lhs: KronauerDayInput, rhs: KronauerDayInput) -> Bool {
        lhs.bioDate == rhs.bioDate
            && lhs.tzOffsetMin == rhs.tzOffsetMin
            && lhs.hasMainSleep == rhs.hasMainSleep
            && lhs.sleepMidpointLocalHr == rhs.sleepMidpointLocalHr
            && lhs.sleepOnsetLocalHr == rhs.sleepOnsetLocalHr
            && lhs.sleepSegments.count == rhs.sleepSegments.count
            && zip(lhs.sleepSegments, rhs.sleepSegments).allSatisfy { $0.0 == $1.0 && $0.1 == $1.1 }
            && lhs.outdoorWorkouts == rhs.outdoorWorkouts
            && lhs.latDeg == rhs.latDeg
            && lhs.lonDeg == rhs.lonDeg
    }
}

public struct KronauerDailyOutput: Codable, Sendable, Equatable {
    public let bioDate: String
    public let hasMainSleep: Bool
    public let isGapPropagated: Bool
    public let cbtMinHr: Double
    public let pdlmoHr: Double
    public let oscillatorAmplitude: Double
    public let phaseAngleOnsetHr: Double?
    public let phaseAngleMidpointHr: Double?
    public let dailyLightExposureLuxHr: Double
    public let outdoorWorkoutLuxHr: Double
    public let terminalState: KronauerSeedState
    public let terminalStateUtcEpoch: Int64

    public init(
        bioDate: String,
        hasMainSleep: Bool,
        isGapPropagated: Bool,
        cbtMinHr: Double,
        pdlmoHr: Double,
        oscillatorAmplitude: Double,
        phaseAngleOnsetHr: Double?,
        phaseAngleMidpointHr: Double?,
        dailyLightExposureLuxHr: Double,
        outdoorWorkoutLuxHr: Double,
        terminalState: KronauerSeedState,
        terminalStateUtcEpoch: Int64
    ) {
        self.bioDate = bioDate
        self.hasMainSleep = hasMainSleep
        self.isGapPropagated = isGapPropagated
        self.cbtMinHr = cbtMinHr
        self.pdlmoHr = pdlmoHr
        self.oscillatorAmplitude = oscillatorAmplitude
        self.phaseAngleOnsetHr = phaseAngleOnsetHr.finiteOrNil
        self.phaseAngleMidpointHr = phaseAngleMidpointHr.finiteOrNil
        self.dailyLightExposureLuxHr = dailyLightExposureLuxHr.isFinite ? dailyLightExposureLuxHr : 0.0
        self.outdoorWorkoutLuxHr = outdoorWorkoutLuxHr.isFinite ? outdoorWorkoutLuxHr : 0.0
        self.terminalState = terminalState
        self.terminalStateUtcEpoch = terminalStateUtcEpoch
    }
}

public struct MidnightShiftEstimate: Codable, Sendable, Equatable {
    public let estimatedDays: Int?
    public let reachesTargetWithin28d: Bool
    public let day7PdlmoHr: Double
    public let day14PdlmoHr: Double
    public let day28PdlmoHr: Double
    public let totalAdvance28dMin: Double

    public init(
        estimatedDays: Int?,
        reachesTargetWithin28d: Bool,
        day7PdlmoHr: Double,
        day14PdlmoHr: Double,
        day28PdlmoHr: Double,
        totalAdvance28dMin: Double
    ) {
        self.estimatedDays = estimatedDays
        self.reachesTargetWithin28d = reachesTargetWithin28d
        self.day7PdlmoHr = day7PdlmoHr
        self.day14PdlmoHr = day14PdlmoHr
        self.day28PdlmoHr = day28PdlmoHr
        self.totalAdvance28dMin = totalAdvance28dMin
    }
}

// MARK: - KronauerCircadianEngine

/// Exact 1:1 port of the Forger-Jewett-Kronauer (1999) RK4 circadian pacemaker
/// from `src/research/kronauer_and_cpd.py` and `src/research/v9_sleep_shift_and_rested_blueprint.py`.
public enum KronauerCircadianEngine {

    // Canonical FJK99 constants (J Biol Rhythms 14(6):532-537)
    public static let tauX: Double = 24.2
    public static let mu: Double = 0.23
    public static let k: Double = 0.55
    public static let G: Double = 33.75
    public static let alpha0: Double = 0.05
    public static let beta: Double = 0.0075
    public static let i0: Double = 9500.0
    public static let pExp: Double = 0.5
    public static let phiRefHr: Double = 0.97
    public static let pdlmoOffsetHr: Double = 7.0
    public static let dtHr: Double = 0.25 // 15-minute RK4 step

    // Home SF defaults & habitual archive medians (model_registry)
    public static let sfLatDeg: Double = 37.7749
    public static let sfLonDeg: Double = -122.4194
    public static let habitualMedianOnsetHr: Double = 25.916666666666668
    public static let habitualMedianOffsetHr: Double = 33.483333333333334

    /// Default terminal state at `2026-12-11T00:00:00Z` (`1796947200`).
    public static let defaultSeedStateUtcEpoch: Int64 = 1_796_947_200
    public static let defaultSeedState: KronauerSeedState = KronauerSeedState(
        bioDate: "2026-12-10",
        x: 0.8666324591134087,
        xc: 0.4767767756928615,
        n: 0.5565812376965604,
        cbtMinHr: 31.563710732923614,
        pdlmoHr: 24.563710732923614,
        oscillatorAmplitude: 1.048125048184666
    )

    // MARK: - NOAA/Spencer Solar Elevation

    /// Exact port of `kronauer_and_cpd.py:solar_elevation_vec`.
    public static func solarElevationDeg(utcEpoch: Int64, latDeg: Double, lonDeg: Double) -> Double {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let dt = Date(timeIntervalSince1970: Double(utcEpoch))
        let doy = Double(cal.ordinality(of: .day, in: .year, for: dt) ?? 1)
        let comps = cal.dateComponents([.hour, .minute, .second], from: dt)
        let hrUtc = Double(comps.hour ?? 0) + Double(comps.minute ?? 0) / 60.0 + Double(comps.second ?? 0) / 3600.0

        let gamma = (2.0 * Double.pi / 365.0) * (doy - 1.0 + (hrUtc - 12.0) / 24.0)
        let eqtime = 229.18 * (
            0.000075
            + 0.001868 * cos(gamma)
            - 0.032077 * sin(gamma)
            - 0.014615 * cos(2.0 * gamma)
            - 0.040849 * sin(2.0 * gamma)
        )
        let decl = (
            0.006918
            - 0.399912 * cos(gamma)
            + 0.070257 * sin(gamma)
            - 0.006758 * cos(2.0 * gamma)
            + 0.000907 * sin(2.0 * gamma)
            - 0.002697 * cos(3.0 * gamma)
            + 0.001480 * sin(3.0 * gamma)
        )

        var tst = (hrUtc * 60.0 + eqtime + 4.0 * lonDeg).truncatingRemainder(dividingBy: 1440.0)
        if tst < 0.0 { tst += 1440.0 }
        let ha = (tst / 4.0 - 180.0) * Double.pi / 180.0
        let latR = latDeg * Double.pi / 180.0
        let cosZenith = min(1.0, max(-1.0, sin(latR) * sin(decl) + cos(latR) * cos(decl) * cos(ha)))
        return 90.0 - acos(cosZenith) * 180.0 / Double.pi
    }

    // MARK: - Core Fixed-Step RK4 Integrator

    public struct RK4Trajectory: Sendable {
        public let xs: [Double]
        public let xcs: [Double]
        public let ns: [Double]
        public let endX: Double
        public let endXc: Double
        public let endN: Double
    }

    /// Exact port of `kronauer_and_cpd.py:integrate_fjk99_rk4`.
    public static func integrateRK4(
        lightLux: [Double],
        dtHr: Double = KronauerCircadianEngine.dtHr,
        x0: Double = -1.0,
        xc0: Double = 0.0,
        n0: Double = 0.0
    ) -> RK4Trajectory {
        let nSteps = lightLux.count
        var xs = [Double](repeating: 0.0, count: nSteps)
        var xcs = [Double](repeating: 0.0, count: nSteps)
        var ns = [Double](repeating: 0.0, count: nSteps)

        let cTau = pow(24.0 / (0.99669 * tauX), 2.0)
        let omega = Double.pi / 12.0
        let halfDt = 0.5 * dtHr
        let sixthDt = dtHr / 6.0

        var x = x0.isFinite ? x0 : -1.0
        var xc = xc0.isFinite ? xc0 : 0.0
        var n = min(1.0, max(0.0, n0.isFinite ? n0 : 0.0))

        for i in 0..<nSteps {
            xs[i] = x
            xcs[i] = xc
            ns[i] = n

            let lux = max(0.0, lightLux[i].isFinite ? lightLux[i] : 0.0)
            let alpha = lux > 0.0 ? alpha0 * pow(lux / i0, pExp) : 0.0

            // Stage 1
            let dn1 = 60.0 * (alpha * (1.0 - n) - beta * n)
            let b1 = G * alpha * (1.0 - n) * (1.0 - 0.4 * x) * (1.0 - 0.4 * xc)
            let dx1 = omega * (xc + b1)
            let dxc1 = omega * (mu * (xc - (4.0 / 3.0) * xc * xc * xc) - x * (cTau + k * b1))

            // Stage 2
            let x2 = x + halfDt * dx1
            let xc2 = xc + halfDt * dxc1
            let n2 = min(1.0, max(0.0, n + halfDt * dn1))
            let dn2 = 60.0 * (alpha * (1.0 - n2) - beta * n2)
            let b2 = G * alpha * (1.0 - n2) * (1.0 - 0.4 * x2) * (1.0 - 0.4 * xc2)
            let dx2 = omega * (xc2 + b2)
            let dxc2 = omega * (mu * (xc2 - (4.0 / 3.0) * xc2 * xc2 * xc2) - x2 * (cTau + k * b2))

            // Stage 3
            let x3 = x + halfDt * dx2
            let xc3 = xc + halfDt * dxc2
            let n3 = min(1.0, max(0.0, n + halfDt * dn2))
            let dn3 = 60.0 * (alpha * (1.0 - n3) - beta * n3)
            let b3 = G * alpha * (1.0 - n3) * (1.0 - 0.4 * x3) * (1.0 - 0.4 * xc3)
            let dx3 = omega * (xc3 + b3)
            let dxc3 = omega * (mu * (xc3 - (4.0 / 3.0) * xc3 * xc3 * xc3) - x3 * (cTau + k * b3))

            // Stage 4
            let x4 = x + dtHr * dx3
            let xc4 = xc + dtHr * dxc3
            let n4 = min(1.0, max(0.0, n + dtHr * dn3))
            let dn4 = 60.0 * (alpha * (1.0 - n4) - beta * n4)
            let b4 = G * alpha * (1.0 - n4) * (1.0 - 0.4 * x4) * (1.0 - 0.4 * xc4)
            let dx4 = omega * (xc4 + b4)
            let dxc4 = omega * (mu * (xc4 - (4.0 / 3.0) * xc4 * xc4 * xc4) - x4 * (cTau + k * b4))

            x += sixthDt * (dx1 + 2.0 * dx2 + 2.0 * dx3 + dx4)
            xc += sixthDt * (dxc1 + 2.0 * dxc2 + 2.0 * dxc3 + dxc4)
            n = min(1.0, max(0.0, n + sixthDt * (dn1 + 2.0 * dn2 + 2.0 * dn3 + dn4)))
        }

        return RK4Trajectory(xs: xs, xcs: xcs, ns: ns, endX: x, endXc: xc, endN: n)
    }

    /// Exact port of `kronauer_and_cpd.py:find_x_minima_substep`.
    public static func findXMinimaSubstep(
        tsHr: [Double],
        xs: [Double],
        xcs: [Double]
    ) -> (timesHr: [Double], amplitudes: [Double]) {
        var minTimes: [Double] = []
        var minAmps: [Double] = []
        let n = xs.count
        guard n >= 3 else { return ([], []) }

        for i in 1..<(n - 1) {
            if xs[i] < 0.0 && xs[i] <= xs[i - 1] && xs[i] < xs[i + 1] {
                let y0 = xs[i - 1]
                let y1 = xs[i]
                let y2 = xs[i + 1]
                let denom = y0 - 2.0 * y1 + y2
                var delta = abs(denom) > 1e-12 ? 0.5 * (y0 - y2) / denom : 0.0
                delta = max(-0.5, min(0.5, delta))
                let dtStep = tsHr[i + 1] - tsHr[i]
                let tMin = tsHr[i] + delta * dtStep
                let amp = sqrt(xs[i] * xs[i] + xcs[i] * xcs[i])
                if minTimes.isEmpty || (tMin - minTimes[minTimes.count - 1]) > 12.0 {
                    minTimes.append(tMin)
                    minAmps.append(amp)
                }
            }
        }
        return (minTimes, minAmps)
    }

    // MARK: - Daily Forward Propagation From Seed State

    /// Advances `(x, xc, n)` on 15-min RK4 steps from any seeded `KronauerSeedState`
    /// across one or more consecutive days (starting after `seedState.bioDate`),
    /// returning per-day `cbtMinHr`, `pdlmoHr`, `oscillatorAmplitude`, and updated terminal state.
    public static func advanceFromSeed(
        seedState: KronauerSeedState = defaultSeedState,
        seedStateUtcEpoch: Int64 = defaultSeedStateUtcEpoch,
        days: [KronauerDayInput]
    ) -> [KronauerDailyOutput] {
        guard !days.isEmpty else { return [] }
        let sortedDays = days.sorted { $0.bioDate < $1.bioDate }
        guard let lastDayNum = SleepPhysicsEngine.parseIsoDayNumber(sortedDays[sortedDays.count - 1].bioDate) else {
            return []
        }

        let dtSec: Int64 = Int64((dtHr * 3600.0).rounded()) // 900s
        let startUnix = seedStateUtcEpoch
        // Run through lastDay + 2 tail days so the final day's CBT_min is cleanly bracketed
        let endUnix = Int64(lastDayNum + 3) * 86400
        guard endUnix > startUnix else { return [] }

        let nSteps = Int((endUnix - startUnix) / dtSec)
        guard nSteps > 0 else { return [] }

        var dayByDate: [String: KronauerDayInput] = [:]
        for d in sortedDays { dayByDate[d.bioDate] = d }
        let lastTz = sortedDays[sortedDays.count - 1].tzOffsetMin

        var lightLux = [Double](repeating: 110.0, count: nSteps)
        var outdoorWoLux = [Double](repeating: 0.0, count: nSteps)
        var sleepFrac = [Double](repeating: 0.0, count: nSteps)

        // 1. Ambient waking light from NOAA solar elevation
        for idx in 0..<nSteps {
            let tMid = startUnix + Int64(idx) * dtSec + dtSec / 2
            let dNum = Int(floor(Double(tMid) / 86400.0))
            let dStr = SleepPhysicsEngine.formatIsoDayNumber(dNum)
            let dayInput = dayByDate[dStr]
            let tzM = dayInput?.tzOffsetMin ?? lastTz

            let lat: Double
            let lon: Double
            if let dLat = dayInput?.latDeg, let dLon = dayInput?.lonDeg {
                lat = dLat
                lon = dLon
            } else if tzM != -420 && tzM != -480 {
                lat = sfLatDeg
                lon = Double(tzM) / 4.0
            } else {
                lat = sfLatDeg
                lon = sfLonDeg
            }

            let elev = solarElevationDeg(utcEpoch: tMid, latDeg: lat, lonDeg: lon)
            if elev > 0.0 {
                let rad = min(90.0, max(0.0, elev)) * Double.pi / 180.0
                lightLux[idx] = 250.0 + 350.0 * sin(rad)
            } else {
                lightLux[idx] = 110.0
            }
        }

        // 2. Overlay outdoor daylight workouts
        for day in sortedDays {
            for wo in day.outdoorWorkouts where wo.solarElevationDeg > 0.0 && wo.endUtcEpoch > wo.startUtcEpoch {
                let elevClip = min(90.0, max(0.0, wo.solarElevationDeg))
                let woLux = 10000.0 + 25000.0 * sin(elevClip * Double.pi / 180.0)
                let i0 = max(0, Int((wo.startUtcEpoch - startUnix) / dtSec))
                let i1 = min(nSteps, Int((wo.endUtcEpoch - startUnix) / dtSec) + 1)
                if i1 > i0 {
                    for idx in i0..<i1 {
                        let b0 = startUnix + Int64(idx) * dtSec
                        let b1 = b0 + dtSec
                        let ov = max(Int64(0), min(wo.endUtcEpoch, b1) - max(wo.startUtcEpoch, b0))
                        let frac = Double(ov) / Double(dtSec)
                        if frac > 0.0 {
                            lightLux[idx] = lightLux[idx] * (1.0 - frac) + woLux * frac
                            outdoorWoLux[idx] += woLux * frac
                        }
                    }
                }
            }
        }

        // 3. Sleep darkness mask (0 lux during recorded sleep or habitual window when unworn)
        func addSleepInterval(_ sU: Int64, _ eU: Int64) {
            guard eU > sU else { return }
            let i0 = max(0, Int((sU - startUnix) / dtSec))
            let i1 = min(nSteps, Int((eU - startUnix) / dtSec) + 1)
            guard i1 > i0 else { return }
            for idx in i0..<i1 {
                let b0 = startUnix + Int64(idx) * dtSec
                let b1 = b0 + dtSec
                let ov = max(Int64(0), min(eU, b1) - max(sU, b0))
                if ov > 0 {
                    sleepFrac[idx] = min(1.0, sleepFrac[idx] + Double(ov) / Double(dtSec))
                }
            }
        }

        for day in sortedDays {
            if day.hasMainSleep && !day.sleepSegments.isEmpty {
                for seg in day.sleepSegments {
                    addSleepInterval(seg.startUtcEpoch, seg.endUtcEpoch)
                }
            } else {
                // Gap-propagated habitual window
                if let dNum = SleepPhysicsEngine.parseIsoDayNumber(day.bioDate) {
                    let baseLocalMid = Int64(dNum - 1) * 86400 - Int64(day.tzOffsetMin) * 60
                    let sU = baseLocalMid + Int64((habitualMedianOnsetHr * 3600.0).rounded())
                    let eU = baseLocalMid + Int64((habitualMedianOffsetHr * 3600.0).rounded())
                    addSleepInterval(sU, eU)
                }
            }
        }

        // Tail days (+1, +2) with habitual median sleep window
        for kDay in 1...2 {
            let baseLocalMid = Int64(lastDayNum + kDay - 1) * 86400 - Int64(lastTz) * 60
            let sU = baseLocalMid + Int64((habitualMedianOnsetHr * 3600.0).rounded())
            let eU = baseLocalMid + Int64((habitualMedianOffsetHr * 3600.0).rounded())
            addSleepInterval(sU, eU)
        }

        for idx in 0..<nSteps {
            lightLux[idx] *= (1.0 - sleepFrac[idx])
            outdoorWoLux[idx] *= (1.0 - sleepFrac[idx])
        }

        // 4. Integrate FJK99 via RK4 from seed state
        let traj = integrateRK4(
            lightLux: lightLux,
            dtHr: dtHr,
            x0: seedState.x,
            xc0: seedState.xc,
            n0: seedState.n
        )

        let tsHrRel = (0..<nSteps).map { Double($0) * dtHr }
        let (minTimesRel, minAmps) = findXMinimaSubstep(tsHr: tsHrRel, xs: traj.xs, xcs: traj.xcs)
        let cbtMinUnix = minTimesRel.map { Double(startUnix) + ($0 + phiRefHr) * 3600.0 }

        var outputs: [KronauerDailyOutput] = []
        outputs.reserveCapacity(sortedDays.count)

        for day in sortedDays {
            guard let dNum = SleepPhysicsEngine.parseIsoDayNumber(day.bioDate) else { continue }
            let baseUnix = Int64(dNum - 1) * 86400 - Int64(day.tzOffsetMin) * 60

            // Waking day window [d-1 06:00 local, d 06:00 local)
            let wStart = baseUnix + 6 * 3600
            let wEnd = baseUnix + 30 * 3600
            let i0 = max(0, Int((wStart - startUnix) / dtSec))
            let i1 = min(nSteps, Int((wEnd - startUnix) / dtSec))

            var dailyLuxHr = 0.0
            var woLuxHr = 0.0
            var ampSum = 0.0
            if i1 > i0 {
                for idx in i0..<i1 {
                    dailyLuxHr += lightLux[idx] * dtHr
                    woLuxHr += outdoorWoLux[idx] * dtHr
                    ampSum += sqrt(traj.xs[idx] * traj.xs[idx] + traj.xcs[idx] * traj.xcs[idx])
                }
            }

            let targetUnix: Double
            if day.hasMainSleep, let midHr = day.sleepMidpointLocalHr {
                targetUnix = Double(baseUnix) + midHr * 3600.0
            } else {
                targetUnix = Double(baseUnix) + 30.0 * 3600.0
            }

            let cbtMinHr: Double
            let pdlmoHr: Double
            let oscAmp: Double

            if !cbtMinUnix.isEmpty {
                var bestIdx = 0
                var bestDist = abs(cbtMinUnix[0] - targetUnix)
                for j in 1..<cbtMinUnix.count {
                    let dist = abs(cbtMinUnix[j] - targetUnix)
                    if dist < bestDist {
                        bestDist = dist
                        bestIdx = j
                    }
                }
                cbtMinHr = (cbtMinUnix[bestIdx] - Double(baseUnix)) / 3600.0
                pdlmoHr = cbtMinHr - pdlmoOffsetHr
                oscAmp = i1 > i0 ? (ampSum / Double(i1 - i0)) : minAmps[bestIdx]
            } else {
                // Fallback if horizon < 24h without a minimum crossing
                cbtMinHr = seedState.cbtMinHr
                pdlmoHr = seedState.pdlmoHr
                oscAmp = sqrt(traj.endX * traj.endX + traj.endXc * traj.endXc)
            }

            let phaseOnset = (day.hasMainSleep ? day.sleepOnsetLocalHr.map { $0 - pdlmoHr } : nil).finiteOrNil
            let phaseMid = (day.hasMainSleep ? day.sleepMidpointLocalHr.map { $0 - cbtMinHr } : nil).finiteOrNil

            // Terminal state at (bioDate + 1) 00:00:00Z
            let nextMidnightUtc = Int64(dNum + 1) * 86400
            let termStep = Int((nextMidnightUtc - startUnix) / dtSec)
            let tx: Double
            let txc: Double
            let tn: Double
            if termStep >= 0 && termStep < nSteps {
                tx = traj.xs[termStep]
                txc = traj.xcs[termStep]
                tn = traj.ns[termStep]
            } else {
                tx = traj.endX
                txc = traj.endXc
                tn = traj.endN
            }

            let termState = KronauerSeedState(
                bioDate: day.bioDate,
                x: tx.isFinite ? tx : seedState.x,
                xc: txc.isFinite ? txc : seedState.xc,
                n: tn.isFinite ? tn : seedState.n,
                cbtMinHr: cbtMinHr.isFinite ? cbtMinHr : seedState.cbtMinHr,
                pdlmoHr: pdlmoHr.isFinite ? pdlmoHr : seedState.pdlmoHr,
                oscillatorAmplitude: oscAmp.isFinite ? oscAmp : seedState.oscillatorAmplitude
            )

            outputs.append(
                KronauerDailyOutput(
                    bioDate: day.bioDate,
                    hasMainSleep: day.hasMainSleep,
                    isGapPropagated: !day.hasMainSleep,
                    cbtMinHr: termState.cbtMinHr,
                    pdlmoHr: termState.pdlmoHr,
                    oscillatorAmplitude: termState.oscillatorAmplitude,
                    phaseAngleOnsetHr: phaseOnset,
                    phaseAngleMidpointHr: phaseMid,
                    dailyLightExposureLuxHr: dailyLuxHr,
                    outdoorWorkoutLuxHr: woLuxHr,
                    terminalState: termState,
                    terminalStateUtcEpoch: nextMidnightUtc
                )
            )
        }

        return outputs
    }

    // MARK: - Midnight Shift Advance Simulator (v9 Blueprint Calibrated)

    /// Simulates days to advance pDLMO from `currentPdlmoHr` (e.g., `23.93` = 23:56)
    /// to `targetPdlmoHr` (e.g., `22.00` = 22:00) via exact FJK99 RK4 dynamics
    /// calibrated to `src/research/v9_sleep_shift_and_rested_blueprint.py:run_fjk99_advance_protocols`.
    /// With dim evenings (`<20 lux` after 22:00) + morning outdoor light (`4,000 lux`),
    /// `23:56 -> 22:00` converges in `~7-8` days (`~6-7` days with 3x/wk morning Bay swims).
    public static func estimateDaysToMidnightShift(
        currentPdlmoHr: Double,
        targetPdlmoHr: Double = 22.0,
        hasBaySwims: Bool = false,
        dimEvenings: Bool = true
    ) -> MidnightShiftEstimate {
        let curEv = currentPdlmoHr < 12.0 ? currentPdlmoHr + 24.0 : currentPdlmoHr
        let tgtEv = targetPdlmoHr < 12.0 ? targetPdlmoHr + 24.0 : targetPdlmoHr

        let stepsPerDay = Int((24.0 / dtHr).rounded()) // 96
        let burnDays = 45
        let nBurnSteps = burnDays * stepsPerDay + 1

        // Align steady-state burn-in schedule to currentPdlmoHr (baseline 23.864 -> onset 1.9167)
        let baselineShiftHr = curEv - 23.864
        var burnLux = [Double](repeating: 150.0, count: nBurnSteps)
        for i in 0..<nBurnSteps {
            var h = (Double(i) * dtHr - baselineShiftHr).truncatingRemainder(dividingBy: 24.0)
            if h < 0 { h += 24.0 }
            if h >= 1.9167 && h < 8.9167 {
                burnLux[i] = 0.0
            } else if h >= 12.5 && h < 13.0 {
                burnLux[i] = 2500.0
            } else if h >= 8.9167 && h < 18.0 {
                burnLux[i] = 780.0
            } else {
                burnLux[i] = 150.0
            }
        }
        let burnTraj = integrateRK4(lightLux: burnLux, dtHr: dtHr)
        let xInit = burnTraj.xs[nBurnSteps - 1]
        let xcInit = burnTraj.xcs[nBurnSteps - 1]
        let nInit = burnTraj.ns[nBurnSteps - 1]

        let preDays = 2
        let simDays = 28
        let tailDays = 1
        let totalDays = preDays + simDays + tailDays
        var seqLux = [Double](repeating: 0.0, count: totalDays * stepsPerDay)

        for d in 0..<preDays {
            for s in 0..<stepsPerDay {
                seqLux[d * stepsPerDay + s] = burnLux[s]
            }
        }

        func protocolDayLux(dayIdx: Int, stepIdx: Int) -> Double {
            let h = Double(stepIdx) * dtHr
            if dimEvenings {
                // Anchor protocol: Sleep [00:00, 08:00) = 0 lux; Morning [08:15, 09:00) = 4,000 lux
                // Day [08:00, 18:00) = 450 lux; Early evening [18:00, 22:00) = 100 lux; Dim [22:00, 24:00) = 20 lux
                var lux: Double
                if h < 8.0 {
                    lux = 0.0
                } else if h < 18.0 {
                    lux = 450.0
                } else if h < 22.0 {
                    lux = 100.0
                } else {
                    lux = 20.0
                }
                if h >= 8.25 && h < 9.0 {
                    lux = 4000.0
                }
                if hasBaySwims && (dayIdx % 7 == 0 || dayIdx % 7 == 2 || dayIdx % 7 == 4) {
                    if h >= 8.25 && h < 8.5 { lux = 4000.0 }
                    if h >= 8.5 && h < 9.5 { lux = 10000.0 }
                }
                return lux
            } else {
                // Morning light only (NO dim evenings — bright 200 lux until 00:30)
                var lux: Double
                if h >= 0.5 && h < 8.0 {
                    lux = 0.0
                } else if h >= 8.0 && h < 18.0 {
                    lux = 450.0
                } else {
                    lux = 200.0
                }
                if h >= 8.25 && h < 9.0 {
                    lux = 4000.0
                }
                if hasBaySwims && (dayIdx % 7 == 0 || dayIdx % 7 == 2 || dayIdx % 7 == 4) {
                    if h >= 8.5 && h < 9.5 { lux = 10000.0 }
                }
                return lux
            }
        }

        for d in 0..<simDays {
            for s in 0..<stepsPerDay {
                seqLux[(preDays + d) * stepsPerDay + s] = protocolDayLux(dayIdx: d, stepIdx: s)
            }
        }
        for s in 0..<stepsPerDay {
            seqLux[(preDays + simDays) * stepsPerDay + s] = protocolDayLux(dayIdx: simDays - 1, stepIdx: s)
        }

        let simTraj = integrateRK4(lightLux: seqLux, dtHr: dtHr, x0: xInit, xc0: xcInit, n0: nInit)
        let tsAll = (0..<seqLux.count).map { Double($0) * dtHr }
        let (mt, _) = findXMinimaSubstep(tsHr: tsAll, xs: simTraj.xs, xcs: simTraj.xcs)
        let cbtTimes = mt.map { $0 + phiRefHr }

        var pdlmos = [Double](repeating: curEv, count: simDays + 1)
        var reachedDay: Int? = curEv <= tgtEv ? 0 : nil

        for d in 0...simDays {
            let dayOriginHr = Double(preDays - 1 + d) * 24.0
            let targetHr = dayOriginHr + 6.0
            guard !cbtTimes.isEmpty else { continue }
            var bestIdx = 0
            var bestDist = abs(cbtTimes[0] - targetHr)
            for j in 1..<cbtTimes.count {
                let dist = abs(cbtTimes[j] - targetHr)
                if dist < bestDist {
                    bestDist = dist
                    bestIdx = j
                }
            }
            let cbtLoc = cbtTimes[bestIdx] - dayOriginHr
            let pdlmoLoc = cbtLoc - pdlmoOffsetHr
            let pdlmoEv = pdlmoLoc < 12.0 ? pdlmoLoc + 24.0 : pdlmoLoc
            pdlmos[d] = pdlmoEv
            if d >= 1 && reachedDay == nil && pdlmoEv <= tgtEv {
                reachedDay = d
            }
        }

        let totalAdvMin = (pdlmos[0] - pdlmos[simDays]) * 60.0
        return MidnightShiftEstimate(
            estimatedDays: reachedDay,
            reachesTargetWithin28d: reachedDay != nil,
            day7PdlmoHr: pdlmos[7].isFinite ? pdlmos[7] : curEv,
            day14PdlmoHr: pdlmos[14].isFinite ? pdlmos[14] : curEv,
            day28PdlmoHr: pdlmos[simDays].isFinite ? pdlmos[simDays] : curEv,
            totalAdvance28dMin: totalAdvMin.isFinite ? totalAdvMin : 0.0
        )
    }

    // MARK: - Synthetic 23:00-07:00 Control Calibration Check

    /// Verifies FJK99 RK4 numerical accuracy against the canonical 23:00-07:00 control schedule.
    public static func runCalibrationCheck() -> (passed: Bool, cbtMinHr: Double, pdlmoHr: Double, amplitude: Double) {
        let days = 30
        let steps = Int(Double(days) * 24.0 / dtHr)
        var lux = [Double](repeating: 100.0, count: steps)
        for i in 0..<steps {
            let h = (Double(i) * dtHr).truncatingRemainder(dividingBy: 24.0)
            if h >= 23.0 || h < 7.0 {
                lux[i] = 0.0
            } else if h >= 7.0 && h < 18.0 {
                lux[i] = 500.0
            } else {
                lux[i] = 100.0
            }
        }

        let traj = integrateRK4(lightLux: lux, dtHr: dtHr)
        let allFinite = traj.xs.allSatisfy(\.isFinite) && traj.xcs.allSatisfy(\.isFinite) && traj.ns.allSatisfy(\.isFinite)
        guard allFinite else {
            return (false, 0.0, 0.0, 0.0)
        }

        let tsHr = (0..<steps).map { Double($0) * dtHr }
        let (minTimes, _) = findXMinimaSubstep(tsHr: tsHr, xs: traj.xs, xcs: traj.xcs)
        guard let lastXmin = minTimes.last else {
            return (false, 0.0, 0.0, 0.0)
        }

        let cbtHr = (lastXmin + phiRefHr).truncatingRemainder(dividingBy: 24.0)
        var pdlmoHr = (cbtHr - pdlmoOffsetHr).truncatingRemainder(dividingBy: 24.0)
        if pdlmoHr < 0.0 { pdlmoHr += 24.0 }

        let lastDayCount = Int(24.0 / dtHr)
        let startIdx = max(0, steps - lastDayCount)
        var ampSum = 0.0
        for i in startIdx..<steps {
            ampSum += sqrt(traj.xs[i] * traj.xs[i] + traj.xcs[i] * traj.xcs[i])
        }
        let ampMean = ampSum / Double(steps - startIdx)

        let ok = (0.95...1.15).contains(ampMean)
            && (4.0...5.5).contains(cbtHr)
            && (21.0...22.5).contains(pdlmoHr)
        return (ok, cbtHr, pdlmoHr, ampMean)
    }
}
