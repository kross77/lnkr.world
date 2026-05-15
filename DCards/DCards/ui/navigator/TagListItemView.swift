import SwiftUI
import SwiftData

struct TagListItemView: View {
    let tag: Tag
    @Query(sort: [SortDescriptor(\Card.createdAt, order: .reverse)]) var cards: [Card]
    var body: some View {
       
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(tag.value)
                    .font(.body)
                Spacer()
                Text("\(tag.cards.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

