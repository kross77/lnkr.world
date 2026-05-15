//
//  Tab.swift
//  DCards
//
//  Created by Ales Krasouski on 13/07/2025.
//


import SwiftUI
import SwiftData

enum Tab {
    case tags, search, settings
}

struct MainTabView: View {
    @State private var selectedTab: Tab = .tags
    
    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.systemBackground // Change to your custom color
        UITabBar.appearance().standardAppearance = appearance
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationCardsEditMode()
            .tabItem { Label("Cards", systemImage: "rectangle.stack.person.crop") }
            .tag(Tab.search)

            TagManagerView()
                .tabItem { Label("Tags", systemImage: "tag") }
                .tag(Tab.tags)

           
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
    }
}

struct SettingsView: View {
    @AppStorage("useVisionOCR") private var useVisionOCR: Bool = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Preferences")) {
                    Toggle("Enable Something", isOn: .constant(true))
                    Toggle("Use OCR instead of sending image", isOn: $useVisionOCR)
                    NavigationLink("Account", destination: Text("Account Settings"))
                }
                Section(header: Text("App Info")) {
                    Text("Version 1.0.0")
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    MainTabView()
}
