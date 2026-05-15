//
//  ReactNativeView 2.swift
//  DCards
//
//  Created by Ales Krasouski on 27/08/2025.
//


import SwiftUI
import UIKit

struct ReactNativeView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ReactViewController {
        return ReactViewController()
    }

    func updateUIViewController(_ uiViewController: ReactViewController, context: Context) {
        // No updates needed for now
    }
}

// Example usage in SwiftUI
struct ReactNativeView_Previews: PreviewProvider {
    static var previews: some View {
        ReactNativeView()
    }
}
