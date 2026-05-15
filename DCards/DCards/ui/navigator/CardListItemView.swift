//
//  CardListItemView.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//



import SwiftUI
import SwiftData
import UniformTypeIdentifiers


// MARK: - Card List Item View

struct CardListItemView: View {
    let card: Card
    var body: some View {
        HStack {
            ZStack(alignment: .bottom) {
                CardImageView(imageBase64: card.imageBase64, title: card.searchString)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                // Overlay content
                if card.state == .initializing || card.state == .analyzing {
                    HStack(spacing: 4) {
                        VStack(alignment: .leading) {
                            
                            // Skeleton placeholder for name
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.gray.opacity(0.25))
                                .frame(width: 120, height: 16)
                                .padding(.vertical, 2)
                            // Skeleton placeholder for tags
                            
                            HFlow(spacing: 4) {
                                ForEach(0..<2, id: \ .self) { _ in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.gray.opacity(0.18))
                                        .frame(width: 40, height: 16)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        if card.state == .analyzing {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Color.blue))
                                .padding(.leading, 8)
                        }
                    }
                    .padding(8)
                    .background(Color.white.opacity(0.8))
                    .cornerRadius(12)
                    .padding([.horizontal, .bottom], 8)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(card.searchString)
                        HFlow(spacing: 4) {
                            ForEach(card.tags, id: \ .id) { tag in
                                Text(tag.value)
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.gray.opacity(0.2))
                                    .cornerRadius(8)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .padding(8)
                    .background(Color.white.opacity(0.8))
                    .cornerRadius(12)
                    .padding([.horizontal, .bottom], 8)
                }
            }
        }
        .opacity(card.state == .initializing ? 0.5 : 1.0)
        .allowsHitTesting(card.state != .initializing)
    }
}
