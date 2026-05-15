//
//  CardsContentView.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//


import SwiftUI
import SwiftData
import UniformTypeIdentifiers



struct CardsContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var cards: [Card]
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var selectedCard: Card?
    @State private var isSelecting = false
    @State private var selectedCards = Set<UUID>()
    @State private var editMode: EditMode = .inactive
    @State private var selectedImages: [UIImage] = []

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                if isSelecting && !selectedCards.isEmpty {
                    HStack {
                        Button(role: .destructive) {
                            deleteSelectedCards()
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .padding(.leading)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                List(cards, selection: $selectedCard) { card in
                    if isSelecting {
                        CardListItemView(
                            card: card,
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            toggleCardSelection(card)
                        }
                    } else {
                        NavigationLink(destination: ContactDetailView(card: card)) {
                            CardListItemView(
                                card: card
                            )
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        if isSelecting {
                            Button("Cancel") { isSelecting = false; selectedCards.removeAll() }
                        } else {
                            Button("Select") { isSelecting = true }
                        }
                    }
                    ToolbarItem {
                        Button(action: { showImagePicker = true }) {
                            Label("Add Card", systemImage: "plus")
                        }
                        .disabled(isSelecting)
                    }
                }
                .navigationBarBackButtonHidden(true)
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
        } detail: {
            Text("Select a card")
        }
    }

    private func toggleCardSelection(_ card: Card) {
        if selectedCards.contains(card.id) {
            selectedCards.remove(card.id)
        } else {
            selectedCards.insert(card.id)
        }
    }

    private func deleteSelectedCards() {
        withAnimation {
            for card in cards where selectedCards.contains(card.id) {
                modelContext.delete(card)
            }
            selectedCards.removeAll()
            isSelecting = false
        }
    }

    private func handlePickedImage(_ image: UIImage) {
        let imageBase64 = image.jpegData(compressionQuality: 0.7)?.base64EncodedString()
        let card = Card(
            searchString: "",
            state: .initializing,
            tags: [],
            imageBase64: imageBase64,
            vcfData: Data()
        )
        modelContext.insert(card)
        card.analyze() // Start analysis immediately after creation
    }

    private func handlePickedImages(_ images: [UIImage]) {
        for image in images {
            handlePickedImage(image)
        }
    }

    private func deleteCards(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(cards[index])
            }
        }
    }
}
