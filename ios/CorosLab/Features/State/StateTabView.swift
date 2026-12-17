import CorosLabCore
import SwiftUI

public struct StateTabView: View {
    @Bindable var store: AppStore

    public init(store: AppStore) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            InstrumentHeaderBar(
                indexLabel: "01",
                title: "STATE",
                rightItems: [
                    (id: StateSubTab.today.rawValue, title: "TODAY"),
                    (id: StateSubTab.trends.rawValue, title: "TRENDS"),
                ],
                selectedRightId: store.stateSubTab.rawValue,
                onSelectRight: { id in
                    if let next = StateSubTab(rawValue: id) {
                        store.stateSubTab = next
                    }
                },
                trailingAccessory: AnyView(syncHeaderButton)
            )

            switch store.stateSubTab {
            case .today:
                StateTodayView(store: store)
            case .trends:
                SleepTrendsView(store: store)
            }
        }
        .background(CorosColors.background)
    }

    private var syncHeaderButton: some View {
        Button {
            store.isSyncSettingsPresented = true
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13, weight: .light))
                    .foregroundStyle(CorosColors.mutedLabel)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())

                Circle()
                    .fill(syncIndicatorColor)
                    .frame(width: 4.5, height: 4.5)
                    .offset(x: 1, y: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("button_sync_settings")
        .accessibilityLabel("Sync and Data Sources")
    }

    private var syncIndicatorColor: Color {
        if store.isSyncing { return CorosColors.amber }
        switch store.oauthAuthState {
        case .authenticated: return CorosColors.mint
        case .reauthRequired: return CorosColors.coral
        case .signedOut: return CorosColors.dormant
        }
    }
}
