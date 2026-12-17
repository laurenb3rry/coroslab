import Foundation

// MARK: - Spatial Morph & Deep Physiology View Models (Sendable)

public enum LensAccentTone: String, Codable, Sendable {
    case mint
    case amber
    case coral
    case bayCyan
    case deepBlue
}

public struct LensContrastPoint: Codable, Sendable, Equatable, Identifiable {
    public var id: String { label + value }
    public let label: String
    public let value: String
    public let tone: LensAccentTone

    public init(label: String, value: String, tone: LensAccentTone) {
        self.label = label
        self.value = value
        self.tone = tone
    }
}

public struct SpatialLensContent: Codable, Sendable, Equatable {
    public let eyebrow: String
    public let headline: String
    public let tone: LensAccentTone
    public let contrastPoints: [LensContrastPoint]
    public let researchNote: String
    public let tonightMove: String

    public init(
        eyebrow: String,
        headline: String,
        tone: LensAccentTone,
        contrastPoints: [LensContrastPoint],
        researchNote: String,
        tonightMove: String
    ) {
        self.eyebrow = eyebrow
        self.headline = headline
        self.tone = tone
        self.contrastPoints = contrastPoints
        self.researchNote = researchNote
        self.tonightMove = tonightMove
    }
}

public struct CausalNodeDossier: Codable, Sendable, Equatable {
    public let nodeId: String
    public let title: String
    public let categoryBadge: String
    public let tone: LensAccentTone
    public let liveReading: String
    public let personalThreshold: String
    public let whatItTracks: String
    public let personalResearchProof: String
    public let whyYouCare: String
    public let upstreamLabels: [String]
    public let downstreamLabels: [String]
    public let simulateImpactTag: String?

    public init(
        nodeId: String,
        title: String,
        categoryBadge: String,
        tone: LensAccentTone,
        liveReading: String,
        personalThreshold: String,
        whatItTracks: String,
        personalResearchProof: String,
        whyYouCare: String,
        upstreamLabels: [String],
        downstreamLabels: [String],
        simulateImpactTag: String? = nil
    ) {
        self.nodeId = nodeId
        self.title = title
        self.categoryBadge = categoryBadge
        self.tone = tone
        self.liveReading = liveReading
        self.personalThreshold = personalThreshold
        self.whatItTracks = whatItTracks
        self.personalResearchProof = personalResearchProof
        self.whyYouCare = whyYouCare
        self.upstreamLabels = upstreamLabels
        self.downstreamLabels = downstreamLabels
        self.simulateImpactTag = simulateImpactTag
    }
}

public struct CrashEpisodeDetail: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let startDate: String
    public let endDate: String
    public let durationDays: Int
    public let isTravelTriggered: Bool
    public let peakFloorBpm: Double?
    public let minHrvMs: Double?
    public let hrvLockLeadMs: Double?
    public let coolingLeadSlope: Double?
    public let leadSummary: String
    public let storyLine: String
}

public struct WeeklySignatureDay: Codable, Sendable, Equatable, Identifiable {
    public var id: Int { weekdayIndex }
    /// 0 = Mon ... 6 = Sun
    public let weekdayIndex: Int
    public let shortLabel: String
    public let avgFloorBpm: Double?
    public let avgHrvMs: Double?
    public let avgAsleepMin: Double?
    public let avgLateRemMin: Double?
    public let wiredNightPct: Double
    public let sampleCount: Int
    public let badge: String?
    public let insight: String
}

public struct EnduranceFingerprintItem: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let yourValue: String
    public let typicalNorm: String
    public let yourFillFraction: Double
    public let normFillFraction: Double
    public let tone: LensAccentTone
    public let explanation: String
}

public struct RhythmClockLaw: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let headline: String
    public let statPill: String
    public let tone: LensAccentTone
    public let body: String
}

public struct RhythmCoachingBrief: Codable, Sendable, Equatable {
    public let headline: String
    public let subheadline: String
    public let latestClockLabel: String
    public let targetGapMinutes: Int
    public let isStepDownNeeded: Bool
    public let clockLaws: [RhythmClockLaw]
    public let dimLightOnTrack: Bool
    public let morningLightOnTrack: Bool
    public let weekendCapOnTrack: Bool
    public let rem7dAvgMin: Double
    public let deepSharePct: Double
    public let remSharePct: Double
}

public struct WorkoutBreakdownItem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { label }
    public let label: String
    public let value: String
    public let detail: String
    public let tone: LensAccentTone
}

public struct WorkoutPhysiologyBrief: Codable, Sendable, Equatable {
    public let sleepInSessionSentence: String
    public let tonightSleepSentence: String
    public let sportHeadline: String
    public let items: [WorkoutBreakdownItem]
}

public struct BikeCliffPoint: Codable, Sendable, Equatable, Identifiable {
    public var id: String { workoutId }
    public let workoutId: String
    public let localDate: String
    public let trimp: Double
    public let nextNightFloorBpm: Double?
    public let breached50Bpm: Bool
}

public struct TrackCanaryPoint: Codable, Sendable, Equatable, Identifiable {
    public var id: String { workoutId }
    public let workoutId: String
    public let localDate: String
    public let priorNadirPct: Double?
    public let priorHrvZ: Double?
    public let gctDriftPct: Double
    public let gctMeanMs: Double?
}

public struct TimeSeriesPoint: Codable, Sendable, Equatable, Identifiable {
    public var id: String { date + label }
    public let date: String
    public let label: String
    public let value: Double
}

// MARK: - PersonalResearchEngine (v2.0 Sports-Medicine Coach Voice)

/// Translates personal sleep and training findings into warm, vivid,
/// zero-jargon sports-medicine coach insights. Personalized baseline stats,
/// trip labels, and crash anecdotes are loaded at runtime from `PersonalProfileStore.current`.
public enum PersonalResearchEngine: Sendable {

    /// Slop, research-paper jargon, and clumsy UI instructional tokens strictly forbidden in v2.0.
    public static let bannedSlopTokens: [String] = [
        "vagal saturation",
        "parasympathetic saturation",
        "vagal bradycardia",
        "vagal boost",
        "vagal reserve",
        "vagal tone",
        "trigeminal",
        "muscarinic",
        "generic wearables",
        "generic apps",
        "autonomic floor",
        "autonomic redline",
        "autonomic",
        "headroom",
        "lr2_",
        "lr5_",
        "lr2_strain_3d",
        "lr5_onset_3d",
        "LR-5",
        "LR-2",
        "p=",
        "q=",
        "p =",
        "q =",
        "s^-2",
        "s⁻²",
        "EF/mo",
        "Simpson's",
        "SIMPSON'S",
        "ADJ:",
        "ρ=",
        "K_VERT",
        "SRI",
        "TRIMP",
        "HOLD ORB",
        "TAP ANY NIGHT ROW",
        "HOLD HEADER",
        "HOLD ANY NODE",
    ]

    // MARK: - 1. 01 STATE · Orb, Perimeter Driver & Metric Spatial Morph Lenses

    /// Coach diagnosis inside the expanded Equilibrium Circle when inspecting the orb.
    public static func orbLens(snapshot: DailyStateSnapshot) -> SpatialLensContent {
        let tone: LensAccentTone
        let eyebrow: String
        let headline: String

        switch snapshot.equilibrium.zone {
        case .activeCrash:
            tone = .coral
            eyebrow = "IN A CRASH TODAY"
            headline = "Why You're Outside the Circle"
        case .perimeterWarning:
            tone = .amber
            eyebrow = "1–2 DAY EARLY WARNING"
            headline = "Why You're On the Edge"
        case .driftWatch:
            tone = .amber
            eyebrow = "EARLY DRIFT"
            headline = "Your Buffer Is Thinning"
        case .calm:
            tone = .mint
            eyebrow = "RESTED & READY"
            headline = "Right Inside Your Sweet Spot"
        }

        var bullets: [LensContrastPoint] = []

        let profile = PersonalProfileStore.current
        if let hrv = snapshot.hrvMeanMs.finiteOrNil {
            let norm = profile.medianHrvMs
            let normInt = Int(norm.rounded())
            let delta = hrv - norm
            let hrvTone: LensAccentTone = hrv < (norm - 14.5) ? .coral : (hrv < (norm - 6.5) ? .amber : .mint)
            let contrast = delta <= -10
                ? String(format: "%.0f ms (%.0f ms below your %d ms norm)", hrv, abs(delta), normInt)
                : (delta >= 4 ? String(format: "%.0f ms · above your %d ms norm", hrv, normInt) : String(format: "%.0f ms · right near your %d ms norm", hrv, normInt))
            bullets.append(LensContrastPoint(label: "RECOVERY (HRV)", value: contrast, tone: hrvTone))
        }

        if let stress = snapshot.onsetStress60mMean.finiteOrNil {
            let sTone: LensAccentTone = stress >= 38 ? .coral : (stress >= 30 ? .amber : .mint)
            let txt = stress >= 35
                ? String(format: "%.0f (wired — calm target is under 30)", stress)
                : String(format: "%.0f · calm under-30 start", stress)
            bullets.append(LensContrastPoint(label: "BEDTIME TENSION", value: txt, tone: sTone))
        }

        if let nn = snapshot.nnHrBpm.finiteOrNil {
            let nTone: LensAccentTone = nn >= 53 ? .coral : (nn >= 50 ? .amber : .mint)
            let txt = nn < 50
                ? String(format: "%.1f bpm · inside calm under-50 zone", nn)
                : String(format: "%.1f bpm (above your <50 bpm zone)", nn)
            bullets.append(LensContrastPoint(label: "SLEEPING LOW", value: txt, tone: nTone))
        } else if let start = snapshot.mainStartUtcEpoch {
            let clock = WatchClock.formatHHMM(epochSeconds: start, tzOffsetMin: snapshot.tzOffsetMin)
            let rem = snapshot.remMin.finiteOrNil ?? snapshot.lateC3C5RemMin.finiteOrNil ?? 0
            bullets.append(LensContrastPoint(
                label: "BEDTIME & REM",
                value: String(format: "%@ start · %.0fm total REM", clock, rem),
                tone: (snapshot.lateC3C5RemMin ?? 0) < 20 ? .amber : .mint
            ))
        }

        if let d7 = snapshot.hrvRmssdDiff7d.finiteOrNil, d7 < 7.2, bullets.count < 3 {
            bullets.append(LensContrastPoint(
                label: "HRV FREEZE",
                value: String(format: "%.1f ms swing (alarm under 7.2)", d7),
                tone: .coral
            ))
        }

        if snapshot.isPostReturnWindow, bullets.count < 3 {
            let dayStr = snapshot.daysSinceReturn.map { "Day +\($0) back in SF" } ?? "First week home"
            bullets.append(LensContrastPoint(label: "POST-FLIGHT", value: dayStr, tone: .amber))
        }

        let trimmedBullets = Array(bullets.prefix(3))

        let researchNote: String
        let tonightMove: String
        switch snapshot.equilibrium.zone {
        case .activeCrash:
            researchNote = "When your sleeping heart rate climbs above 50 bpm alongside low HRV or wired sleep, your body isn't having a random off night—it's in a real multi-day fatigue wave. Pushing hard right now drags recovery out."
            tonightMove = "Keep movement light today. Your fastest lever tonight is getting bedtime stress under 30 (drops sleeping HR ~3 bpm and cuts crash risk nearly in half) plus 7.5+ hours in bed."
        case .perimeterWarning:
            researchNote = "Your body gives you a sneaky 1–2 day heads-up before crashes: day-to-day HRV goes eerily flat or post-flight fatigue stacks up while your resting heart rate can still look totally fine."
            tonightMove = "Treat tonight as a gentle reset: dim screens early, wind down under 30 stress, and keep any bike ride under 130 load."
        case .driftWatch:
            researchNote = "You can still get a solid day in, but your calm under-50 heart rate buffer is getting thin. Catching a slide right here keeps a 2-day dip from turning into a week-long crash."
            tonightMove = "Stick to easy aerobic work or a Bay swim today, then protect a quiet final hour before sleep."
        case .calm:
            researchNote = "On rested nights below 50 bpm, your heart rests so deeply that it easily absorbs your intense 30-min road runs and bounces right back by the following night."
            tonightMove = "Green light for quality training today. Hold a calm wind-down and 7.5h window tonight to stay right here."
        }

        return SpatialLensContent(
            eyebrow: eyebrow,
            headline: headline,
            tone: tone,
            contrastPoints: trimmedBullets,
            researchNote: researchNote,
            tonightMove: tonightMove
        )
    }

    /// Deep coach insight when inspecting ANY of the 4 Perimeter Drivers (`BED STRESS`, `HRV LOCK`, `3H COOLING`, `TRAVEL / LOAD`).
    public static func driverLens(driverId: String, snapshot: DailyStateSnapshot) -> SpatialLensContent {
        let p = PersonalProfileStore.current
        switch driverId {
        case "HRV LOCK":
            let liveStr = snapshot.hrvRmssdDiff7d.finiteOrNil.map { String(format: "%.1f ms day-to-day swing", $0) } ?? "Needs back-to-back worn nights"
            let isHot = (snapshot.hrvRmssdDiff7d.finiteOrNil ?? 99) < 7.2
            return SpatialLensContent(
                eyebrow: "1–2 DAY EARLY ALARM",
                headline: "Your HRV Freezes Right Before a Crash",
                tone: isHot ? .coral : .mint,
                contrastPoints: [
                    LensContrastPoint(label: "RIGHT NOW", value: liveStr, tone: isHot ? .coral : .mint),
                    LensContrastPoint(label: "ALARM LINE", value: String(format: "Under 7.2 ms (normal is ~%.1f ms)", p.hrvSwingNormalMs), tone: .amber),
                ],
                researchNote: "Most textbooks expect wild HRV swings before burnout—your body does the exact opposite. Your night-to-night HRV locks up \(p.hrvFreezePctDrop)% stiffer 1–2 days before a crash (catching \(p.hrvFreezeCatchExamples) while heart rate still looked fine), then turns bumpy once you're inside the crash.",
                tonightMove: isHot
                    ? "Your 1–2 day alarm is flashing right now. Dial back training intensity and protect a calm, full night to break the lock."
                    : "Healthy flexibility between nights right now—no pre-crash freeze."
            )

        case "3H COOLING":
            let slope = snapshot.hrDipSlopeFirst3h.finiteOrNil
            let isFlat = (slope ?? -1.5) > -0.75
            let liveStr = slope.map { String(format: "%+.1f bpm/hr in first 3h", $0) } ?? "Waiting for overnight HR"
            return SpatialLensContent(
                eyebrow: "3–7 DAY EARLY RADAR",
                headline: "How Fast Your Heart Cools Down",
                tone: isFlat ? .amber : .mint,
                contrastPoints: [
                    LensContrastPoint(label: "LAST NIGHT", value: liveStr, tone: isFlat ? .amber : .mint),
                    LensContrastPoint(label: "HEALTHY DROP", value: "Dropping faster than -0.8 bpm/hr", tone: .mint),
                ],
                researchNote: "Days before your resting heart rate or HRV move at all, your heart stops dropping smoothly during the first 3 hours of sleep—going flat or drifting slightly up. That quiet cooling stall flashed 5–7 days ahead of \(p.coolingStallExamples).",
                tonightMove: isFlat
                    ? "Your engine stayed warm early last night. Finish dinner earlier, dim lights, and give yourself an unhurried wind-down."
                    : "Clean early cool-down last night—your heart dropped smoothly into deep sleep."
            )

        case "BED STRESS":
            let s = snapshot.onsetStress60mMean.finiteOrNil
            let isWired = (s ?? 0) >= 35.0
            let liveStr = s.map { String(format: "%.0f in hour before bed", $0) } ?? "No pre-bed stress captured"
            return SpatialLensContent(
                eyebrow: "YOUR #1 LEVER",
                headline: "How Wired You Hit the Pillow",
                tone: isWired ? .coral : ((s ?? 0) >= 30 ? .amber : .mint),
                contrastPoints: [
                    LensContrastPoint(label: "LAST NIGHT", value: liveStr, tone: isWired ? .coral : .mint),
                    LensContrastPoint(label: "CALM TARGET", value: "Under 30 (Sundays spike \(p.sundayWiredPct)%)", tone: .mint),
                ],
                researchNote: "Nothing changes your sleep like the final hour before bed. Dropping bedtime stress from 42 to 25 lowers your sleeping heart rate by 3 bpm and cuts 3-day crash risk nearly in half. Going to bed wired above 38 leads to a crash \(p.wiredCrashPct)% of the time—even if you sleep nearly 8 hours.",
                tonightMove: isWired
                    ? "Your single biggest win tonight is a true wind-down hour before sleep to pull tension under 30."
                    : "You went to bed calm—pairing under-30 stress with 7.5+ hours multiplies great mornings almost 5×."
            )

        default: // "TRAVEL / LOAD"
            let ride = max(snapshot.cycleTrimpLag0, snapshot.cycleTrimp72hMax)
            let isHot = snapshot.isPostReturnWindow || ride >= 140.0
            let travelTxt = snapshot.isPostReturnWindow
                ? (snapshot.daysSinceReturn.map { "Flying west home · Day +\($0)" } ?? "First week back in SF")
                : "Home in SF"
            let rideTxt = ride >= 140 ? String(format: "%.0f-load ride in last 3 days", ride) : "No big bike hangover"
            return SpatialLensContent(
                eyebrow: "FLIGHTS & BIG CLIMBS",
                headline: "The Two Heavy Hitters",
                tone: isHot ? .coral : .mint,
                contrastPoints: [
                    LensContrastPoint(label: "TRAVEL", value: travelTxt, tone: snapshot.isPostReturnWindow ? .coral : .mint),
                    LensContrastPoint(label: "BIKE LOAD", value: rideTxt, tone: ride >= 140 ? .amber : .mint),
                ],
                researchNote: "Two big stressors stand out across your year: half of your real crashes started during or within 7 days of flying west home—whereas \(p.travelExamplesNoCrash) caused zero. And long Bay Area bike rides (140+ load) are the only workouts that linger in your sleep for 2–4 nights.",
                tonightMove: isHot
                    ? "Give your body a few easy days: cap rides below 130 load until your sleeping heart rate drops back under 50 bpm."
                    : "Neither jet lag nor a big cycling hangover is weighing on your sleep right now."
            )
        }
    }

    /// Focal coach insight when inspecting ANY of the 4 centered metrics on `01 State`.
    public static func metricLens(metricId: String, snapshot: DailyStateSnapshot) -> SpatialLensContent {
        let p = PersonalProfileStore.current
        switch metricId {
        case "asleep":
            let hrs = (snapshot.asleepMin ?? 0) / 60.0
            let isShort = (snapshot.asleepMin ?? 450) < 360
            return SpatialLensContent(
                eyebrow: "SLEEP WINDOW",
                headline: "Why 7.5+ Hours Changes Everything",
                tone: isShort ? .amber : .mint,
                contrastPoints: [
                    LensContrastPoint(label: "LAST NIGHT", value: String(format: "%.1fh asleep", hrs), tone: isShort ? .amber : .mint),
                    LensContrastPoint(label: "SWEET SPOT", value: String(format: "7.5h+ lifts peak mornings %.1f×", p.peakRestedMultiplier), tone: .mint),
                ],
                researchNote: String(format: "Across %@, you only hit truly rested peak mornings %.0f%% of the time—mostly because of short weekday nights. Getting 7.5+ hours while calm jumps that rate to %.0f%%. And morning rescue naps genuinely restore your body just like night sleep.", p.archiveSpanLowercase, p.peakRestedBasePct, p.peakRestedCalmPct),
                tonightMove: isShort ? "Protect an extra 90 minutes tonight—hours 6 to 8 are where your clearest brain reset happens." : "Great sleep length—pair it with a calm wind-down under 30 stress to wake up sharp."
            )

        case "late_rem":
            let totalRem = snapshot.remMin.finiteOrNil
            let lateRem = snapshot.lateC3C5RemMin.finiteOrNil
            let isLow = (lateRem ?? 0) < 25
            return SpatialLensContent(
                eyebrow: "EARLY VS. LATE DREAM SLEEP",
                headline: "Why Late REM Matters Most",
                tone: isLow ? .amber : .mint,
                contrastPoints: [
                    LensContrastPoint(label: "TOTAL REM", value: totalRem.map { String(format: "%.0fm across night", $0) } ?? "--", tone: .mint),
                    LensContrastPoint(label: "LATE REM (C3–5)", value: lateRem.map { String(format: "%.0fm in final cycles", $0) } ?? "--", tone: isLow ? .amber : .mint),
                ],
                researchNote: "You can get early REM in your first couple of cycles (that's why you see orange REM bars on the chart), while still missing your late-night Cycles 3–5 REM. On short nights your brain fiercely guards Deep sleep (keeping \(p.shortNightDeepKeepPct)%), but waking early slices off \(p.shortNightRemCutPct)% of those long, deep final dream cycles—leaving you mentally foggy even if your legs feel fine.",
                tonightMove: isLow ? "Give yourself a 7.5h+ window tonight so your body reaches cycles 3 through 5 undisturbed." : "Your final dream cycles finished cleanly—great setup for clear focus and mood today."
            )

        case "floor_bpm":
            let bpm = snapshot.nnHrBpm.finiteOrNil
            let isUnder50 = (bpm ?? 99) < 50.0
            let nightsOutOfTen = max(1, min(9, Int((p.below50PctFallback / 10.0).rounded())))
            return SpatialLensContent(
                eyebrow: "YOUR PERSONAL 50 BPM LINE",
                headline: "Why Under 50 bpm Is Your Sweet Spot",
                tone: bpm == nil ? .amber : (isUnder50 ? .mint : .coral),
                contrastPoints: [
                    LensContrastPoint(label: "LAST NIGHT", value: bpm.map { String(format: "%.1f bpm lowest", $0) } ?? "Waiting for HR", tone: isUnder50 ? .mint : .coral),
                    LensContrastPoint(label: "YOUR NORM", value: String(format: "%.1f bpm · %d in 10 nights <50", p.medianFloorBpm, nightsOutOfTen), tone: .mint),
                ],
                researchNote: "Your heart drops below 50 bpm on \(nightsOutOfTen) out of 10 nights—the mark of a well-trained endurance engine that rests super deep. Because your true baseline is that low, crossing above 50 bpm (even to 53 bpm) means your engine is running warm from stress, travel, or a big ride.",
                tonightMove: isUnder50 ? "Right inside your calm under-50 zone—your body is deeply rested." : "Drop bedtime stress under 30 tonight—it's the fastest dial to pull your heart rate back under 50 bpm."
            )

        default: // "overnight_hrv"
            let hrv = snapshot.hrvMeanMs.finiteOrNil
            let normInt = Int(p.medianHrvMs.rounded())
            let isLow = (hrv ?? p.medianHrvMs) < (p.medianHrvMs - 12.5)
            return SpatialLensContent(
                eyebrow: "OVERNIGHT RECOVERY (HRV)",
                headline: "Why Drops Below Your Norm Matter",
                tone: isLow ? .coral : .mint,
                contrastPoints: [
                    LensContrastPoint(label: "LAST NIGHT", value: hrv.map { String(format: "%.0f ms average", $0) } ?? "--", tone: isLow ? .coral : .mint),
                    LensContrastPoint(label: "YOUR NORM", value: "~\(normInt) ms (endurance baseline)", tone: .mint),
                ],
                researchNote: "Your normal overnight HRV sits around \(normInt) ms—high enough that even during a real crash it can still look decent on paper. That's why we compare tonight strictly against YOUR own 28-day norm and watch when day-to-day HRV freezes up under 7.2 ms.",
                tonightMove: isLow ? "Take a meaningful dip below your norm seriously—ease off hard workouts until HRV climbs back toward your baseline." : "Strong recovery reserve overnight—keep bedtime calm to hold it here."
            )
        }
    }

    /// Coach discovery card for the HR & HRV Seesaw in `SleepBreakdownSection`.
    public static func seesawDiscoveryLens(snapshot: DailyStateSnapshot) -> SpatialLensContent {
        let state = SeesawState.classify(antiphaseR: snapshot.hrHrvAntiphaseR)
        let nadir = snapshot.lemursNadirBinPct.finiteOrNil

        let stateLabel: String
        let stateTone: LensAccentTone
        switch state {
        case .calm:
            stateLabel = "Calm & steady (<50 bpm)"
            stateTone = .mint
        case .normal:
            stateLabel = "Balanced give-and-take"
            stateTone = .mint
        case .reactive:
            stateLabel = "Reactive seesaw (+12% late fade)"
            stateTone = .coral
        case nil:
            stateLabel = "Needs paired HR + HRV"
            stateTone = .amber
        }

        return SpatialLensContent(
            eyebrow: "HOW TO READ THIS CHART",
            headline: "The Heart Rate & HRV Seesaw",
            tone: state == .reactive ? .coral : .mint,
            contrastPoints: [
                LensContrastPoint(label: "SEESAW", value: stateLabel, tone: stateTone),
                LensContrastPoint(
                    label: "HR BOTTOM",
                    value: nadir.map { String(format: "%.0f%% into sleep (redline >80%%)", $0) } ?? "Waiting for HR",
                    tone: (nadir ?? 50) > 80 ? .amber : .mint
                ),
            ],
            researchNote: "When you're truly rested below 50 bpm, your HRV glides along calmly instead of jumping every time your heart rate bumps. When you're tired or stressed, the red and green lines snap in opposite directions like a seesaw—which predicts ~12% harder heart effort in the final quarter of tomorrow's run or swim. And if your heart rate doesn't bottom out until the very end of sleep (>80%), track legs fade 4× faster.",
            tonightMove: "A relaxed hour before bed lets your heart cool below 50 bpm early in the night—giving you both a calm seesaw and an early HR bottom."
        )
    }

    /// Crystal-clear 1–2 sentence coach takeaway explaining Deep + Total REM vs Late REM (eliminating the `0m` vs orange bars confusion!).
    public static func sleepStagesTakeaway(snapshot: DailyStateSnapshot) -> String {
        let deep = snapshot.deepMin.finiteOrNil ?? 0
        let totalRem = snapshot.remMin.finiteOrNil ?? 0
        let lateRem = snapshot.lateC3C5RemMin.finiteOrNil ?? 0

        if totalRem >= 15 && lateRem < 15 {
            return String(
                format: "You got %.0f min of early REM (those orange bars) plus %.0f min of Deep physical repair—but waking early cut off your final 2 hours of long, late-cycle REM, which is the exact part that leaves you waking up clear-headed.",
                totalRem, deep
            )
        }
        if deep >= 50 && lateRem < 20 {
            return String(
                format: "Your body locked in %.0f min of Deep physical repair early, while late-night REM finished at %.0f min—your legs can move today, though mental sharpness may feel a step behind.",
                deep, lateRem
            )
        }
        if deep >= 50 && lateRem >= 40 {
            return String(
                format: "Both halves showed up: %.0f min of Deep muscle repair early and %.0f min of late-night dream sleep—expect steady energy and a clear head this morning.",
                deep, lateRem
            )
        }
        if deep < 35 && lateRem < 20 {
            return String(
                format: "Both Deep repair (%.0f min) and late dream sleep (%.0f min) ran short last night—keep workouts easy and give yourself an earlier night tonight.",
                deep, lateRem
            )
        }
        if lateRem >= 40 {
            return String(
                format: "You reached %.0f min of late-cycle REM in your final hours of sleep—that's the brain-and-mood reset that makes mornings feel effortless.",
                lateRem
            )
        }
        return String(
            format: "Deep repair hit %.0f min and total REM reached %.0f min (%.0f min late)—stretching sleep past 7.5 hours opens up those longest final dream cycles.",
            deep, max(totalRem, lateRem), lateRem
        )
    }

    public static func bedtimeStressCaption(onsetStress: Double?) -> String {
        guard let s = onsetStress.finiteOrNil else {
            return "Your watch didn't record stress during the hour before you fell asleep."
        }
        if s < 30.0 {
            return String(format: "At %.0f, you went to bed genuinely calm (under 30)—the single habit that cuts your 3-day crash risk nearly in half.", s)
        }
        if s < 38.0 {
            return String(format: "At %.0f, you were still slightly keyed up heading into bed. Pulling this under 30 helps your heart cool down much faster.", s)
        }
        return String(format: "At %.0f, you went to bed wired. On nights this tense, your body still crashes %d%% of the time—even when you sleep almost 8 hours.", s, PersonalProfileStore.current.wiredCrashPct)
    }

    public static func tonightForecastCaption(
        predictedBpm: Double?,
        bandBpm: Double,
        onsetStress: Double? = nil
    ) -> String {
        guard let pred = predictedBpm.finiteOrNil else {
            return "Once a full sleep night syncs, we'll forecast tonight's sleeping heart-rate floor here."
        }
        if pred < 50.0 {
            return String(format: "Tonight's sleeping heart rate is projected around %.1f bpm (±%.1f)—right inside your calm under-50 zone for deep recovery.", pred, bandBpm)
        }
        if let s = onsetStress.finiteOrNil, s >= 38.0 {
            return String(format: "Because your bedtime stress hit %.0f, tonight's sleeping heart rate is projected around %.0f bpm—keeping your engine revved above your calm <50 bpm zone. Winding down under 30 tonight is the fastest way to pull it back down.", s, pred)
        }
        return String(format: "Projected around %.1f bpm (±%.1f)—still a little above your calm under-50 zone. A relaxed final hour under 30 stress tonight is the fastest way to drop it back below 50.", pred, bandBpm)
    }

    // MARK: - 2. 02 WEB · Coach Dossiers for 4-Layer Neural Network (LIVE + SIMULATE)

    public static func simulateImpactTag(for nodeId: String) -> String? {
        switch nodeId {
        case "sim_calm_bed", "bedtime_tension", "onset_stress_60m": return "-47% RISK"
        case "sim_bay_swim", "morning_bay_swim": return "-28M CLOCK"
        case "sim_full_sleep", "sleep_duration": return "+LATE REM"
        case "sim_dim_lights", "clock_drifted_late", "pdlmo_phase": return "DIM 10PM"
        case "sim_easy_rides", "big_bike_load", "cycling_trimp": return "NO 3D TAIL"
        case "sim_protect_weekend", "weekend_catchup": return "HOLD CLOCK"
        default: return nil
        }
    }

    public static func causalNodeDossier(
        node: CausalGraphNodeState,
        evaluation: CausalGraphEvaluation,
        snapshot: DailyStateSnapshot?
    ) -> CausalNodeDossier {
        let labelById = Dictionary(uniqueKeysWithValues: evaluation.nodes.map { ($0.id, $0.displayLabel) })
        let upstream = evaluation.edges.filter { $0.target == node.id }.compactMap { labelById[$0.source] }
        let downstream = evaluation.edges.filter { $0.source == node.id }.compactMap { labelById[$0.target] }

        let tone: LensAccentTone = node.isActiveAlert ? .coral : (node.isProtectiveActive ? .mint : .deepBlue)
        let p = PersonalProfileStore.current
        let nightsOutOfTen = max(1, min(9, Int((p.below50PctFallback / 10.0).rounded())))

        switch node.id {
        case "westward_travel", "travel_post_return":
            return CausalNodeDossier(
                nodeId: node.id, title: "Westward Travel & Return", categoryBadge: "3–7 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "First 7 days after flying west home",
                whatItTracks: "Whether you've been away across time zones or landed back in San Francisco within the past 7 days.",
                personalResearchProof: "Half of your real crashes across \(p.archiveSpanLowercase) started during or right after flying west home, bumping your sleeping heart rate up ~3.5 bpm. Meanwhile, \(p.travelExamplesNoCrash) caused zero crashes.",
                whyYouCare: "When you fly back from \(p.travelExamplesWestward), give yourself a 7-day buffer: skip huge bike climbs and keep bedtimes calm.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "cooling_3h_slowed", "hr_dip_slope_3h":
            return CausalNodeDossier(
                nodeId: node.id, title: "3-Hour Early Cooling", categoryBadge: "3–7 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Healthy drop faster than -0.8 bpm/hr",
                whatItTracks: "How smoothly your heart rate drops during your first 3 hours asleep.",
                personalResearchProof: "Your earliest 3–7 day crash tell. Days before morning HRV drops, your heart stops cooling down cleanly in the first 3 hours—flattening out before \(p.coolingStallDossierExamples).",
                whyYouCare: "It's an early yellow light while you still feel fine: dialing back late meals and screen glow here prevents a deeper slide.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "big_bike_load", "cycling_trimp", "sim_easy_rides":
            return CausalNodeDossier(
                nodeId: node.id, title: "Big \(p.cyclingHillsName)", categoryBadge: node.category == .modifiableLever ? "NEXT 1–3 DAYS" : "3–7 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Under 130 easy · 140+ lingers 2–4 nights",
                whatItTracks: "Heavy cycling sessions—your Bay Area rides average \(p.cyclingAvgDurationLabel) (\(p.cyclingAvgLoad) load), packing 2–3× the total work of a run.",
                personalResearchProof: "Big rides are the ONLY workout in your archive that causes a 2–4 night sleep hangover. \(p.cyclingOver50Pct)% of rides push your sleeping heart rate above 50 bpm—and 100% of rides over \(p.cyclingHardRedlineLoad) load do.",
                whyYouCare: "Save big 180+ load climbs for rested weekends when you have two calm nights ahead, and cap recovery-week rides under 130 load.",
                upstreamLabels: upstream, downstreamLabels: downstream, simulateImpactTag: "NO 3D TAIL"
            )

        case "morning_bay_swim", "sim_bay_swim":
            return CausalNodeDossier(
                nodeId: node.id, title: "Morning SF Bay Swim", categoryBadge: node.category == .modifiableLever ? "NEXT 1–3 DAYS" : "3–7 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "3 morning swims/wk anchor your clock",
                whatItTracks: "Morning swims in San Francisco Bay—bright outdoor ocean light plus calm cold-water aerobic work.",
                personalResearchProof: "Morning Bay swims are your #1 sleep-clock anchor, pulling your internal clock \(p.swimClockAdvanceMinRange) minutes earlier with zero overnight heart-rate tax. Just don't use them as an emergency recovery fix the day after a massive bike climb.",
                whyYouCare: "Pairing 3 morning Bay swims a week with dimmer evenings after 10 PM moves your body toward a natural midnight–8 AM schedule in about a week.",
                upstreamLabels: upstream, downstreamLabels: downstream, simulateImpactTag: "-\(p.swimClockAdvanceMidMin)M CLOCK"
            )

        case "road_run_rebound":
            return CausalNodeDossier(
                nodeId: node.id, title: "Road Run Rebound", categoryBadge: "3–7 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "30–40 min runs bounce back <24h",
                whatItTracks: "Recent SF road runs—even when you run hard, your body clears them surprisingly fast.",
                personalResearchProof: String(format: "Unlike long rides, your short road runs dip HRV only briefly on the same night, then rebound +%.1f ms higher the very next night—pushing most of those nights right back below 50 bpm.", p.runReboundHrvMs),
                whyYouCare: "You don't need to fear a normal 30-min run dragging down your week—it actually tends to leave you sleeping deeper the night after.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "weekend_catchup", "sim_protect_weekend":
            return CausalNodeDossier(
                nodeId: node.id, title: "Weekend Sleep & Anchor", categoryBadge: node.category == .modifiableLever ? "NEXT 1–3 DAYS" : "3–7 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "7.5h+ sleep · cap Fri–Sat drift ≤45m",
                whatItTracks: "Weekend recovery sleep and keeping Fri–Sat bedtimes from sliding 2 hours later.",
                personalResearchProof: String(format: "Weekend catch-up works WITH your late body clock—making Monday morning your strongest recovery peak of the entire week (%.1f bpm / %.0f ms). The only catch: staying up 2 hours late Fri–Sat snaps your sleep clock back ~50 minutes.", p.mondayFloorFallback, p.mondayHrvFallback),
                whyYouCare: "Get your full weekend sleep while keeping bedtime within 45 minutes of normal so you keep the Monday peak without wrecking Tuesday.",
                upstreamLabels: upstream, downstreamLabels: downstream, simulateImpactTag: "HOLD CLOCK"
            )

        case "hrv_froze_rigid", "hrv_rigidity_7d":
            return CausalNodeDossier(
                nodeId: node.id, title: "HRV Froze Rigid", categoryBadge: "1–2 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: String(format: "Alarm under 7.2 ms (normal ~%.1f ms)", p.hrvSwingNormalMs),
                whatItTracks: "How much your overnight HRV changes from one night to the next over the past week.",
                personalResearchProof: "One of the coolest quirks of your body: instead of getting erratic before a crash, your day-to-day HRV freezes \(p.hrvFreezePctDrop)% rigid 1–2 nights before a crash starts (catching \(p.hrvFreezeCatchShort) early), then turns chaotic once the crash hits.",
                whyYouCare: "When this node lights up, your body is giving you a 48-hour head start—ease off workouts and get to bed calm tonight.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "sleep_debt_3d":
            return CausalNodeDossier(
                nodeId: node.id, title: "3-Day Sleep Debt", categoryBadge: "1–2 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Watch above 200m · redline 250m+",
                whatItTracks: "Missing sleep hours stacked up over the past 3 nights compared to a full 7.5-hour baseline.",
                personalResearchProof: "Short midweek nights stack quietly. Once 3-day debt climbs past 250 minutes, your legs lose springiness on fast track intervals and late dream sleep drops sharply.",
                whyYouCare: "Paying back sleep debt with one 8-hour night or a morning rescue nap restores your mental edge and leg snap fast.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "clock_drifted_late", "pdlmo_phase", "sim_dim_lights":
            return CausalNodeDossier(
                nodeId: node.id, title: "Body Sleep Clock", categoryBadge: node.category == .modifiableLever ? "TONIGHT" : "1–2 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Goal: 10:00 PM signal → 12–8 AM sleep",
                whatItTracks: "When your brain releases evening melatonin—opening your natural sleep window about 2 hours later.",
                personalResearchProof: "Your natural body clock sits late around midnight. Bright screens at night cancel \(p.eveningLightCancelPct)% of morning sunlight gains, so dimming lights after 10 PM is non-negotiable if you want midnight–8 AM to feel effortless.",
                whyYouCare: "Sleeping out of sync with your internal clock makes your heart work noticeably harder in the final quarter of runs and swims.",
                upstreamLabels: upstream, downstreamLabels: downstream, simulateImpactTag: "DIM 10PM"
            )

        case "steady_recovery":
            return CausalNodeDossier(
                nodeId: node.id, title: "Steady Recovery Momentum", categoryBadge: "1–2 DAYS AGO", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Sleeping floor <50 bpm + normal HRV",
                whatItTracks: "Multi-night calm momentum—when your heart stayed under 50 bpm and recovery stayed flexible.",
                personalResearchProof: "Because your heart rate carries strong night-to-night momentum, stringing together 2–3 calm nights below 50 bpm builds a deep shock absorber for hard training.",
                whyYouCare: "This is the green-light foundation behind your best workouts and Monday mornings.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "bedtime_tension", "onset_stress_60m", "sim_calm_bed":
            return CausalNodeDossier(
                nodeId: node.id, title: "Bedtime Tension (Final Hour)", categoryBadge: node.category == .modifiableLever ? "TONIGHT" : "LAST NIGHT", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Calm under 30 · Wired 38+",
                whatItTracks: "How keyed up your nervous system was during the last 60 minutes before falling asleep.",
                personalResearchProof: "Your #1 lever across \(p.archiveSpanLowercase). Dropping bedtime stress from 42 to 25 lowers sleeping heart rate by ~3 bpm and cuts 3-day crash risk nearly in half. Watch Sunday nights—wired bedtimes spike to \(p.sundayWiredPct)% there.",
                whyYouCare: "Even nearly 8 hours of sleep crashes \(p.wiredCrashPct)% of the time if you hit the pillow wired. Winning this single hour transforms tomorrow.",
                upstreamLabels: upstream, downstreamLabels: downstream, simulateImpactTag: "-47% RISK"
            )

        case "sleeping_floor", "nn_hr_50bpm_floor":
            return CausalNodeDossier(
                nodeId: node.id, title: "Sleeping Heart Floor", categoryBadge: "LAST NIGHT", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Calm sweet spot below 50.0 bpm",
                whatItTracks: "Your lowest sustained 5-minute sleeping heart rate overnight.",
                personalResearchProof: String(format: "You rest below 50 bpm on %d out of 10 nights (median %.1f bpm)—that's your personal deep-rest plateau. Crossing above 50 bpm is your body's clearest sign that stress, travel, or a big ride is still lingering.", nightsOutOfTen, p.medianFloorBpm),
                whyYouCare: "Keep an eye on 50 bpm as your personal dividing line: below it means ready to roll; above it means prioritize recovery.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "hr_hrv_seesaw", "hrv_seesaw":
            return CausalNodeDossier(
                nodeId: node.id, title: "HR–HRV Seesaw", categoryBadge: "LAST NIGHT", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Smooth & calm below 50 bpm",
                whatItTracks: "Whether overnight HRV glided smoothly or snapped opposite to every heart-rate bump.",
                personalResearchProof: "Calm nights are nearly 5× more likely when your heart drops under 50 bpm. When fatigue sets in, the two curves whipsaw against each other—predicting +12% harder heart effort in the final quarter of tomorrow's run or swim.",
                whyYouCare: "After a reactive seesaw night, start your run or swim a touch easier so the final miles stay smooth.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "late_night_rem", "late_c3_c5_rem", "sim_full_sleep", "sleep_duration":
            return CausalNodeDossier(
                nodeId: node.id, title: "Late-Night Dream Sleep", categoryBadge: node.category == .modifiableLever ? "TONIGHT" : "LAST NIGHT", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "40m+ late REM · 7.5h+ total sleep",
                whatItTracks: "Dream sleep in Cycles 3–5 during the last 2 hours of a full night.",
                personalResearchProof: "Short midweek nights keep \(p.shortNightDeepKeepPct)% of your early Deep muscle repair—but chop off \(p.shortNightRemCutPct)% of late-cycle REM. Getting 7.5+ hours restores those final cycles and multiplies peak mornings almost 5×.",
                whyYouCare: "Even if you see early orange REM bars on a short night, protecting hours 6–8 is what makes you wake up sharp and clear-headed.",
                upstreamLabels: upstream, downstreamLabels: downstream, simulateImpactTag: "+LATE REM"
            )

        case "hr_bottom_timing", "lemurs_nadir":
            return CausalNodeDossier(
                nodeId: node.id, title: "HR Bottom Timing", categoryBadge: "LAST NIGHT", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Early/mid ≤70% · Late warning >80%",
                whatItTracks: "How late in the night your heart rate finally reached its lowest beat.",
                personalResearchProof: String(format: "Out of every sleep metric tested, a late heart-rate bottom (>80%% through sleep) was your #1 predictor of tired legs on the track—quadrupling late-rep stride fade (%.0f%% vs %.1f%%).", p.trackFadeLatePct, p.trackFadeEarlyPct),
                whyYouCare: "If your heart kept sliding down right until your alarm, swap fast track reps for an easy jog or Bay swim.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "sim_now":
            return CausalNodeDossier(
                nodeId: node.id, title: "Where You Are Right Now", categoryBadge: "STARTING POINT", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Anchor for tonight's forward path",
                whatItTracks: "Your real overnight physiology from this morning—the launchpad for tonight's choices.",
                personalResearchProof: "Switch levers in Tonight and Next 1–3 Days to watch how your projected recovery path reroutes in real time.",
                whyYouCare: "Even inside a crash, you have way more control tonight than it feels like—especially through calming bedtime tension and protecting sleep length.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        case "outcome_inside", "outcome_recovering", "outcome_crashing":
            return CausalNodeDossier(
                nodeId: node.id, title: node.displayLabel.capitalized, categoryBadge: "PROJECTED PATH", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Calm <25% risk · <50 bpm floor",
                whatItTracks: "Where your chosen habits tonight and over the next 1–3 days steer your body.",
                personalResearchProof: "Built directly from your own \(p.archiveSpanLowercase) response curves—calming pre-bed stress, sleeping 7.5h+, capping big rides, and morning Bay swims.",
                whyYouCare: "Notice how combining calm wind-down + full sleep shifts you straight back inside your recovery circle.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )

        default: // "today_output", "strain_crash_3d"
            return CausalNodeDossier(
                nodeId: node.id, title: "Today's Compounded State", categoryBadge: "TODAY", tone: tone,
                liveReading: node.valueSubtitle, personalThreshold: "Calm <25% · Edge 25–45% · Crash 45%+",
                whatItTracks: "How everything from the last 7 days, the last 48 hours, and last night combined into how your body feels today.",
                personalResearchProof: p.archiveCrashSummaryNote,
                whyYouCare: "Switch to SIMULATE at the top right to test which choices tonight pull you back into your sweet spot fastest.",
                upstreamLabels: upstream, downstreamLabels: downstream
            )
        }
    }

    // MARK: - 3. 01 STATE · TRENDS Archive Miners (Exact 8 Real Crashes!)

    /// Mines her true multi-day crash episodes:
    /// - Preserves all verified HMM archive episodes (`troughEpisodeId != nil` -> exact 8 real crashes: 4 Travel, 4 Home).
    /// - Never inflates single live synced nights (`troughEpisodeId == nil`) into separate 1-day crashes;
    ///   only groups post-seed live nights if a genuine sustained `>= 5`-day multi-day crash develops.
    public static func mineCrashEpisodes(from allNights: [DailyNightRow]) -> [CrashEpisodeDetail] {
        let sorted = allNights.sorted { $0.bioDate < $1.bioDate }
        var grouped: [(id: String, rows: [DailyNightRow])] = []

        // 1. Group explicit verified HMM archive episodes (`troughEpisodeId != nil`)
        var curId: String? = nil
        var curRows: [DailyNightRow] = []

        // 2. Separately coalesce contiguous live post-seed strain nights (`troughEpisodeId == nil`)
        //    and ONLY count as a real multi-day crash if >= 5 consecutive days (archive min is 6 days).
        var liveRun: [DailyNightRow] = []
        var liveGap = 0

        func flushLiveRun() {
            if liveRun.count >= 5, let first = liveRun.first {
                grouped.append(("live_\(first.bioDate)", liveRun))
            }
            liveRun = []
            liveGap = 0
        }

        for r in sorted {
            if r.isStrainTrough, let eid = r.troughEpisodeId, !eid.isEmpty {
                flushLiveRun()
                if curId == eid {
                    curRows.append(r)
                } else {
                    if let prev = curId, !curRows.isEmpty {
                        grouped.append((prev, curRows))
                    }
                    curId = eid
                    curRows = [r]
                }
            } else {
                if let prev = curId, !curRows.isEmpty {
                    grouped.append((prev, curRows))
                    curId = nil
                    curRows = []
                }

                if r.isStrainTrough && r.troughEpisodeId == nil {
                    liveRun.append(r)
                    liveGap = 0
                } else if !liveRun.isEmpty {
                    if !r.hasMainSleep && liveGap < 1 {
                        liveGap += 1
                    } else {
                        flushLiveRun()
                    }
                }
            }
        }
        if let prev = curId, !curRows.isEmpty {
            grouped.append((prev, curRows))
        }
        flushLiveRun()

        let byDateIndex = Dictionary(uniqueKeysWithValues: sorted.enumerated().map { ($0.element.bioDate, $0.offset) })

        return grouped.compactMap { ep in
            guard let first = ep.rows.first, let last = ep.rows.last else { return nil }
            let startIdx = byDateIndex[first.bioDate] ?? 0
            let preLo = max(0, startIdx - 7)
            let preSlice = startIdx > preLo ? Array(sorted[preLo..<startIdx]) : []

            let dests = (ep.rows + preSlice).compactMap(\.tripDestination).filter { !$0.isEmpty }
            let primaryDest = dests.first
            let isTravel = ep.rows.contains(where: { $0.isTravelAway || $0.isPostReturnWindow }) || primaryDest != nil

            let title = friendlyCrashTitle(episodeId: ep.id, startDate: first.bioDate, destination: primaryDest, days: ep.rows.count)
            let peakFloor = ep.rows.compactMap { $0.nnHrBpm.finiteOrNil }.max()
            let minHrv = ep.rows.compactMap { $0.inSleepHrvMean.finiteOrNil }.min()
            let minLock = preSlice.compactMap { $0.hrvRmssdDiff7d.finiteOrNil }.min()
            let maxSlope = preSlice.compactMap { $0.hrDipSlopeFirst3h.finiteOrNil }.max()

            var alarms: [String] = []
            if let lk = minLock, lk < 7.2 {
                alarms.append(String(format: "HRV froze to %.1f ms ahead", lk))
            }
            if let sl = maxSlope, sl > -0.75 {
                alarms.append(String(format: "3h cooling stalled (%+.1f/hr)", sl))
            }
            if isTravel {
                alarms.append("Flying west home")
            }
            let leadSummary = alarms.isEmpty ? "Fast onset" : alarms.joined(separator: " · ")

            let profile = PersonalProfileStore.current
            let story: String
            if let customStory = profile.crashEpisodeStories[ep.id] {
                story = customStory
            } else {
                let causeTxt = isTravel ? "flying west home" : "stacked home fatigue"
                story = String(format: "%d-day crash driven by %@—sleeping heart rate climbed to %.1f bpm while recovery dipped to %.0f ms.", ep.rows.count, causeTxt, peakFloor ?? 53.0, minHrv ?? 75.0)
            }

            return CrashEpisodeDetail(
                id: ep.id,
                title: title,
                startDate: first.bioDate,
                endDate: last.bioDate,
                durationDays: ep.rows.count,
                isTravelTriggered: isTravel,
                peakFloorBpm: peakFloor,
                minHrvMs: minHrv,
                hrvLockLeadMs: minLock,
                coolingLeadSlope: maxSlope,
                leadSummary: leadSummary,
                storyLine: story
            )
        }
    }

    private static func friendlyCrashTitle(episodeId: String, startDate: String, destination: String?, days: Int) -> String {
        if let dest = destination, !dest.isEmpty {
            if let aliased = PersonalProfileStore.current.friendlyDestinationTitle(for: dest, days: days) {
                return aliased
            }
            return "\(dest) Return"
        }
        let parts = startDate.split(separator: "-")
        let months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
        if parts.count == 3, let m = Int(parts[1]), m >= 1, m <= 12 {
            return "\(months[m - 1]) Home"
        }
        return "Home Crash"
    }

    /// Mines her Mon–Sun weekly pattern (tight, human, zero clutter).
    public static func mineWeeklySignature(from allNights: [DailyNightRow]) -> [WeeklySignatureDay] {
        let worn = allNights.filter(\.hasMainSleep)
        var buckets = Array(repeating: [DailyNightRow](), count: 7)
        for r in worn {
            if let calWd = isoWeekday(r.bioDate) {
                let monZero = (calWd + 5) % 7
                buckets[monZero].append(r)
            }
        }

        let labels = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
        return (0..<7).map { idx in
            let rows = buckets[idx]
            let floors = rows.compactMap { $0.nnHrBpm.finiteOrNil }
            let hrvs = rows.compactMap { $0.inSleepHrvMean.finiteOrNil }
            let asleeps = rows.compactMap { $0.mainSleepAsleepMin.finiteOrNil }
            let rems = rows.compactMap { $0.lateC3C5RemMin.finiteOrNil }
            let wiredCount = rows.filter {
                ($0.onsetStress60mMean.finiteOrNil ?? 0) >= 38.0 || ($0.inSleepStressMean.finiteOrNil ?? 0) >= 30.0
            }.count
            let wiredPct = rows.isEmpty ? 0.0 : (100.0 * Double(wiredCount) / Double(rows.count))

            let avgFloor = mean(floors)
            let avgHrv = mean(hrvs)
            let avgAsleep = mean(asleeps)
            let avgRem = mean(rems)

            let p = PersonalProfileStore.current
            let badge: String?
            let insight: String
            switch idx {
            case 0:
                badge = "WEEKLY PEAK"
                insight = String(format: "Your best recovery morning of the week (%.1f bpm / %.0f ms)—weekend catch-up works WITH your late body clock instead of against it.", avgFloor ?? p.mondayFloorFallback, avgHrv ?? p.mondayHrvFallback)
            case 1, 2, 3:
                badge = "REM DIP"
                insight = String(format: "Early alarms trim sleep to %.1fh and cut late dream sleep to %.0fm—your muscles recover fine, but brain fog stacks midweek.", (avgAsleep ?? 350) / 60.0, avgRem ?? 20.0)
            case 4:
                badge = nil
                insight = String(format: "Bridge into the weekend averaging %.1fh asleep and %.0fm late REM.", (avgAsleep ?? 386) / 60.0, avgRem ?? 27.0)
            case 5:
                badge = "RECHARGE"
                insight = String(format: "Extra weekend sleep (%.1fh) brings back %.0fm of late REM—just keep bedtime within 45 min so your clock stays steady.", (avgAsleep ?? 463) / 60.0, avgRem ?? 41.0)
            default:
                badge = "SUNDAY WIRED"
                insight = String(format: "Longest sleep of the week (%.1fh), yet Sunday nights are your biggest wired-bedtime trap (%d%% tense). Start winding down at 10 PM.", (avgAsleep ?? 481) / 60.0, p.sundayWiredPct)
            }

            return WeeklySignatureDay(
                weekdayIndex: idx,
                shortLabel: labels[idx],
                avgFloorBpm: avgFloor,
                avgHrvMs: avgHrv,
                avgAsleepMin: avgAsleep,
                avgLateRemMin: avgRem,
                wiredNightPct: wiredPct,
                sampleCount: rows.count,
                badge: badge,
                insight: insight
            )
        }
    }

    /// Mines her unique body traits in warm, vivid sports-coach voice (ZERO "vagal saturation", ZERO "generic wearables"!).
    public static func mineEnduranceFingerprint(
        from allNights: [DailyNightRow],
        workouts: [WorkoutSummaryRow]
    ) -> [EnduranceFingerprintItem] {
        let p = PersonalProfileStore.current
        let worn = allNights.filter(\.hasMainSleep)
        let nnVals = worn.compactMap { $0.nnHrBpm.finiteOrNil }
        let hrvVals = worn.compactMap { $0.inSleepHrvMean.finiteOrNil }
        let medFloor = median(nnVals) ?? p.medianFloorBpm
        let medHrv = median(hrvVals) ?? p.medianHrvMs
        let below50Pct = nnVals.isEmpty ? p.below50PctFallback : (100.0 * Double(nnVals.filter { $0 < 50.0 }.count) / Double(nnVals.count))

        let baySwims = workouts.filter { $0.subSport == "open_water_swim" }
        let medSwimHr = median(baySwims.compactMap { $0.avgHrBpm.finiteOrNil }) ?? Double(p.swimHrEndBpm + 6)
        let napCount = worn.filter(\.hasNap).count

        return [
            EnduranceFingerprintItem(
                id: "floor_bpm",
                title: "UNDER-50 RESTING ENGINE",
                yourValue: String(format: "%.1f bpm", medFloor),
                typicalNorm: "55–68 bpm",
                yourFillFraction: 0.90,
                normFillFraction: 0.45,
                tone: .mint,
                explanation: String(format: "Your heart drops below 50 bpm on %.0f%% of nights—the signature of a strong endurance engine that rests super deep. Because your normal is that low, even a 53 bpm night means your body is quietly fighting fatigue or stress.", below50Pct)
            ),
            EnduranceFingerprintItem(
                id: "hrv_reserve",
                title: "HIGH RECOVERY RESERVE",
                yourValue: String(format: "%.0f ms", medHrv),
                typicalNorm: "35–65 ms",
                yourFillFraction: 0.94,
                normFillFraction: 0.50,
                tone: .mint,
                explanation: String(format: "Your normal HRV sits around %.0f ms, so even during a real crash it can still look decent on paper. Watching drops from YOUR own baseline—and catching when day-to-day HRV freezes—spots crashes days early.", medHrv)
            ),
            EnduranceFingerprintItem(
                id: "naps_and_monday",
                title: "NIGHT-OWL RECOVERY & NAPS",
                yourValue: "\(napCount) naps · Mon peak",
                typicalNorm: "Monday blues",
                yourFillFraction: 0.80,
                normFillFraction: 0.36,
                tone: .amber,
                explanation: "Weekend catch-up aligns with your late clock to make Monday your freshest morning of the week—and your morning rescue naps restore your nervous system just as effectively as nighttime sleep."
            ),
            EnduranceFingerprintItem(
                id: "bay_dive",
                title: "COLD BAY DIVE REFLEX",
                yourValue: String(format: "%.0f bpm swim", medSwimHr),
                typicalNorm: "173 bpm run",
                yourFillFraction: 0.86,
                normFillFraction: 0.42,
                tone: .bayCyan,
                explanation: "Cold 60°F San Francisco Bay water triggers a natural dive reflex that slows your heart—on nearly half of your swims, your heart rate actually drops during the first 3 minutes while swimming."
            ),
        ]
    }

    // MARK: - 4. 03 RHYTHM · Clear Purpose Framing & Clock Coaching

    public static func buildRhythmCoaching(
        rows: [ActogramDayRow],
        snapshot: DailyStateSnapshot?
    ) -> RhythmCoachingBrief {
        let validPdlmo = rows.compactMap { $0.pdlmoHr.finiteOrNil }
        let latestPdlmo = snapshot?.pdlmoHr.finiteOrNil ?? validPdlmo.last ?? 24.0
        let earlierPdlmo = validPdlmo.first ?? latestPdlmo
        let latestClock = WatchClock.format12HourClock(latestPdlmo)
        let shiftMin = (earlierPdlmo - latestPdlmo) * 60.0

        let gapMin = max(0, Int(((latestPdlmo - 22.0) * 60.0).rounded()))
        let lastOnset = rows.last?.sleepOnsetLocalHr.finiteOrNil ?? snapshot?.mainStartUtcEpoch.map {
            let localSec = $0 + Int64((snapshot?.tzOffsetMin ?? -480) * 60)
            var sod = Int(localSec % 86400); if sod < 0 { sod += 86400 }
            let h = Double(sod) / 3600.0
            return h < 12.0 ? h + 24.0 : h
        }

        let hasRecentBaySwim = rows.suffix(7).contains { !$0.morningBaySwims.isEmpty }
        let estimate = KronauerCircadianEngine.estimateDaysToMidnightShift(
            currentPdlmoHr: latestPdlmo,
            targetPdlmoHr: 22.0,
            hasBaySwims: hasRecentBaySwim,
            dimEvenings: true
        )

        let isVeryLate = (lastOnset ?? latestPdlmo + 2.0) >= 27.0 || latestPdlmo >= 25.2
        let headline = "Your sleep-window map—why mornings feel groggy and what moves you toward 12–8 AM."
        let subheadline: String

        if gapMin <= 20 {
            subheadline = "Your body clock is right on target (\(latestClock)). Hold dim evenings and morning light to lock in effortless 12–8 AM sleep."
        } else if isVeryLate {
            let stepWake = WatchClock.format12HourClock(min(34.0, (lastOnset ?? 27.5) + 6.5))
            let stepDim = WatchClock.format12HourClock(max(22.0, latestPdlmo - 1.5))
            subheadline = "Body clock is at \(latestClock). Don't force midnight tonight—get outdoor light on waking (~\(stepWake)) and dim screens by \(stepDim), stepping 45 min earlier every 2 days."
        } else {
            if let days = estimate.estimatedDays {
                let swimBonus = hasRecentBaySwim ? " + morning Bay swims" : ""
                subheadline = "Body clock is at \(latestClock) (\(gapMin)m past 10 PM target). Dimming screens after 10 PM\(swimBonus) shifts you toward 12–8 AM in ~\(days) days."
            } else {
                subheadline = "Body clock is at \(latestClock). Pair dim 10 PM lighting with 30–45 min of morning outdoor light to pull bedtime steadily earlier."
            }
        }

        let p = PersonalProfileStore.current
        let laws: [RhythmClockLaw] = [
            RhythmClockLaw(
                id: "evening_light",
                headline: "DIM EVENINGS FIRST",
                statPill: "-\(p.eveningLightCancelPct)% LOST",
                tone: .coral,
                body: "Bright rooms and screens at night wipe out \(p.eveningLightCancelPct)% of your morning sunlight progress."
            ),
            RhythmClockLaw(
                id: "weekend_snapback",
                headline: "WATCH WEEKEND DRIFT",
                statPill: "+50M SNAPBACK",
                tone: .amber,
                body: "Staying up 2h late Fri–Sat drags your body clock back ~50 min every weekend—cap drift under 45 min."
            ),
            RhythmClockLaw(
                id: "bay_swim_anchor",
                headline: "MORNING BAY SWIMS",
                statPill: "-\(p.swimClockAdvanceMidMin)M EARLIER",
                tone: .bayCyan,
                body: "Morning outdoor Bay swims are your strongest anchor—3 swims/wk with dim evenings hits 12–8 AM in ~7 days."
            ),
        ]

        let last7 = Array(rows.suffix(7))
        let remVals = last7.compactMap { $0.lateC3C5RemMin.finiteOrNil }
        let deepVals = last7.compactMap { $0.deepMin.finiteOrNil }
        let remAvg = mean(remVals) ?? 0.0
        let deepAvg = mean(deepVals) ?? 45.0
        let denom = max(1.0, deepAvg + remAvg)
        let deepPct = 100.0 * deepAvg / denom
        let remPct = 100.0 - deepPct

        let onsets7 = last7.compactMap { $0.sleepOnsetLocalHr.finiteOrNil }
        let avgOnset = mean(onsets7) ?? 25.5
        let spreadMin = ((onsets7.max() ?? avgOnset) - (onsets7.min() ?? avgOnset)) * 60.0

        return RhythmCoachingBrief(
            headline: headline,
            subheadline: subheadline,
            latestClockLabel: latestClock,
            targetGapMinutes: gapMin,
            isStepDownNeeded: isVeryLate,
            clockLaws: laws,
            dimLightOnTrack: avgOnset <= 25.0 || shiftMin >= 5.0,
            morningLightOnTrack: hasRecentBaySwim || (last7.compactMap(\.sleepOffsetLocalHr).last ?? 33.5) <= 32.75,
            weekendCapOnTrack: spreadMin <= 90.0,
            rem7dAvgMin: remAvg,
            deepSharePct: deepPct,
            remSharePct: remPct
        )
    }

    // MARK: - 5. 04 TRAINING · Single-Activity Sports Medicine Coach Brief

    public static func buildWorkoutBrief(
        summary: WorkoutSummaryRow,
        priorNight: PriorNightSleepJoin?,
        drift: CardiacDriftCurveResult?,
        biomech: RunningBiomechanicsResult?,
        baySwim: BaySwimMetricsResult?,
        cyclingRecovery: CyclingRecoveryResult?
    ) -> WorkoutPhysiologyBrief {
        let p = PersonalProfileStore.current
        let sub = SportSubType(rawValue: summary.subSport) ?? .other
        let sleepIn = ActivityAnalyticsEngine.makePriorNightSleepBridgeSentence(
            subSport: sub,
            priorNnHrBpm: priorNight?.nnHrBpm,
            priorAntiphaseR: priorNight?.hrHrvAntiphaseR,
            priorLemursNadirPct: priorNight?.lemursNadirBinPct,
            priorHrvZscore28d: priorNight?.hrvZscore28d,
            priorIsPostReturn: priorNight?.isPostReturnWindow ?? false
        )

        let trimp = summary.trimpExp.finiteOrNil ?? 0.0
        let tonightOut: String
        switch sub {
        case .roadRun, .trailRun:
            tonightOut = trimp >= 120
                ? String(format: "Tonight's sleep: a hard %.0f-load run dips recovery slightly tonight, then your fast rebound usually bounces you back even calmer tomorrow night.", trimp)
                : "Tonight's sleep: your 30–40 min road runs clear fast—expect a brief dip tonight followed by deeper, calmer sleep tomorrow night."
        case .openWaterSwim:
            let isMorning = (summary.localStartHr.finiteOrNil ?? 9.0) < 12.0
            tonightOut = isMorning
                ? "Tonight's sleep: zero overnight heart-rate tax—and getting morning light on the Bay pulls your body clock ~\(p.swimClockAdvanceMidMin) min earlier."
                : "Tonight's sleep: cold Bay swims leave your overnight heart rate untouched—great aerobic work with zero sleep hangover."
        case .roadCycling:
            if trimp >= 200 {
                tonightOut = String(format: "Tonight's sleep: %.0f load crosses your 200-load redline—100%% of rides this big keep your sleeping heart rate above 50 bpm for 2–3 nights. Protect calm wind-downs.", trimp)
            } else if trimp >= 140 {
                tonightOut = String(format: "Tonight's sleep: %.0f load enters your 2-night hangover zone—long rides take 48 hours to fully clear from your sleep.", trimp)
            } else {
                tonightOut = String(format: "Tonight's sleep: %.0f load stayed safely under your 140-load threshold—no multi-night sleep hangover expected.", trimp)
            }
        case .trackRun:
            tonightOut = "Tonight's sleep: fast track sessions feel sharp on the legs, yet leave your overnight heart rate flat—minimal sleep cost."
        default:
            tonightOut = String(format: "Tonight's sleep: %.0f session load—keep pre-bed stress under 30 tonight to absorb it cleanly.", trimp)
        }

        var items: [WorkoutBreakdownItem] = []
        let sportHeadline: String

        switch sub {
        case .roadRun, .trailRun:
            sportHeadline = "COACH BREAKDOWN · STRIDE & EFFORT"
            let gct = (biomech?.gctMeanMs ?? summary.gctMeanMs ?? summary.avgStanceTimeMs).finiteOrNil
            let cad = (biomech?.cadenceSpmMean ?? summary.cadenceSpmMean ?? summary.avgCadence.map { $0 < 120 ? $0 * 2 : $0 }).finiteOrNil
            let bounce = (biomech?.kVertMorinMeanS2 ?? summary.kVertMorinMean).finiteOrNil
            let q4 = (drift?.aerobicDecouplingPct ?? summary.aerobicDecouplingPct).finiteOrNil
            let z45 = summary.z4Z5Pct.finiteOrNil ?? {
                let t = (summary.z1Z2Sec ?? 0) + (summary.z3Sec ?? 0) + (summary.z4Z5Sec ?? 0)
                return t > 0 ? 100.0 * (summary.z4Z5Sec ?? 0) / t : nil
            }()

            if let z = z45 {
                let tone: LensAccentTone = z >= 55 ? .coral : .mint
                items.append(WorkoutBreakdownItem(
                    label: "ALL-OUT EFFORT (Z4–Z5)",
                    value: String(format: "%.0f%%", z),
                    detail: z >= 55
                        ? "You ran most of this near top gear (just like \(p.runHardPctLabel)% of your road runs). Mixing in one genuinely easy run each week builds faster pace for less effort."
                        : "A rare, relaxed aerobic run—awesome balance against your usual all-out road pace.",
                    tone: tone
                ))
            }
            if let g = gct {
                items.append(WorkoutBreakdownItem(
                    label: "GROUND TIME",
                    value: String(format: "%.0f ms", g),
                    detail: "How long your foot sticks to the road each stride. Shorter means quicker, lighter running—you've shaved ~\(p.runGroundTimeDropMs) ms off over the past year.",
                    tone: g <= 278 ? .mint : .amber
                ))
            }
            if let b = bounce {
                let pctVsBaseline = ((b - p.runBounceBaseline) / p.runBounceBaseline) * 100.0
                let bounceDetail = pctVsBaseline >= 0
                    ? String(format: "%+.0f%% springier than your baseline—your legs are acting more like springs and less like heavy bricks, which means faster pace for the same effort.", pctVsBaseline)
                    : String(format: "%+.0f%% softer bounce than usual—your legs felt slightly heavier off the ground today.", pctVsBaseline)
                items.append(WorkoutBreakdownItem(
                    label: "LEG BOUNCE",
                    value: String(format: "%+.0f%% vs norm", pctVsBaseline),
                    detail: bounceDetail,
                    tone: pctVsBaseline >= 0 ? .mint : .amber
                ))
            }
            if let c = cad {
                let trackCad = p.runTrackCadenceSpm
                let trackInt = Int(trackCad.rounded())
                let gap = trackCad - c
                items.append(WorkoutBreakdownItem(
                    label: "CADENCE",
                    value: String(format: "%.0f spm", c),
                    detail: gap > 3
                        ? String(format: "Steps per minute—about %.0f slower than your snappy %d spm track rhythm. Carrying even half that quickness onto the road gives you free speed and softer landings.", gap, trackInt)
                        : "Snappy step rate right alongside your crisp \(trackInt) spm track rhythm—light, efficient turnover.",
                    tone: gap <= 4 ? .mint : .amber
                ))
            }
            if let d = q4 {
                items.append(WorkoutBreakdownItem(
                    label: "FINAL-QUARTER DRIFT",
                    value: String(format: "%+.1f%%", d),
                    detail: d > 5.0
                        ? "Your heart had to work noticeably harder to hold the same pace over the final quarter—classic sign of late-run fatigue."
                        : "Your heart stayed rock-steady right through the final miles—zero late-run fade today.",
                    tone: d > 5.0 ? .coral : .mint
                ))
            }

        case .openWaterSwim:
            sportHeadline = "COACH BREAKDOWN · BAY SWIM"
            let dive = (baySwim?.hrDelta0To30sTo120To180sBpm ?? summary.hrDeltaFirst180sBpm).finiteOrNil
            let dpsYd = (baySwim?.dpsMPerCycle ?? summary.swimDpsMPerCycle).finiteOrNil.map { $0 * 1.0936133 }
            let tempF = (baySwim?.waterTempAvgC ?? summary.swimWaterTempC ?? summary.avgTempC).finiteOrNil.map { $0 * 9.0 / 5.0 + 32.0 }
            let durMin = summary.durationSec / 60.0
            let isMorning = (summary.localStartHr.finiteOrNil ?? 9.0) < 12.0

            if let dv = dive {
                items.append(WorkoutBreakdownItem(
                    label: "COLD DIVE REFLEX (0–3M)",
                    value: String(format: "%+.0f bpm", dv),
                    detail: dv < 0
                        ? "Your heart rate actually dropped in the first 3 minutes—totally normal and awesome! Cold Bay water on your face flips on your body's natural dive reflex."
                        : "Brief cold-water bump on entry before horizontal swimming settled your heart right back into an easy cruise.",
                    tone: dv < 0 ? .bayCyan : .mint
                ))
            }
            if let dps = dpsYd {
                items.append(WorkoutBreakdownItem(
                    label: "STROKE GLIDE",
                    value: String(format: "%.2f yd/cycle", dps),
                    detail: "How far each stroke cycle carries you through the water—stays remarkably smooth even in chilly winter swells.",
                    tone: .bayCyan
                ))
            }
            items.append(WorkoutBreakdownItem(
                label: "COLD-WATER STAYING POWER",
                value: String(format: "%.0f min%@", durMin, tempF.map { String(format: " @ %.1f°F", $0) } ?? ""),
                detail: "You've built from \(p.swimDurStartMin)-minute dips up to \(p.swimDurEndMin)-minute cold Bay swims across the year while getting faster per heartbeat.",
                tone: .mint
            ))
            items.append(WorkoutBreakdownItem(
                label: "SLEEP-CLOCK CREDIT",
                value: isMorning ? "-\(p.swimClockAdvanceMinRange) min" : "Neutral timing",
                detail: isMorning
                    ? "Bright morning outdoor light over the Bay is your #1 natural lever for pulling bedtime earlier."
                    : "Afternoon swims build calm aerobic fitness with zero sleep disruption.",
                tone: isMorning ? .mint : .deepBlue
            ))

        case .roadCycling:
            sportHeadline = "COACH BREAKDOWN · CLIMBS & SLEEP COST"
            let ascentFt = (summary.totalAscentM.finiteOrNil ?? 0) * 3.28084
            let band = TrimRedlineBand.classify(trimp: trimp)
            let bandTxt = band == .redlineGe200 ? "200+ Redline (3-night tail)" : (band == .caution140To199 ? "140–199 (2-night tail)" : "Under 140 Safe")
            let bandTone: LensAccentTone = band == .redlineGe200 ? .coral : (band == .caution140To199 ? .amber : .mint)

            items.append(WorkoutBreakdownItem(
                label: "SLEEP HANGOVER ZONE",
                value: String(format: "%.0f · %@", trimp, bandTxt),
                detail: "Big climbs aren't bad for you—they just pack 2–3× the total work of a 32-minute run, which is why \(p.cyclingOver50Pct)% of rides push your sleeping heart rate above 50 bpm.",
                tone: bandTone
            ))
            items.append(WorkoutBreakdownItem(
                label: "CLIMBING WORK",
                value: String(format: "+%.0f ft climbed", ascentFt),
                detail: "Because \(p.cyclingRegionShort) rides climb out and coast downhill back, raw late-ride HR drops look deceptively easy—judge your progress by climbing heart rate instead.",
                tone: .amber
            ))
            if let hr = summary.avgHrBpm.finiteOrNil {
                let vsStart = hr - p.cyclingHrBaselineBpm
                items.append(WorkoutBreakdownItem(
                    label: "CLIMBING ENGINE",
                    value: String(format: "%.0f bpm (%+.0f vs start)", hr, vsStart),
                    detail: "Your heart rate on steep \(p.cyclingHillsName.lowercased()) dropped ~\(p.cyclingClimbHrDropBpm) bpm across the year while your climbing speed got faster every single quarter.",
                    tone: vsStart <= 0 ? .mint : .amber
                ))
            }
            if let rec = cyclingRecovery {
                let recStr = rec.isRecoveryActive ? String(format: "%.0fh left of %dh tail", ceil(rec.remainingHr), rec.recoveryWindowHr) : (rec.recoveryWindowHr > 0 ? "\(rec.recoveryWindowHr)h tail cleared" : "Clean overnight recovery")
                items.append(WorkoutBreakdownItem(
                    label: "RECOVERY RUNWAY",
                    value: recStr,
                    detail: "Keep follow-up rides under 130 load until your sleeping heart rate drops back below 50 bpm.",
                    tone: rec.isRecoveryActive ? .amber : .mint
                ))
            }

        case .trackRun:
            sportHeadline = "COACH BREAKDOWN · LEG-FATIGUE DETECTOR"
            let gDrift = (biomech?.gctDriftPct ?? summary.gctDriftPct ?? summary.stanceTimeDriftPct).finiteOrNil
            let kDrift = (biomech?.kVertMorinDriftPct ?? summary.kVertMorinDriftPct).finiteOrNil
            let nadir = priorNight?.lemursNadirBinPct.finiteOrNil
            let debt = priorNight?.sleepDebt3dMin.finiteOrNil

            if let gd = gDrift {
                items.append(WorkoutBreakdownItem(
                    label: "LATE-REP STRIDE FADE",
                    value: String(format: "%+.1f%% ground time", gd),
                    detail: gd > 8.0
                        ? "Your feet stayed glued to the track noticeably longer on the closing reps—classic tired-leg fade (when fresh, this stays around +5%)."
                        : "Light, snappy feet right through the final reps—your legs were genuinely fresh today.",
                    tone: gd > 8.0 ? .coral : .mint
                ))
            }
            if let kd = kDrift {
                items.append(WorkoutBreakdownItem(
                    label: "LEG SPRING DROP",
                    value: String(format: "%+.1f%%", kd),
                    detail: "Fast track reps reveal leg fatigue that slower road runs hide—watching how much bounce you keep on the last rep tells the real story.",
                    tone: kd < -10 ? .coral : .mint
                ))
            }
            if let nd = nadir {
                items.append(WorkoutBreakdownItem(
                    label: "PRIOR-NIGHT HR BOTTOM",
                    value: String(format: "%.0f%% through sleep", nd),
                    detail: nd > 80
                        ? "Your heart didn't bottom out until right before waking—on mornings like that, track stride fade quadruples (+20% vs +5%)."
                        : "Your heart cooled down early enough last night to give your legs real pop today.",
                    tone: nd > 80 ? .amber : .mint
                ))
            }
            if let db = debt {
                items.append(WorkoutBreakdownItem(
                    label: "3-DAY SLEEP DEBT",
                    value: String(format: "%.0f min", max(0, db)),
                    detail: db >= 250
                        ? "Past your 250-minute sleep-debt line—stacked short nights show up directly in heavy late track reps."
                        : "Manageable sleep balance coming into speed work.",
                    tone: db >= 250 ? .amber : .mint
                ))
            }

        default:
            sportHeadline = "COACH BREAKDOWN"
            items.append(WorkoutBreakdownItem(
                label: "SESSION LOAD",
                value: String(format: "%.0f load", trimp),
                detail: "Adds steady variety to your multi-sport week without overloading recovery.",
                tone: .mint
            ))
        }

        return WorkoutPhysiologyBrief(
            sleepInSessionSentence: sleepIn,
            tonightSleepSentence: tonightOut,
            sportHeadline: sportHeadline,
            items: items
        )
    }

    // MARK: - 6. 04 TRAINING · TRENDS Archive Series Miners

    public static func mineBikeCliffPoints(
        workouts: [WorkoutSummaryRow],
        allNights: [DailyNightRow]
    ) -> [BikeCliffPoint] {
        let nightByDate = Dictionary(uniqueKeysWithValues: allNights.map { ($0.bioDate, $0) })
        let sortedDates = allNights.map(\.bioDate).sorted()
        let nextDateMap: [String: String] = {
            var map: [String: String] = [:]
            for i in 0..<(max(0, sortedDates.count - 1)) {
                map[sortedDates[i]] = sortedDates[i + 1]
            }
            return map
        }()

        return workouts
            .filter { $0.subSport == "road_cycling" }
            .sorted { $0.localDate < $1.localDate }
            .compactMap { w in
                guard let tr = w.trimpExp.finiteOrNil else { return nil }
                let targetBio = w.targetSleepBioDate ?? nextDateMap[w.localDate]
                let night = targetBio.flatMap { nightByDate[$0] } ?? nightByDate[w.localDate]
                let floor = night?.nnHrBpm.finiteOrNil
                return BikeCliffPoint(
                    workoutId: w.workoutId,
                    localDate: w.localDate,
                    trimp: tr,
                    nextNightFloorBpm: floor,
                    breached50Bpm: (floor ?? (tr >= 160 ? 51.0 : 48.0)) >= 50.0
                )
            }
    }

    public static func mineTrackCanaryPoints(
        workouts: [WorkoutSummaryRow],
        allNights: [DailyNightRow]
    ) -> [TrackCanaryPoint] {
        let nightByDate = Dictionary(uniqueKeysWithValues: allNights.map { ($0.bioDate, $0) })
        return workouts
            .filter { $0.subSport == "track_run" }
            .sorted { $0.localDate < $1.localDate }
            .compactMap { w in
                guard let drift = (w.gctDriftPct ?? w.stanceTimeDriftPct).finiteOrNil else { return nil }
                let prior = nightByDate[w.localDate]
                return TrackCanaryPoint(
                    workoutId: w.workoutId,
                    localDate: w.localDate,
                    priorNadirPct: prior?.lemursNadirBinPct.finiteOrNil,
                    priorHrvZ: prior?.hrvZscore28d.finiteOrNil,
                    gctDriftPct: drift,
                    gctMeanMs: (w.gctMeanMs ?? w.avgStanceTimeMs).finiteOrNil
                )
            }
    }

    // MARK: - 7. 3D Topo Route Callout Classifier

    public struct TopoCalloutDescriptor: Sendable, Equatable {
        public let primaryLabel: String
        public let secondaryLabel: String?
        public let isBayWater: Bool

        public init(primaryLabel: String, secondaryLabel: String? = nil, isBayWater: Bool = false) {
            self.primaryLabel = primaryLabel
            self.secondaryLabel = secondaryLabel
            self.isBayWater = isBayWater
        }
    }

    public static func classifyTopoCallout(
        subSport: String,
        waterTempC: Double?,
        minAltM: Double?,
        maxAltM: Double?,
        trackRepCount: Int = 0
    ) -> TopoCalloutDescriptor {
        if subSport == "open_water_swim" {
            if let c = waterTempC.finiteOrNil {
                let f = c * 9.0 / 5.0 + 32.0
                return TopoCalloutDescriptor(
                    primaryLabel: String(format: "%.1f°F BAY WATER", f),
                    secondaryLabel: nil,
                    isBayWater: true
                )
            }
            return TopoCalloutDescriptor(primaryLabel: "SF BAY SWIM", secondaryLabel: nil, isBayWater: true)
        }

        if subSport == "track_run" {
            let label = trackRepCount > 0 ? "400M TRACK · \(trackRepCount) REPS" : "400M TRACK"
            return TopoCalloutDescriptor(primaryLabel: label, secondaryLabel: nil, isBayWater: false)
        }

        if let lo = minAltM.finiteOrNil, let hi = maxAltM.finiteOrNil, (hi - lo) >= 2.0 {
            let netGainFt = max(0, Int(((hi - lo) * 3.280839895013123).rounded()))
            return TopoCalloutDescriptor(
                primaryLabel: "▲ +\(netGainFt) FT",
                secondaryLabel: "▼ BASE 0 FT",
                isBayWater: false
            )
        }

        return TopoCalloutDescriptor(primaryLabel: "FLAT ROUTE", secondaryLabel: nil, isBayWater: false)
    }

    // MARK: - Internal Helpers

    private static func mean(_ vals: [Double]) -> Double? {
        let f = vals.filter(\.isFinite)
        guard !f.isEmpty else { return nil }
        return f.reduce(0, +) / Double(f.count)
    }

    private static func median(_ vals: [Double]) -> Double? {
        let f = vals.filter(\.isFinite).sorted()
        guard !f.isEmpty else { return nil }
        let m = f.count / 2
        return f.count % 2 == 1 ? f[m] : 0.5 * (f[m - 1] + f[m])
    }

    private static func isoWeekday(_ isoDate: String) -> Int? {
        let parts = isoDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = parts[0]; comps.month = parts[1]; comps.day = parts[2]
        guard let dt = cal.date(from: comps) else { return nil }
        return cal.component(.weekday, from: dt)
    }
}
