//
//  Untitled.swift
//  DigitCards
//
//  Created by Ales Krasouski on 04/07/2025.
//

import SwiftUI

struct BouncyButton: View {
    var title: String = "Awesome"
    var action: () -> Void

    @State private var isPressed = false
    @GestureState private var isDetectingLongPress = false

    var body: some View {
        Text(title)
            .fontWeight(.bold)
            .foregroundColor(.white)
            .padding(30)
            .background(Color.blue)
            .cornerRadius(18)
            .scaleEffect(isPressed || isDetectingLongPress ? 0.92 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.4, blendDuration: 0), value: isPressed || isDetectingLongPress)
            .onLongPressGesture(
                minimumDuration: 0.5,
                pressing: { pressing in
                    withAnimation(.spring()) {
                        isPressed = pressing
                    }
                },
                perform: {
                    action() // <-- Call your custom action
                }
            )
    }
}
