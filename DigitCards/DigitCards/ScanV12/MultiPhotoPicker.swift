//
//  MultiPhotoPicker.swift
//  DigitCards
//
//  Created by Ales Krasouski on 05/07/2025.
//

import SwiftUI
import PhotosUI

struct MultiPhotoPicker: View {
    let maxSelection: Int
    let onAdd: (UIImage) -> Void

    @State private var selections: [PhotosPickerItem] = []

    var body: some View {
        PhotosPicker(
            selection: $selections,
            maxSelectionCount: maxSelection,
            matching: .images
        ) {
            HStack {
                Image(systemName: "photo.on.rectangle.angled")
                Text("Pick from gallery")
            }
            .padding()
            .background(Color.blue.opacity(0.18))
            .cornerRadius(12)
        }
        .onChange(of: selections) { newItems in
            Task {
                for item in newItems {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        onAdd(img)
                    }
                }
            }
        }
    }
}
