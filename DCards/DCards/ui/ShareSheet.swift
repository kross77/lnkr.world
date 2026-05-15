//
//  ShareSheet.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//


import SwiftUI

struct ShareSheet: View {
    @Binding var isPresented: Bool
    var onSaveToContact: (() -> Void)?
    var onExportVCF: (() -> Void)?
    var onExportCSV: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            Button("Save to Contact") {
                onSaveToContact?()
            }
            .padding()
            Divider()
            Button("Export to VCF") {
                onExportVCF?()
            }
            .padding()
            Divider()
            Button("Export to CSV") {
                onExportCSV?()
            }
            .padding()
            Divider()
            Button("Cancel") {
                isPresented = false
            }
            .foregroundColor(.red)
            .padding()
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State private var showSheet = true
        var body: some View {
            ShareSheet(
                isPresented: $showSheet,
                onSaveToContact: { print("Save to Contact tapped") },
                onExportVCF: { print("Export to VCF tapped") },
                onExportCSV: { print("Export to CSV tapped") }
            )
        }
    }
    return PreviewWrapper()
}
