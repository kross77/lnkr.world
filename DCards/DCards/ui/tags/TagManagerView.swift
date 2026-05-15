//
//  TagManagerView.swift
//  DCards
//
//  Created by Ales Krasouski on 13/07/2025.
//


import SwiftUI
import SwiftData

struct TagManagerView: View {
    @Environment(\.modelContext) var context
    @Query(sort: \Tag.value) var tags: [Tag]
    @State private var searchText = ""
    @State private var selectedTag: Tag?
    @State private var editingTag: Tag?
    @State private var renameValue: String = ""
    @State private var tagsToMerge: Set<Tag> = []
    @State private var isMerging = false
    @State private var isSelecting = false

    // Filtered tags
    var filteredTags: [Tag] {
        if searchText.isEmpty { return tags }
        return tags.filter { $0.value.localizedCaseInsensitiveContains(searchText) }
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: SearchBar(text: $searchText)) {
                    ForEach(filteredTags) { tag in
                        TagRow(
                            tag: tag,
                            isEditing: editingTag == tag,
                            renameValue: $renameValue,
                            onEdit: { startEditing(tag) },
                            onCommit: { renameTag(tag) },
                            isSelected: tagsToMerge.contains(tag),
                            onSelect: {
                                if isSelecting {
                                    toggleTagMerge(tag)
                                } else {
                                    selectedTag = tag
                                }
                            },
                            isSelecting: isSelecting
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if isSelecting {
                                toggleTagMerge(tag)
                            } else {
                                selectedTag = tag
                            }
                        }
                        .background(
                            NavigationLink(destination: TagDetailView(tag: tag), tag: tag, selection: $selectedTag) {
                                EmptyView()
                            }
                            .opacity(0)
                        )
                    }
                    .onDelete(perform: isSelecting ? nil : deleteTags)
                }
            }
            .navigationTitle("Tags")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(isSelecting ? "Cancel" : "Select") {
                        isSelecting.toggle()
                        if !isSelecting { tagsToMerge.removeAll() }
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if isSelecting {
                        Button("Delete", role: .destructive) {
                            deleteTags(at: IndexSet(tags.enumerated().compactMap { tagsToMerge.contains($0.element) ? $0.offset : nil }))
                            tagsToMerge.removeAll()
                        }.disabled(tagsToMerge.isEmpty)
                        Button("Merge") {
                            isMerging = true
                        }.disabled(tagsToMerge.count < 2)
                    }
                }
            }
            .alert("Rename Tag", isPresented: Binding(get: { editingTag != nil }, set: { if !$0 { editingTag = nil }}), actions: {
                TextField("New name", text: $renameValue)
                Button("OK", action: {
                    if let tag = editingTag { renameTag(tag) }
                })
                Button("Cancel", role: .cancel) {
                    editingTag = nil
                }
            })
            .confirmationDialog(
                "Merge Tags?",
                isPresented: $isMerging,
                titleVisibility: .visible
            ) {
                Button("Merge", role: .destructive, action: mergeSelectedTags)
                Button("Cancel", role: .cancel) { isMerging = false }
            }
        }
    }

    // MARK: - Actions

    func startEditing(_ tag: Tag) {
        editingTag = tag
        renameValue = tag.value
    }

    func renameTag(_ tag: Tag) {
        guard !renameValue.isEmpty else { editingTag = nil; return }
        tag.value = renameValue
        try? context.save()
        editingTag = nil
    }

    func toggleTagMerge(_ tag: Tag) {
        if tagsToMerge.contains(tag) {
            tagsToMerge.remove(tag)
        } else {
            tagsToMerge.insert(tag)
        }
    }

    func mergeSelectedTags() {
        guard tagsToMerge.count > 1 else { isMerging = false; return }
        let tagsArray = Array(tagsToMerge)
        let mainTag = tagsArray.first!
        let tagsToAbsorb = tagsArray.dropFirst()
        for tag in tagsToAbsorb {
            for card in tag.cards {
                if !mainTag.cards.contains(where: { $0.id == card.id }) {
                    mainTag.cards.append(card)
                }
            }
            context.delete(tag)
        }
        tagsToMerge = []
        isMerging = false
        try? context.save()
    }
    
    func deleteTags(at offsets: IndexSet) {
        for index in offsets {
            let tag = filteredTags[index]
            context.delete(tag)
        }
        try? context.save()
    }
}

// MARK: - Subviews

struct TagRow: View {
    let tag: Tag
    let isEditing: Bool
    @Binding var renameValue: String
    let onEdit: () -> Void
    let onCommit: () -> Void
    let isSelected: Bool
    let onSelect: () -> Void
    let isSelecting: Bool
    
    var body: some View {
        HStack {
            if isSelecting {
                Button(action: onSelect) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                }
            }
            if isEditing {
                TextField("Tag", text: $renameValue, onCommit: onCommit)
            } else {
                Text(tag.value)
                Spacer()
                Text("\(tag.cards.count) cards")
                    .font(.caption)
                if !isSelecting {
                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(BorderlessButtonStyle())
                }
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - SearchBar

struct SearchBar: View {
    @Binding var text: String
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
            TextField("Search tags", text: $text)
                .autocapitalization(.none)
        }
        .padding(8)
        .background(.secondary.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Tag Detail

struct TagDetailView: View {
    let tag: Tag
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Cards for tag")) {
                    ForEach(tag.cards, id: \.id) { card in
                        VStack(alignment: .leading) {
                            Text(card.searchString)
                                .font(.headline)
                            if let imgData = card.imageBase64, let data = Data(base64Encoded: imgData),
                               let img = UIImage(data: data) {
                                Image(uiImage: img)
                                    .resizable()
                                    .frame(width: 64, height: 40)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(tag.value)
        }
    }
}
