    import SwiftUI

    // MARK: - Data Model

    struct S1SpacePhoto: Identifiable, Codable, Equatable {
        let id: UUID
        let title: String
        let description: String
        let date: String
        let url: URL

        // To avoid duplication in favorites
        static func == (lhs: S1SpacePhoto, rhs: S1SpacePhoto) -> Bool {
            lhs.id == rhs.id
        }
    }

    // MARK: - Photos Model

    @MainActor
    class S1Photos: ObservableObject {
        @Published var items: [S1SpacePhoto] = []
        @Published var savedItems: [S1SpacePhoto] = []

        private let saveFileName = "S1SavedPhotos.json"

        init() {
            loadSaved()
        }

        // Update items from API
        func updateItems() async {
            let fetched = await fetchPhotos()
            self.items = fetched
        }

        func fetchPhotos() async -> [S1SpacePhoto] {
            let dates = ["2022-01-01", "2022-02-14", "2022-03-21"]
            var downloaded: [S1SpacePhoto] = []

            for date in dates {
                if let url = URL(string: "https://source.unsplash.com/random/400x300?space&sig=\(date)") {
                    if let photo = await fetchPhoto(url: url, date: date) {
                        downloaded.append(photo)
                    }
                }
            }
            return downloaded
        }

        func fetchPhoto(url: URL, date: String) async -> S1SpacePhoto? {
            try? await Task.sleep(nanoseconds: 500_000_000)
            return S1SpacePhoto(
                id: UUID(),
                title: "Photo from \(date)",
                description: "A beautiful view of space.",
                date: date,
                url: url
            )
        }

        // MARK: Save/Unsave favorites

        func toggleSave(_ photo: S1SpacePhoto) async {
            if let index = savedItems.firstIndex(of: photo) {
                savedItems.remove(at: index)
            } else {
                savedItems.append(photo)
            }
            await saveToDisk()
        }

        func isSaved(_ photo: S1SpacePhoto) -> Bool {
            savedItems.contains(photo)
        }

        private func saveToDisk() async {
            let url = getSaveURL()
            do {
                let data = try JSONEncoder().encode(savedItems)
                try data.write(to: url, options: .atomic)
            } catch {
                print("Error saving favorites: \(error)")
            }
        }

        private func loadSaved() {
            let url = getSaveURL()
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            do {
                let data = try Data(contentsOf: url)
                savedItems = try JSONDecoder().decode([S1SpacePhoto].self, from: data)
            } catch {
                print("Error loading favorites: \(error)")
            }
        }

        private func getSaveURL() -> URL {
            FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent(saveFileName)
        }
    }

    // MARK: - Photo View

    struct S1PhotoView: View {
        let photo: S1SpacePhoto
        @EnvironmentObject var photos: S1Photos
        @State private var isSaving = false

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                AsyncImage(url: photo.url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                            ProgressView()
                        }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure(_):
                        Image(systemName: "photo")
                            .resizable()
                            .scaledToFit()
                            .foregroundColor(.gray)
                    @unknown default:
                        EmptyView()
                    }
                }
                .frame(height: 200)
                .clipped()
                .cornerRadius(10)

                HStack {
                    Text(photo.title)
                        .font(.headline)
                    Spacer()
                    Button(action: {
                        Task {
                            isSaving = true
                            await photos.toggleSave(photo)
                            isSaving = false
                        }
                    }) {
                        ZStack {
                            if isSaving {
                                ProgressView()
                            } else {
                                Label(
                                    photos.isSaved(photo) ? "Saved" : "Save",
                                    systemImage: photos.isSaved(photo) ? "star.fill" : "star"
                                )
                            }
                        }
                    }
                    .disabled(isSaving)
                }
                .padding(.top, 4)

                Text(photo.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical)
        }
    }

    // MARK: - Catalog View

    struct S1CatalogView: View {
        @StateObject private var photos = S1Photos()

        var body: some View {
            NavigationView {
                List {
                    ForEach(photos.items) { photo in
                        S1PhotoView(photo: photo)
                            .environmentObject(photos)
                            .listRowSeparator(.hidden)
                            .background(Color.black)
                    }
                }
                .listStyle(.plain)
                .navigationTitle("Space Photos")
                .background(Color.black.ignoresSafeArea())
                .refreshable {
                    await photos.updateItems()
                }
                .task {
                    await photos.updateItems()
                }
            }
            .environmentObject(photos)
        }
    }

    // MARK: - Saved View

    struct S1SavedView: View {
        @EnvironmentObject var photos: S1Photos

        var body: some View {
            NavigationView {
                if photos.savedItems.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "star")
                            .font(.system(size: 50))
                            .opacity(0.2)
                        Text("No saved photos yet")
                            .foregroundColor(.secondary)
                    }
                } else {
                    List {
                        ForEach(photos.savedItems) { photo in
                            S1PhotoView(photo: photo)
                                .environmentObject(photos)
                                .listRowSeparator(.hidden)
                                .background(Color.black)
                        }
                    }
                    .listStyle(.plain)
                    .navigationTitle("Saved Photos")
                    .background(Color.black.ignoresSafeArea())
                }
            }
        }
    }

    // MARK: - ContentView

    struct S1ContentView: View {
        @StateObject private var photos = S1Photos()

        var body: some View {
            TabView {
                S1CatalogView()
                    .tabItem {
                        Label("Catalog", systemImage: "photo.on.rectangle.angled")
                    }
                    .environmentObject(photos)

                S1SavedView()
                    .tabItem {
                        Label("Saved", systemImage: "star")
                    }
                    .environmentObject(photos)
            }
        }
    }

    // MARK: - Preview

    #Preview {
        S1ContentView()
    }
