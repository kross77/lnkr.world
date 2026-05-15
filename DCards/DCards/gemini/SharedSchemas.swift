import Foundation
import FirebaseAI

public let jsonSchema = Schema.object(
  properties: [
    "vcf": .string(),
    "visit_card": .boolean(),
    "tags": .array(items: .object(properties: [
        "value": .string(), // always in English, normalized (lowercase unless proper noun)
        "locales": .object(properties: [
            "en": .string(),
            "fi": .string(),
            "ru": .string()
        ])
    ]))
  ],
  optionalProperties: ["vcf", "tags"]
);
