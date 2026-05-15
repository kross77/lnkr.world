import SwiftUI;

struct CardGridItemView: View {
    let item: Card
  
    @Binding var showScanner: Bool

    var body: some View {
        NavigationLink(
            destination: {
                ContactDetailView(card: item)
                    .onDisappear { withAnimation { showScanner = true } }
                    .onAppear { showScanner = false }
            },
            label: {
                CardPreviewListItem(card: item)
                    .contentShape(Rectangle()) // Ensure the whole cell is tappable
            }
        )
        .buttonStyle(PlainButtonStyle())
    }
}
