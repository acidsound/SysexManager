//
//  SysexManagerApp.swift
//  SysexManager
//
//  Created by spectrum on 8/9/25.
//

import SwiftUI

@main
struct SysexManagerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate   // ← 필수

    init() {
        print("🔔 SysexManagerApp: init called")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
