import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - Bottom Search Component

struct BottomSearchComponent: View {
    @Binding var searchText: String
    @Binding var selectedTagTokens: [Tag]
    var allTags: [Tag]
    @State private var isActive = false
    @State private var scale: CGFloat = 0.8
    @FocusState private var isFocused: Bool
    
    var filteredTags: [Tag] {
        guard !searchText.isEmpty else { return [] }
        return allTags.filter { tag in
            !selectedTagTokens.contains(where: { $0.id == tag.id }) &&
            (tag.value.localizedCaseInsensitiveContains(searchText) || 
             tag.locales.values.contains(where: { $0.localizedCaseInsensitiveContains(searchText) }))
        }.prefix(5).map { $0 }
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Token display when active
            if isActive && !filteredTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(filteredTags, id: \.id) { tag in
                            Button(action: {
                                if selectedTagTokens.count < 5 {
                                    selectedTagTokens.append(tag)
                                    searchText = ""
                                }
                            }) {
                                Text(tag.value)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.accentColor.opacity(0.2))
                                    .cornerRadius(12)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            
            // Selected tokens display
            if !selectedTagTokens.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(selectedTagTokens.prefix(5), id: \.id) { tag in
                            HStack(spacing: 4) {
                                Text(tag.value)
                                    .foregroundColor(.primary)
                                Button(action: {
                                    if let index = selectedTagTokens.firstIndex(where: { $0.id == tag.id }) {
                                        selectedTagTokens.remove(at: index)
                                    }
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                        .font(.caption)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.3))
                            .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)
                    .font(.system(size: 16))
                
                TextField("Search", text: $searchText)
                    .focused($isFocused)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            isActive = true
                            scale = 1.0
                        }
                        isFocused = true
                    }
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                        if selectedTagTokens.isEmpty {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                isActive = false
                                scale = 0.8
                            }
                            isFocused = false
                        }
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                            .font(.system(size: 16))
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.systemGray6))
            .cornerRadius(12)
            .scaleEffect(scale)
            .padding(.horizontal)
            .onTapGesture {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    isActive = true
                    scale = 1.0
                }
                isFocused = true
            }
        }
        .background(.ultraThinMaterial)
        .onAppear {
            scale = 0.8
        }
        .onChange(of: isFocused) { focused in
            if !focused && searchText.isEmpty && selectedTagTokens.isEmpty {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    isActive = false
                    scale = 0.8
                }
            }
        }
    }
}

// MARK: - Main View

struct NavigationCardsEditMode: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Card.createdAt, order: .reverse)]) private var items: [Card]
    @State private var selection = Set<UUID>()
    @State private var editMode: EditMode = .inactive
    @State private var showScanner: Bool = true
    @State private var selectedCardID: UUID? = nil
    @State private var showImagePicker = false
    @State private var selectedImages: [UIImage] = []
    @State private var searchText: String = ""
    @State private var selectedTagTokens: [Tag] = []
    @State private var isSearchBarFocused = false
    @State private var searchTokens: [Tag] = []
    private let columns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 0), count: 2)
    
    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            let item = filteredItems[index]
            modelContext.delete(item)
        }
    }
    
    var filteredItems: [Card] {
        if searchText.isEmpty && selectedTagTokens.isEmpty {
            return items
        } else {
            return items.filter { card in
                let matchesText = searchText.isEmpty || card.searchString.localizedCaseInsensitiveContains(searchText) || card.tags.contains(where: { tag in
                    tag.value.localizedCaseInsensitiveContains(searchText) || tag.locales.values.contains(where: { $0.localizedCaseInsensitiveContains(searchText) })
                })
                let cardTagIDs = Set(card.tags.map { $0.id })
                let tokenTagIDs = Set(selectedTagTokens.map { $0.id })
                let matchesTags = selectedTagTokens.isEmpty || !cardTagIDs.isDisjoint(with: tokenTagIDs)
                return matchesText && matchesTags
            }
        }
    }
    
    private func handlePickedImages(_ images: [UIImage]) {
        for image in images {
            // resize image
            let maxSize: CGFloat = 1024
            let size = image.size
            let resizedImage: UIImage
            if size.width > maxSize || size.height > maxSize {
                let scale = maxSize / max(size.width, size.height)
                resizedImage = image.resizedTo(width: size.width * scale) ?? image
            } else {
                resizedImage = image
            }
        
            let imageBase64 = resizedImage.jpegData(compressionQuality: 0.8)?.base64EncodedString()
            let card = Card(
                searchString: "",
                state: .initializing,
                tags: [],
                imageBase64: imageBase64,
                vcfData: Data()
            )
            modelContext.insert(card)
            card.analyze()
        }
    }

    var body: some View {
        ZStack {
            NavigationStack {
                VStack(spacing: 0) {
                    // Fixed Image Grid (no scrolling)
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 0) {
                            ForEach(filteredItems) { item in
                                CardGridItemView(item: item, showScanner: $showScanner)
                            }
                        }
                        // Removed .padding() and set spacing to 0 to eliminate all gaps
                    }
                    .scrollDisabled(true) // Disable scrolling as per requirements
                    .navigationTitle("dCards")
                    .environment(\.editMode, $editMode)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button(editMode.isEditing ? "Done" : "Select") {
                                editMode = editMode.isEditing ? .inactive : .active
                            }
                        }
                        ToolbarItem {
                            Button(action: { showImagePicker = true }) {
                                Label("Add Card", systemImage: "plus")
                            }
                        }
                    }
                    .sheet(isPresented: $showImagePicker) {
                        ImagePicker(images: $selectedImages)
                            .onDisappear {
                                if !selectedImages.isEmpty {
                                    handlePickedImages(selectedImages)
                                    selectedImages.removeAll()
                                }
                            }
                    }
                }
            }
            
            // Bottom positioned elements
            VStack {
                Spacer()
                
                // Scanner component (shows when no search is active)
                if showScanner && searchText.isEmpty && selectedTagTokens.isEmpty {
                    ScannerContentView()
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 100) // Make room for search bar
                        .transition(.scale.animation(.spring(duration: 0.2, bounce: 0.2)))
                }
                
                // Bottom search component
                BottomSearchComponent(
                    searchText: $searchText,
                    selectedTagTokens: $selectedTagTokens,
                    allTags: Array(Set(items.flatMap { $0.tags }))
                )
                .padding(.bottom, 16)
            }
        }
    }
}
