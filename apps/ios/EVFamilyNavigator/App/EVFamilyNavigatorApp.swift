import SwiftUI
import CarPlay

@main
struct EVFamilyNavigatorApp: App {
    @StateObject private var container = AppContainer()
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(container)
                .task { await container.bootstrap() }
        }
    }
}

// CarPlay scene is registered in Info.plist (CPSession) and AppDelegate;
// CPSceneDelegate lives in CarPlay/CarPlaySceneDelegate.swift.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool { true }
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if connectingSceneSession.role == .carTemplateApplication {
            let c = UISceneConfiguration(name: "CarPlay", sessionRole: .carTemplateApplication)
            c.delegateClass = CarPlaySceneDelegate.self
            return c
        }
        let c = UISceneConfiguration(name: "Default", sessionRole: .windowApplication)
        c.delegateClass = SceneDelegate.self
        return c
    }
}
final class SceneDelegate: NSObject, UIWindowSceneDelegate {}
