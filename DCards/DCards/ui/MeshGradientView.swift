import SwiftUI

struct MeshGradientView: View {
    var body: some View {
        if #available(iOS 18.0, *) {
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince1970 / 4
                // Animate both x and y with different frequencies and phases for randomness
                let x = (sin(t) + 1) / 2
                let y = (cos(t * 0.7 + 1.3) + 1) / 2
                MeshGradient(
                    width: 3,
                    height: 3,
                    points: [
                        [0, 0], [0.5, 0], [1, 0],
                        [0, 0.5], [Float(x), Float(y)], [1, 0.5],
                        [0, 1], [0.5, 1], [1, 1]
                    ],
                    colors: [
                        Color(red: 0.90, green: 0.97, blue: 1.0), // very light blue/white
                        Color(red: 0.80, green: 0.93, blue: 1.0), // light blue
                        Color(red: 0.70, green: 0.90, blue: 1.0), // blue
                        Color(red: 0.85, green: 1.0, blue: 0.95), // light mint/green
                        Color(red: 0.70, green: 0.95, blue: 0.80), // greenish
                        Color(red: 0.60, green: 0.80, blue: 1.0), // blue
                        Color(red: 0.80, green: 0.85, blue: 1.0), // blue
                        Color(red: 0.60, green: 0.80, blue: 1.0), // blue
                        Color(red: 0.50, green: 0.60, blue: 0.90)  // blue-violet
                    ]
                )
                .ignoresSafeArea()
            }
        } else {
            // Fallback for earlier iOS versions
            Text("MeshGradient requires iOS 18+")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
                .foregroundColor(.white)
        }
    }
}

#Preview {
    MeshGradientView()
}
