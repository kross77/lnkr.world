//
//  IconBouncyButton.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//


import SwiftUI
import AVFoundation

struct IconBouncyButton: View {
    var iconName: String
    var action: () -> Void
    var size: CGFloat = 56
    var time = 0.3

    @State private var isPressed = false
    @State private var hasFired = false
    @State private var timer: Timer? = nil
    private let soundId: SystemSoundID = 1104 // "Tock"

    var body: some View {
        Image(systemName: iconName)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size * 0.5, height: size * 0.5)
            .foregroundColor(.blue)
            .padding()
            .background(
                .ultraThinMaterial,
                in: Circle()
            )
            .background(
                Circle()
                    .fill(Color.black.opacity(0.15))
            )
            .scaleEffect(isPressed ? 1.5 : 1.0)
            .opacity(1.0)
            .animation(.spring(response: 0.28, dampingFraction: self.time), value: isPressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed {
                            isPressed = true
                            hasFired = false
                            timer?.invalidate()
                            timer = Timer.scheduledTimer(withTimeInterval: self.time, repeats: false) { _ in
                                if isPressed { // Still holding
                                    hasFired = true
                                    fireFeedback()
                                  
                                   // withAnimation {
                                     //   isPressed = false
                                   // }
                                }
                            }
                        }
                    }
                    .onEnded { _ in
                        timer?.invalidate()
                        if hasFired{
                            action()
                        }
                        //if !hasFired {
                            withAnimation {
                                isPressed = false
                            }
                        //}
                    }
            )
    }

    private func fireFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        AudioServicesPlaySystemSound(soundId)
    }
}
