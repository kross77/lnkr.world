import SwiftUI

struct ContactTopBar: View {
    var onBack: (() -> Void)?
    var onShare: (() -> Void)?
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?
    var title: String?

    var body: some View {
        HStack {
            Button(action: { onBack?() }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.accentColor)
            }
            .padding(.leading, 8)

            Spacer()

            if let title = title {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
            }

            Spacer()

            HStack(spacing: 16) {
                Button(action: { onShare?() }) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.accentColor)
                }
                Button(action: { onEdit?() }) {
                    Image(systemName: "pencil")
                        .foregroundColor(.accentColor)
                }
                Button(action: { onDelete?() }) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
            }
            .padding(.trailing, 8)
        }
        .frame(height: 44)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

#Preview {
    ContactTopBar(
        onBack: { print("Back tapped") },
        onShare: { print("Share tapped") },
        onEdit: { print("Edit tapped") },
        onDelete: { print("Delete tapped") },
        title: "Contact Detail"
    )
    .padding()
    .previewLayout(.sizeThatFits)
}
