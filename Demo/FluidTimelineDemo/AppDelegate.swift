import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        #if targetEnvironment(macCatalyst)
        scene.sizeRestrictions?.minimumSize = CGSize(width: 390, height: 600)
        scene.titlebar?.titleVisibility = .hidden
        #endif
        let window = UIWindow(windowScene: scene)
        window.rootViewController = LibraryViewController()
        window.makeKeyAndVisible()
        self.window = window
    }
}
