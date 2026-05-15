//
//  CardImageView.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//


import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - Card Model

struct CardImageView: View {
    let imageBase64: String?
    let title: String?

    var image: UIImage? {
        guard let base64 = imageBase64, !base64.isEmpty else { return nil }
        return UIImage.fromBase64(base64)
    }

    var initials: String {
        let comps = (title ?? "").components(separatedBy: " ")
        let letters = comps.compactMap { $0.first }.prefix(2)
        return String(letters)
    }

    var body: some View {
        Group {
            if let uiImage = image {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    Rectangle()
                        .fill(Color.accentColor.opacity(0.1))
                    Text(initials)
                        .font(.headline)
                        .foregroundColor(.accentColor)
                }
            }
        }
    }
}
