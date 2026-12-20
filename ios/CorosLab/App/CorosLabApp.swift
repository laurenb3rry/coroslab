import BackgroundTasks
import CorosLabCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

#if canImport(UIKit)
public final class CorosLabAppDelegate: NSObject, UIApplicationDelegate {
    public func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Immediately boot the store and register HealthKit HKObserverQuery listeners on launch,
        // including headless background wakes triggered when COROS writes sleep or workouts to Apple Health.
        Task { @MainActor in
            await AppStore.shared.bootIfNeeded()
        }
        return true
    }
}
#endif

@main
public struct CorosLabApp: App {
    #if canImport(UIKit)
    @UIApplicationDelegateAdaptor(CorosLabAppDelegate.self) private var appDelegate
    #endif
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = AppStore.shared

    public init() {
        PersonalProfileStore.loadFromBundle(.main)
        ExpertWeightsStore.loadAtLaunch()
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
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task { await store.handleAppDidBecomeActive() }
            }
        }
        .backgroundTask(.appRefresh(SyncCoordinator.bgAppRefreshTaskIdentifier)) {
            _ = await store.runBackgroundRefresh()
        }
    }
}
