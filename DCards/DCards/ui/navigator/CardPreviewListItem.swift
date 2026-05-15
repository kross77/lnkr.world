import SwiftUI
// Add this helper view at the end of the file
struct CardPreviewListItem: View {
    let card: Card

    var body: some View {
        ZStack {
            if let base64 = card.imageBase64, let img = UIImage.fromBase64(base64) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 100)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color.gray)
                    .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 100)
            }
            // Visual indicator for card state
            switch card.state {
            case .initializing:
                Color.black.opacity(0.7)
                ProgressView()
            case .analyzing:
                Color.yellow.opacity(0.7)
                ProgressView()
            case .failure:
                Color.red.opacity(0.2)
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                    .font(.system(size: 32))
            case .success:
                EmptyView()
            }
        }
    }
}