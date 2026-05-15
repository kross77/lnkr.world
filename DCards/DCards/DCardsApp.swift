//
//  DCardsApp.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//

import SwiftUI
import SwiftData
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()

    return true
  }
}

var sharedModelContainer: ModelContainer = {
    let schema = Schema([
        Item.self,
        Tag.self,
        Card.self,
    ])
    let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

    do {
        return try ModelContainer(for: schema, configurations: [modelConfiguration])
    } catch {
        fatalError("Could not create ModelContainer: \(error)")
    }
}()

@main
struct DCardsApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    

    var body: some Scene {
        WindowGroup {
              ReactNativeView()
//            MainTabView()
//            NavigationSearch()
        }
        
        .modelContainer(sharedModelContainer)
    }
}
