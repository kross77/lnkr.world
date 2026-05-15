import SwiftUI

struct TabSearch: View {
    @State private var searchText = ""
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationView {
                VStack(spacing: 0) {
                    // The List will get top padding to create space after the search bar
                    List {
                        ForEach(filteredItems, id: \.self) { item in
                            Text(item)
                        }
                    }
                }
                .navigationTitle("Home")
                .searchable(
                    text: $searchText,
                    placement: .sidebar,
                
                )
            }
            .tabItem {
                Image(systemName: "house")
                Text("Home")
            }
            .tag(0)
            

            NavigationView {
                Text("Settings View")
                    .navigationTitle("Settings")
            }
            .tabItem {
                Image(systemName: "gear")
                Text("Settings")
            }
            .tag(1)
        }
    }

    // Example data and filter logic
    let items = ["Apple", "Banana", "Orange", "Peach", "Mango"]
    var filteredItems: [String] {
        if searchText.isEmpty { return items }
        return items.filter { $0.localizedCaseInsensitiveContains(searchText) }
    }
}

// MARK: - Preview

struct TabSearch_Previews: PreviewProvider {
    static var previews: some View {
        TabSearch()
    }
}
