//
//  TopBar.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//


import SwiftUI

struct ContactTopBar: View {
    var isEditing: Bool = false
    var hasChanges: Bool = false
    var onBack: (() -> Void)?
    var onShare: (() -> Void)?
    var onEdit: (() -> Void)?
    var onSave: (() -> Void)?
    var onCancel: (() -> Void)?
    var title: String?

    var body: some View {
        HStack(spacing: 0) {
            if !isEditing {
                Button(action: { onBack?() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.accentColor)
                        .frame(width: 56, height: 56)
                }
                .padding(.leading, 8)
            }
            Spacer()
            if let title = title {
                Text(title)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.primary)
            }
            Spacer()
            HStack(spacing: 24) {
                if isEditing {
                    Button(action: { onCancel?() }) {
                        Text("Cancel")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.red)
                            .frame(width: 80, height: 56)
                    }
                    Button(action: { onSave?() }) {
                        Text("Save")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(hasChanges ? .accentColor : .gray)
                            .frame(width: 80, height: 56)
                    }
                    .disabled(!hasChanges)
                } else {
                    Button(action: { onShare?() }) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.accentColor)
                            .frame(width: 56, height: 56)
                    }
                    Button(action: { onEdit?() }) {
                        Image(systemName: "pencil")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.accentColor)
                            .frame(width: 56, height: 56)
                    }
                }
            }
            .padding(.trailing, 8)
        }
        .frame(height: 64)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.07), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    VStack(spacing: 32) {
        ContactTopBar(
            isEditing: false,
            hasChanges: false,
            onBack: { print("Back tapped") },
            onShare: { print("Share tapped") },
            onEdit: { print("Edit tapped") },
            title: "Card Detail"
        )
        ContactTopBar(
            isEditing: true,
            hasChanges: true,
            onSave: { print("Save tapped") },
            onCancel: { print("Cancel tapped") },
            title: "Edit Contact"
        )
    }
    .padding()
}
