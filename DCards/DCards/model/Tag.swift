//
//  Tag.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//
import SwiftData
import Foundation

@Model
final class Tag {
    @Attribute(.unique) var id: UUID
    var value: String // основное значение тэга (например, "developer")
    var locales: [String: String] // локализованные значения, например ["en": "Developer", "ru": "Разработчик"]
    var createdAt: Date = Date()
    
    @Relationship(inverse: \Card.tags) var cards: [Card] = []
    
    init(id: UUID = UUID(), value: String, locales: [String: String] = [:]) {
        self.id = id
        self.value = value
        self.locales = locales
    }
}


struct JSONTag: Decodable {
    let locales: [String: String]
    let value: String
}



extension Tag {
    /// Находит или создаёт тег по json-строке вида '{"value": ..., "locales": {...}}'
    @MainActor
    static func define(from json: String) -> Tag? {
        print("[Tag.define] Input JSON: \(json)")
        let context = sharedModelContainer.mainContext
        guard let data = json.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let value = dict["value"] as? String else {
            print("[Tag.define] Failed to parse JSON or missing 'value'")
            return nil
        }
        let locales = dict["locales"] as? [String: String] ?? [:]
        let fetchRequest = FetchDescriptor<Tag>(predicate: #Predicate { $0.value == value })
        let existingTags = (try? context.fetch(fetchRequest)) ?? []
        if let found = existingTags.first {
            print("[Tag.define] Found existing tag: \(found.value)")
            return found
        } else {
            let tag = Tag(value: value, locales: locales)
            context.insert(tag)
            print("[Tag.define] Created new tag: \(tag.value)")
            return tag
        }
    }
}
