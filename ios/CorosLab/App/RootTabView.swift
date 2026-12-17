import CorosLabCore
import SwiftUI

public struct RootTabView: View {
    @Bindable var store: AppStore

    public init(store: AppStore) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            CorosColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Group {
                    if store.isLoading && store.currentSnapshot == nil {
                        bootLoadingView
                    } else if let err = store.bootError, store.currentSnapshot == nil {
                        bootErrorView(err)
                    } else {
                        ZStack {
                            // Keep TrainingTabView (and its warm SF MKMapView) mounted once booted so switching tabs is 0ms instant
                            TrainingTabView(store: store)
                                .opacity(store.selectedTab == .training ? 1 : 0)
                                .allowsHitTesting(store.selectedTab == .training)
                                .accessibilityHidden(store.selectedTab != .training)

                            switch store.selectedTab {
                            case .state:
                                StateTabView(store: store)
                            case .web:
                                CausalWebView(store: store)
                            case .rhythm:
                                RhythmActogramView(store: store)
                            case .training:
                                EmptyView()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomNavigationRail
            }
        }
        .sheet(isPresented: $store.isSyncSettingsPresented) {
            SyncSettingsSheet(store: store)
                .presentationBackground(CorosColors.background)
        }
    }

    // MARK: - Monochrome 4-Tab Bottom Rail

    private var bottomNavigationRail: some View {
        VStack(spacing: 0) {
            HairlineDivider()

            HStack(spacing: 0) {
                tabButton(tab: .state, symbol: "scope", accessibilityId: "tab_state", label: "State")
                tabButton(
                    tab: .web,
                    symbol: "point.3.connected.trianglepath.dotted",
                    accessibilityId: "tab_web",
                    label: "Web"
                )
                tabButton(tab: .rhythm, symbol: "circle.grid.3x3", accessibilityId: "tab_rhythm", label: "Rhythm")
                tabButton(tab: .training, symbol: "map", accessibilityId: "tab_training", label: "Training")
            }
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(CorosColors.background)
        }
    }

    private func tabButton(
        tab: CorosMainTab,
        symbol: String,
        accessibilityId: String,
        label: String
    ) -> some View {
        let isSelected = (store.selectedTab == tab)
        return Button {
            store.selectedTab = tab
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: isSelected ? .regular : .light))
                .foregroundStyle(isSelected ? CorosColors.primaryText : CorosColors.mutedLabel)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(accessibilityId)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    // MARK: - Minimal OLED Boot States

    private var bootLoadingView: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(CorosColors.mint)
            Text("LOADING SEED ARCHIVE")
                .font(CorosFonts.microLabel)
                .tracking(1.4)
                .foregroundStyle(CorosColors.mutedLabel)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CorosColors.background)
    }

    private func bootErrorView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Text("ARCHIVE INITIALIZATION ERROR")
                .font(CorosFonts.microLabel)
                .tracking(1.4)
                .foregroundStyle(CorosColors.coral)
            Text(message)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CorosColors.background)
    }
}
