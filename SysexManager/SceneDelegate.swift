import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    
    var window: UIWindow?
    
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        print("🔔 SceneDelegate: willConnectTo called")
        print("🔔 ConnectionOptions: \(connectionOptions)")
        print("🔔 URLContexts count: \(connectionOptions.urlContexts.count)")
        print("🔔 UserActivities count: \(connectionOptions.userActivities.count)")
        
        // 앱이 완전히 종료된 상태에서 파일로 시작
        if !connectionOptions.urlContexts.isEmpty {
            print("🔔 App launched with URL contexts:")
            for urlContext in connectionOptions.urlContexts {
                print("🔔 Launch URL: \(urlContext.url)")
                handleURL(urlContext.url)
            }
        }
        
        guard (scene is UIWindowScene) else { return }
        
        // URL contexts 확인
        for urlContext in connectionOptions.urlContexts {
            print("🔔 Found URL: \(urlContext.url)")
            handleURL(urlContext.url)
        }
        
        // User activities도 확인 (Universal Links의 경우)
        for userActivity in connectionOptions.userActivities {
            if let url = userActivity.webpageURL {
                print("🔔 Found user activity URL: \(url)")
            }
        }
    }
    
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        print("🔔 SceneDelegate: openURLContexts called")
        print("🔔 URLContexts count: \(URLContexts.count)")
        
        for urlContext in URLContexts {
            print("🔔 Open URL: \(urlContext.url)")
            print("🔔 Open URL Options: \(urlContext.options)")
            handleURL(urlContext.url)
        }
    }
    
    private func handleURL(_ url: URL) {
        print("🔔 Handling URL: \(url)")
        print("🔔 File extension: \(url.pathExtension)")
        print("🔔 URL path: \(url.path)")
        print("🔔 URL absoluteString: \(url.absoluteString)")
        print("🔔 URL isFileURL: \(url.isFileURL)")
        
        if url.pathExtension.lowercased() == "syx" {
            DispatchQueue.main.async {
                FileHandler.shared.loadSyxFile(at: url)
            }
        } else {
            print("🔔 URL does not have .syx extension, ignoring.")
        }
    }
    
    func sceneDidBecomeActive(_ scene: UIScene) {
        print("🔔 SceneDelegate: sceneDidBecomeActive")
    }
    
    func sceneWillEnterForeground(_ scene: UIScene) {
        print("🔔 SceneDelegate: sceneWillEnterForeground")
    }
    
    func sceneWillResignActive(_ scene: UIScene) {
        print("🔔 SceneDelegate: sceneWillResignActive")
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        print("🔔 SceneDelegate: sceneDidEnterBackground")
    }
}
