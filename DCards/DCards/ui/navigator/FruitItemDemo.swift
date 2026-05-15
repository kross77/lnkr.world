//
//  FruitItem.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//


import SwiftUI

struct FruitItem: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let subtitle: String
    let letter: String
    let color: Color
}

struct NavigationLinkEditModeDemo: View {
    @State private var items: [FruitItem] = [
        FruitItem(title: "Apple",  subtitle: "Keeps the doctor away", letter: "A", color: .red),
        FruitItem(title: "Banana", subtitle: "Full of potassium",      letter: "B", color: .yellow),
        FruitItem(title: "Cherry", subtitle: "Tiny but sweet",         letter: "C", color: .pink),
        FruitItem(title: "Date",   subtitle: "Desert energy snack",    letter: "D", color: .brown)
    ]
    @State private var selection = Set<UUID>()
    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationView {
            List(selection: $selection) {
                ForEach(items) { item in
                    NavigationLink(destination: ItemDetailView(item: item)) {
                        HStack(spacing: 14) {
                            LetterCircle(letter: item.letter, color: item.color)
                            VStack(alignment: .leading) {
                                Text(item.title)
                                    .font(.headline)
                                Text(item.subtitle)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onMove { indices, newOffset in
                    items.move(fromOffsets: indices, toOffset: newOffset)
                }
            }
            .navigationTitle("Fruits")
            .environment(\.editMode, $editMode)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(editMode.isEditing ? "Done" : "Edit") {
                        editMode = editMode.isEditing ? .inactive : .active
                    }
                }
            }
        }
    }
}

struct LetterCircle: View {
    let letter: String
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(color.gradient)
                .frame(width: 44, height: 44)
            Text(letter)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
    }
}

struct ItemDetailView: View {
    let item: FruitItem
    var body: some View {
        VStack(spacing: 20) {
            LetterCircle(letter: item.letter, color: item.color)
                .padding(.top, 40)
            Text(item.title)
                .font(.largeTitle)
                .bold()
            Text(item.subtitle)
                .font(.title3)
                .foregroundColor(.secondary)
            Spacer()
        }
        .navigationTitle(item.title)
    }
}

struct NavigationLinkEditModeDemo_Previews: PreviewProvider {
    static var previews: some View {
        NavigationLinkEditModeDemo()
    }
}
