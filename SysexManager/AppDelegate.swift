import UIKit

class AppDelegate: NSObject, UIApplicationDelegate {
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        print("🔔 AppDelegate: didFinishLaunchingWithOptions")
        print("🔔 LaunchOptions: \(String(describing: launchOptions))")
        
        // URL로 앱이 시작된 경우도 확인 (fallback)
        if let url = launchOptions?[.url] as? URL {
            print("🔔 App launched with URL in AppDelegate: \(url)")
        }
        
        return true
    }
    
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        print("🔔 AppDelegate: configurationForConnecting")
        print("🔔 Session role: \(connectingSceneSession.role)")
        print("🔔 URL contexts count: \(options.urlContexts.count)")
        
        // 연결 시점에서 URL 정보 로깅
        for urlContext in options.urlContexts {
            print("🔔 URL in connection: \(urlContext.url)")
        }
        
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
    
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        print("🔔 AppDelegate: application open URL called")
        print("🔔 URL: \(url)")
        print("🔔 Options: \(options)")
        
        // Handle the URL
        if url.pathExtension.lowercased() == "syx" {
            DispatchQueue.main.async {
                FileHandler.shared.loadSyxFile(at: url)
            }
            return true
        }
        
        return false
    }
}
