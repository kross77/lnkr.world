//
//  ContactActions.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//

import SwiftUI

struct ContactActions<Content: View>: View {
    var isEditing: Bool
    let content: () -> Content
    
    init(isEditing: Bool, @ViewBuilder content: @escaping () -> Content) {
        self.isEditing = isEditing
        self.content = content
    }
    
    var body: some View {
        VStack {
            Spacer()
            if !isEditing {
                content()
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(
                        Capsule()
                            .fill(Color(.systemBackground).opacity(0.55))
                            .shadow(radius: 1)
                    )
                    .padding(.bottom, 32)
                    .transition(
                        .move(edge: .bottom)
                        .combined(with: .opacity)
                    )
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isEditing)
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

struct ContactActions_Previews: PreviewProvider {
    struct DemoView: View {
        @State private var isEditing = false
        var body: some View {
            ZStack {
                Color.gray.opacity(0.1).ignoresSafeArea()
                VStack (alignment: .center) {
                    Button(isEditing ? "Hide Actions" : "Show Actions") {
                        withAnimation {
                            isEditing.toggle()
                        }
                    }
                    .padding()
                }
                ContactActions(isEditing: isEditing) {
                    HStack(spacing: 32) {
                        Button(action: {}) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        Button(action: {}) {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .font(.title2)
                }
            }
        }
    }
    static var previews: some View {
        DemoView()
    }
}
