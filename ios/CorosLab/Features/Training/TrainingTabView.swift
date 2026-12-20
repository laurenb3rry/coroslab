import SwiftUI
import CorosLabCore

// MARK: - TrainingTabView (04 TRAINING Root)

/// Root container for Tab `04 TRAINING`: switches between `ATLAS` (04a) and `TRENDS` (04b),
/// and pushes full-screen into `WorkoutDetailView` (04c) on pure OLED `#000000` with
/// custom `< 04 TRAINING` header (zero iOS default gray navigation bar).
public struct TrainingTabView: View {
    public let store: any TrainingDataProviding

    public init(store: any TrainingDataProviding) {
        self.store = store
    }

    public var body: some View {
        let showingDetail = (store.selectedWorkoutId != nil)
        let showingAtlas = (!showingDetail && store.trainingSubTab == .atlas)

        ZStack {
            CorosColors.background.ignoresSafeArea()

            // Keep Atlas & MKMapView mounted beneath Trends / Detail so returning is 0ms instant
            VStack(spacing: 0) {
                InstrumentHeaderBar(
                    indexLabel: "04",
                    title: "TRAINING",
                    rightItems: [
                        (id: TrainingSubTab.atlas.rawValue, title: "ATLAS"),
                        (id: TrainingSubTab.trends.rawValue, title: "TRENDS"),
                    ],
                    selectedRightId: store.trainingSubTab.rawValue,
                    onSelectRight: { id in
                        if let nextTab = TrainingSubTab(rawValue: id) {
                            store.trainingSubTab = nextTab
                        }
                    }
                )

                ZStack {
                    TrainingAtlasView(store: store)
                        .opacity(showingAtlas ? 1 : 0)
                        .allowsHitTesting(showingAtlas)
                        .accessibilityHidden(!showingAtlas)
                        .zIndex(1)

                    if store.trainingSubTab == .trends {
                        TrainingTrendsView(store: store)
                            .background(CorosColors.background)
                            .transition(.identity)
                            .zIndex(2)
                    }
                }
                .transaction { $0.animation = nil }
            }
            .opacity(showingDetail ? 0 : 1)
            .allowsHitTesting(!showingDetail)
            .accessibilityHidden(showingDetail)

            if let workoutId = store.selectedWorkoutId {
                WorkoutDetailFlowContainer(
                    workoutId: workoutId,
                    store: store,
                    onBack: {
                        store.selectedWorkoutId = nil
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.16), value: store.selectedWorkoutId)
    }
}
