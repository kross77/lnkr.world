//
//  DCardsTests.swift
//  DCardsTests
//
//  Created by Ales Krasouski on 05/07/2025.
//

import Testing
import SwiftData
import Foundation
@testable import DCards

struct DCardsTests {

    @Test func example() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
    }
    
    @Test func testCardSearchByTag() async throws {
        // Create a test model container
        let schema = Schema([Card.self, Tag.self])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
        let context = container.mainContext
        
        // Create test tag
        let developerTag = Tag(value: "developer", locales: ["en": "Developer", "ru": "Разработчик"])
        context.insert(developerTag)
        
        // Create test card with tag
        let testCard = Card(searchString: "John Doe", tags: [developerTag])
        context.insert(testCard)
        
        // Test search by tag value
        let cards = [testCard]
        let searchText = "developer"
        
        let filteredCards = cards.filter { card in
            card.searchString.localizedCaseInsensitiveContains(searchText) ||
            card.tags.contains(where: { tag in
                tag.value.localizedCaseInsensitiveContains(searchText) ||
                tag.locales.values.contains(where: { $0.localizedCaseInsensitiveContains(searchText) })
            })
        }
        
        // Verify the card is found when searching by tag
        #expect(filteredCards.count == 1)
        #expect(filteredCards.first?.id == testCard.id)
        
        // Test search by localized tag value
        let searchTextRu = "Разработчик"
        let filteredCardsRu = cards.filter { card in
            card.searchString.localizedCaseInsensitiveContains(searchTextRu) ||
            card.tags.contains(where: { tag in
                tag.value.localizedCaseInsensitiveContains(searchTextRu) ||
                tag.locales.values.contains(where: { $0.localizedCaseInsensitiveContains(searchTextRu) })
            })
        }
        
        // Verify the card is found when searching by localized tag
        #expect(filteredCardsRu.count == 1)
        #expect(filteredCardsRu.first?.id == testCard.id)
        
        // Test search by card name
        let searchTextName = "John"
        let filteredCardsByName = cards.filter { card in
            card.searchString.localizedCaseInsensitiveContains(searchTextName) ||
            card.tags.contains(where: { tag in
                tag.value.localizedCaseInsensitiveContains(searchTextName) ||
                tag.locales.values.contains(where: { $0.localizedCaseInsensitiveContains(searchTextName) })
            })
        }
        
        // Verify the card is found when searching by name
        #expect(filteredCardsByName.count == 1)
        #expect(filteredCardsByName.first?.id == testCard.id)
    }

}
