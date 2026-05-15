//
//  DigitCardsApp.swift
//  DigitCards
//
//  Created by Ales Krasouski on 07/06/2025.
//

import SwiftUI
import SwiftData
import FirebaseCore
import CoreData

class AppDelegate2: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()

    return true
  }
}


@main
struct DigitCardsApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate2.self) var delegate
    @StateObject private var dataController = DataController() // Core Data stack
    let context = DataController.shared.container.viewContext
    let cardStore = CardStore(context: DataController.shared.container.viewContext)


    
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            S1ContentView()
                .environmentObject(cardStore)
        }
        .modelContainer(sharedModelContainer)
    }
}
