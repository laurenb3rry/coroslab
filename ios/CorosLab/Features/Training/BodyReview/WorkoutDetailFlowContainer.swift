import CorosLabCore
import SwiftUI

// MARK: - Interactive Exclusion Rects Preference Key (Protects 3D Topo & 1-Hz Wave Scrubbing)

public struct InteractiveExclusionRectsPreferenceKey: PreferenceKey {
    public static let defaultValue: [CGRect] = []

    public static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) {
        value.append(contentsOf: nextValue())
    }
}

public extension View {
    /// Marks this view's frame inside `"WorkoutFlowSpace"` as excluded from horizontal Body Review paging swipes.
    func workoutFlowSwipeExcluded() -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: InteractiveExclusionRectsPreferenceKey.self,
                    value: [proxy.frame(in: .named(WorkoutDetailFlowContainer.coordinateSpaceName))]
                )
            }
        )
    }
}

// MARK: - WorkoutFlowPage State Machine (Architecture Contract Section 4.1)

public enum WorkoutFlowPage: Int, Sendable, Equatable {
    case workoutDetail = 0
    case frontBody = 1
    case backBody = 2
    case summary = 3
}

// MARK: - WorkoutDetailFlowContainer (Exclusion-Rect Directional Pager)

public struct WorkoutDetailFlowContainer: View {
    public static let coordinateSpaceName = "WorkoutFlowSpace"

    private enum DragAxisLock {
        case undecided
        case horizontal
        case vertical
        case ignored
    }

    public let workoutId: String
    public let store: any TrainingDataProviding
    public let onBack: () -> Void

    @State private var currentPage: WorkoutFlowPage = .workoutDetail
    @State private var exclusionRects: [CGRect] = []
    @State private var axisLock: DragAxisLock = .undecided
    @State private var dragOffsetX: CGFloat = 0

    // Loaded workout telemetry & stop microstructure surfaced from Page 0 for commit
    @State private var loadedInspection: WorkoutInspectionRecord?
    @State private var loadedStopMicrostructure: RunningStopMicrostructureResult?

    // Body Review Draft & Saved State
    @State private var frontDraft: [String: Int] = [:]
    @State private var backDraft: [String: Int] = [:]
    @State private var savedReview: BodyReviewRecord?
    @State private var isDiagnosing: Bool = false
    @State private var isEditingReview: Bool = false
    @State private var reviewLookupCompleted: Bool = false

    public init(
        workoutId: String,
        store: any TrainingDataProviding,
        onBack: @escaping () -> Void
    ) {
        self.workoutId = workoutId
        self.store = store
        self.onBack = onBack
    }

    private var summaryRow: WorkoutSummaryRow? {
        loadedInspection?.summary ?? store.workouts.first(where: { $0.workoutId == workoutId })
    }

    private var isEligible: Bool {
        if savedReview != nil { return true }
        guard let row = summaryRow else { return false }
        return store.isWorkoutEligibleForBodyReview(row)
    }

    private var isCompleted: Bool {
        savedReview != nil
    }

    private var workoutTitle: String {
        guard let s = summaryRow else { return "WORKOUT" }
        if let loc = s.locationName, !loc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return loc
        }
        return SportSubType(rawValue: s.subSport)?.displayName ?? s.subSport
    }

    // MARK: - Exact State Machine Transitions (Section 4.1)

    private var nextForwardPage: WorkoutFlowPage? {
        guard isEligible else { return nil }
        switch currentPage {
        case .workoutDetail:
            return isCompleted ? .summary : .frontBody
        case .frontBody:
            return .backBody
        case .backBody:
            return .summary
        case .summary:
            return nil
        }
    }

    private var previousBackPage: WorkoutFlowPage? {
        guard isEligible else { return nil }
        switch currentPage {
        case .workoutDetail:
            return nil
        case .frontBody:
            return isEditingReview ? .summary : .workoutDetail
        case .backBody:
            return .frontBody
        case .summary:
            // Completed summary ALWAYS returns directly to Page 0 WorkoutDetailView!
            return .workoutDetail
        }
    }

    public var body: some View {
        Group {
            if isEligible {
                eligiblePagedFlow
            } else {
                WorkoutDetailView(
                    workoutId: workoutId,
                    store: store,
                    bodyReviewEligibility: .ineligible,
                    bodyReviewRecord: nil,
                    onOpenBodyReview: nil,
                    onInspectionPrepared: { rec, stops in
                        loadedInspection = rec
                        loadedStopMicrostructure = stops
                    },
                    onBack: onBack
                )
            }
        }
        .task(id: workoutId) {
            currentPage = .workoutDetail
            dragOffsetX = 0
            axisLock = .undecided
            isEditingReview = false
            isDiagnosing = false
            reviewLookupCompleted = false
            loadedInspection = nil
            loadedStopMicrostructure = nil

            let existing = await store.loadBodyReview(workoutId: workoutId)
            guard !Task.isCancelled else { return }
            savedReview = existing
            if let existing {
                frontDraft = Dictionary(uniqueKeysWithValues: existing.frontRegions.map { ($0.regionId, $0.severity) })
                backDraft = Dictionary(uniqueKeysWithValues: existing.backRegions.map { ($0.regionId, $0.severity) })
            } else {
                frontDraft = [:]
                backDraft = [:]
            }
            reviewLookupCompleted = true

            // Optional deterministic CLI launch hook for automated UI QA & visual verification
            if let requestedPage = store.initialBodyPage, isEligible {
                for spec in store.initialBodyPads {
                    let parts = spec.split(separator: ":")
                    let regionId = String(parts[0])
                    let sev = parts.count > 1 ? (Int(parts[1]) ?? 1) : 1
                    if regionId.hasPrefix("front_") {
                        frontDraft[regionId] = max(1, min(2, sev))
                    } else if regionId.hasPrefix("back_") {
                        backDraft[regionId] = max(1, min(2, sev))
                    }
                }
                switch requestedPage {
                case "front":
                    currentPage = .frontBody
                case "back":
                    currentPage = .backBody
                case "summary":
                    currentPage = .summary
                    if existing == nil || !store.initialBodyPads.isEmpty {
                        commitCurrentDraftAndDiagnose()
                    }
                default:
                    break
                }
            }
        }
    }

    // MARK: - Interactive Horizontal Slide Pager

    private var eligiblePagedFlow: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let incomingForward = (dragOffsetX < 0) ? nextForwardPage : nil
            let incomingBack = (dragOffsetX > 0) ? previousBackPage : nil

            ZStack {
                CorosColors.background.ignoresSafeArea()

                // Keep Page 0 mounted so returning from Summary -> WorkoutDetail is 0ms instant
                // and preserves scroll position + 1-Hz decoded telemetry.
                pageView(for: .workoutDetail)
                    .frame(width: width, height: geo.size.height)
                    .offset(x: xOffset(for: .workoutDetail, width: width, incomingForward: incomingForward, incomingBack: incomingBack))
                    .opacity(isPageVisible(.workoutDetail, incomingForward: incomingForward, incomingBack: incomingBack) ? 1 : 0)
                    .allowsHitTesting(currentPage == .workoutDetail && dragOffsetX == 0)
                    .accessibilityHidden(currentPage != .workoutDetail)
                    .zIndex(currentPage == .workoutDetail ? 2 : 1)

                if shouldRenderSecondaryPage(.frontBody, incomingForward: incomingForward, incomingBack: incomingBack) {
                    pageView(for: .frontBody)
                        .frame(width: width, height: geo.size.height)
                        .offset(x: xOffset(for: .frontBody, width: width, incomingForward: incomingForward, incomingBack: incomingBack))
                        .allowsHitTesting(currentPage == .frontBody && dragOffsetX == 0)
                        .zIndex(currentPage == .frontBody ? 2 : 3)
                }

                if shouldRenderSecondaryPage(.backBody, incomingForward: incomingForward, incomingBack: incomingBack) {
                    pageView(for: .backBody)
                        .frame(width: width, height: geo.size.height)
                        .offset(x: xOffset(for: .backBody, width: width, incomingForward: incomingForward, incomingBack: incomingBack))
                        .allowsHitTesting(currentPage == .backBody && dragOffsetX == 0)
                        .zIndex(currentPage == .backBody ? 2 : 3)
                }

                if shouldRenderSecondaryPage(.summary, incomingForward: incomingForward, incomingBack: incomingBack) {
                    pageView(for: .summary)
                        .frame(width: width, height: geo.size.height)
                        .offset(x: xOffset(for: .summary, width: width, incomingForward: incomingForward, incomingBack: incomingBack))
                        .allowsHitTesting(currentPage == .summary && dragOffsetX == 0)
                        .zIndex(currentPage == .summary ? 2 : 3)
                }
            }
            .clipped()
            .onPreferenceChange(InteractiveExclusionRectsPreferenceKey.self) { rects in
                exclusionRects = rects
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 18, coordinateSpace: .named(Self.coordinateSpaceName))
                    .onChanged { value in
                        handleDragChanged(value)
                    }
                    .onEnded { value in
                        handleDragEnded(value, width: width)
                    }
            )
            .coordinateSpace(name: Self.coordinateSpaceName)
        }
    }

    private func isPageVisible(
        _ page: WorkoutFlowPage,
        incomingForward: WorkoutFlowPage?,
        incomingBack: WorkoutFlowPage?
    ) -> Bool {
        currentPage == page || incomingForward == page || incomingBack == page
    }

    private func shouldRenderSecondaryPage(
        _ page: WorkoutFlowPage,
        incomingForward: WorkoutFlowPage?,
        incomingBack: WorkoutFlowPage?
    ) -> Bool {
        currentPage == page || incomingForward == page || incomingBack == page
    }

    private func xOffset(
        for page: WorkoutFlowPage,
        width: CGFloat,
        incomingForward: WorkoutFlowPage?,
        incomingBack: WorkoutFlowPage?
    ) -> CGFloat {
        if page == currentPage {
            return dragOffsetX
        }
        if page == incomingForward {
            return width + dragOffsetX
        }
        if page == incomingBack {
            return -width + dragOffsetX
        }
        return width * 2
    }

    // MARK: - Page Builders

    @ViewBuilder
    private func pageView(for page: WorkoutFlowPage) -> some View {
        switch page {
        case .workoutDetail:
            let badgeState: WorkoutBodyReviewBadgeState = {
                if !isEligible { return .ineligible }
                return isCompleted ? .completed : .pending
            }()
            WorkoutDetailView(
                workoutId: workoutId,
                store: store,
                bodyReviewEligibility: badgeState,
                bodyReviewRecord: savedReview,
                onOpenBodyReview: {
                    let target: WorkoutFlowPage = isCompleted ? .summary : .frontBody
                    transition(to: target, commitOnSummary: false)
                },
                onInspectionPrepared: { rec, stops in
                    loadedInspection = rec
                    loadedStopMicrostructure = stops
                },
                onBack: onBack
            )

        case .frontBody:
            BodyReviewSilhouettePage(
                side: .front,
                workoutTitle: workoutTitle,
                selections: frontDraft,
                otherSideCount: backDraft.count,
                onTogglePad: { pad in
                    togglePad(pad, in: &frontDraft)
                },
                onEscalatePad: { pad in
                    escalatePad(pad, in: &frontDraft)
                },
                onCycleChipSeverity: { regionId in
                    cycleSeverity(regionId: regionId, in: &frontDraft)
                },
                onRemoveSelection: { regionId in
                    frontDraft.removeValue(forKey: regionId)
                },
                onBack: {
                    let target: WorkoutFlowPage = isEditingReview ? .summary : .workoutDetail
                    isEditingReview = false
                    transition(to: target, commitOnSummary: false)
                },
                onForward: {
                    transition(to: .backBody, commitOnSummary: false)
                }
            )

        case .backBody:
            BodyReviewSilhouettePage(
                side: .back,
                workoutTitle: workoutTitle,
                selections: backDraft,
                otherSideCount: frontDraft.count,
                onTogglePad: { pad in
                    togglePad(pad, in: &backDraft)
                },
                onEscalatePad: { pad in
                    escalatePad(pad, in: &backDraft)
                },
                onCycleChipSeverity: { regionId in
                    cycleSeverity(regionId: regionId, in: &backDraft)
                },
                onRemoveSelection: { regionId in
                    backDraft.removeValue(forKey: regionId)
                },
                onBack: {
                    transition(to: .frontBody, commitOnSummary: false)
                },
                onForward: {
                    transition(to: .summary, commitOnSummary: true)
                }
            )

        case .summary:
            let frontList = savedReview?.frontRegions ?? buildSelections(from: frontDraft, side: .front)
            let backList = savedReview?.backRegions ?? buildSelections(from: backDraft, side: .back)
            BodyReviewSummaryPage(
                workoutTitle: workoutTitle,
                workoutDateIso: summaryRow?.localDate ?? "",
                frontSelections: isDiagnosing ? buildSelections(from: frontDraft, side: .front) : frontList,
                backSelections: isDiagnosing ? buildSelections(from: backDraft, side: .back) : backList,
                diagnosis: savedReview?.doctorDiagnosis,
                isDiagnosing: isDiagnosing,
                onBackToWorkout: {
                    transition(to: .workoutDetail, commitOnSummary: false)
                },
                onEditBodyMap: {
                    if let existing = savedReview {
                        frontDraft = Dictionary(uniqueKeysWithValues: existing.frontRegions.map { ($0.regionId, $0.severity) })
                        backDraft = Dictionary(uniqueKeysWithValues: existing.backRegions.map { ($0.regionId, $0.severity) })
                    }
                    isEditingReview = true
                    transition(to: .frontBody, commitOnSummary: false)
                }
            )
        }
    }

    // MARK: - Directional-Lock Gesture Handling

    private func handleDragChanged(_ value: DragGesture.Value) {
        let dx = value.translation.width
        let dy = value.translation.height

        if axisLock == .undecided {
            // Protect interactive 3D TopoPath, 1-Hz Wave chart, and horizontal chip ScrollViews on ALL pages
            if exclusionRects.contains(where: { $0.contains(value.startLocation) }) {
                axisLock = .ignored
                return
            }

            // Edge-pop defense-in-depth on Page 0
            if currentPage == .workoutDetail && value.startLocation.x < 20 && dx > 0 {
                axisLock = .ignored
                return
            }

            if abs(dy) >= abs(dx) * 0.75 && hypot(dx, dy) >= 10 {
                axisLock = .vertical
                return
            }

            if abs(dx) > abs(dy) * 1.5 && abs(dx) >= 12 {
                axisLock = .horizontal
            } else {
                return
            }
        }

        guard axisLock == .horizontal else { return }

        if dx < 0 {
            dragOffsetX = (nextForwardPage != nil) ? dx : dx * 0.16
        } else {
            dragOffsetX = (previousBackPage != nil) ? dx : dx * 0.16
        }
    }

    private func handleDragEnded(_ value: DragGesture.Value, width: CGFloat) {
        defer {
            axisLock = .undecided
        }

        guard axisLock == .horizontal else {
            if dragOffsetX != 0 {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
                    dragOffsetX = 0
                }
            }
            return
        }

        let dx = value.translation.width
        let predicted = value.predictedEndTranslation.width
        let commitDist = width * 0.22
        let commitPredicted = width * 0.36

        if dx < 0, let forward = nextForwardPage, (abs(dx) > commitDist || abs(predicted) > commitPredicted) {
            let shouldCommit = (currentPage == .backBody && forward == .summary)
            CorosHaptics.light()
            transition(to: forward, commitOnSummary: shouldCommit)
        } else if dx > 0, let back = previousBackPage, (abs(dx) > commitDist || abs(predicted) > commitPredicted) {
            if currentPage == .frontBody && back == .summary {
                isEditingReview = false
            }
            CorosHaptics.light()
            transition(to: back, commitOnSummary: false)
        } else {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                dragOffsetX = 0
            }
        }
    }

    private func transition(to target: WorkoutFlowPage, commitOnSummary: Bool) {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
            currentPage = target
            dragOffsetX = 0
        }

        if commitOnSummary && target == .summary {
            isEditingReview = false
            commitCurrentDraftAndDiagnose()
        }
    }

    // MARK: - Pad Editing Helpers

    private func togglePad(_ pad: BodyPadSpec, in dict: inout [String: Int]) {
        if dict[pad.regionId] != nil {
            dict.removeValue(forKey: pad.regionId)
        } else {
            dict[pad.regionId] = 1
        }
    }

    private func escalatePad(_ pad: BodyPadSpec, in dict: inout [String: Int]) {
        let current = dict[pad.regionId] ?? 0
        dict[pad.regionId] = (current >= 2) ? 1 : 2
    }

    private func cycleSeverity(regionId: String, in dict: inout [String: Int]) {
        guard let current = dict[regionId] else { return }
        dict[regionId] = (current >= 2) ? 1 : 2
    }

    private func buildSelections(from dict: [String: Int], side: BodySide) -> [BodyRegionSelection] {
        BodySilhouetteGeometry.pads(for: side).compactMap { pad in
            guard let sev = dict[pad.regionId], sev > 0 else { return nil }
            return BodyRegionSelection(
                regionId: pad.regionId,
                baseGroup: pad.baseGroup,
                side: pad.lateralSide,
                severity: sev
            )
        }
    }

    // MARK: - Commit, Persist & Compute Sports Doctor Diagnosis

    private func commitCurrentDraftAndDiagnose() {
        let frontSelections = buildSelections(from: frontDraft, side: .front)
        let backSelections = buildSelections(from: backDraft, side: .back)
        isDiagnosing = true

        Task {
            let startTime = ContinuousClock.now
            let inspection: WorkoutInspectionRecord?
            if let existing = loadedInspection {
                inspection = existing
            } else {
                inspection = await store.loadWorkoutInspection(workoutId: workoutId)
            }

            guard let record = inspection else {
                isDiagnosing = false
                return
            }

            let committed = await store.commitBodyReviewAndDiagnose(
                record: record,
                frontRegions: frontSelections,
                backRegions: backSelections,
                stopMicrostructure: loadedStopMicrostructure
            )

            // Smooth minimum 550ms perceptual spinner so OLED loading transition feels crisp, never flickery
            let elapsed = ContinuousClock.now - startTime
            let minDelay = Duration.milliseconds(550)
            if elapsed < minDelay {
                try? await Task.sleep(for: minDelay - elapsed)
            }

            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.28)) {
                savedReview = committed
                isDiagnosing = false
            }
            CorosHaptics.soft()
        }
    }
}

// MARK: - Page 0 Body Review Eligibility Indicator State

public enum WorkoutBodyReviewBadgeState: Sendable, Equatable {
    case ineligible
    case pending
    case completed
}
