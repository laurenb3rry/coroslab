import BackgroundTasks
import CorosLabCore
import SwiftUI

@main
public struct CorosLabApp: App {
    @State private var store = AppStore()

    public init() {
        PersonalProfileStore.loadFromBundle(.main)
    }

    public var body: some Scene {
        WindowGroup {
            RootTabView(store: store)
                .background(CorosColors.background)
                .preferredColorScheme(.dark)
                .task {
                    await store.bootIfNeeded()
                }
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
        }
        .backgroundTask(.appRefresh(SyncCoordinator.bgAppRefreshTaskIdentifier)) {
            _ = await store.runBackgroundRefresh()
        }
    }
}
