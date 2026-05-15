import FirebaseAI
import Foundation

public func analyzeBusinessCardImage(
    imageBase64: String,
    completion: @escaping (Result<String, Error>) -> Void
) {
    Task {
        do {
            let generationConfig = GenerationConfig(
                temperature: 0.1,
                responseMIMEType: "application/json",
                responseSchema: jsonSchema, // Use shared jsonSchema
            )

            let model = FirebaseAI.firebaseAI().generativeModel(
                modelName: "gemini-2.5-flash",
                generationConfig: generationConfig
            )

            let history = [
                ModelContent(
                    role: "user",
                    parts: [
                        "You are an assistant for extracting and normalizing data from business cards. Your main goal is to accurately extract and recognize all available contact data from the card, and then return the simplest and most relevant tags possible for the business card.\n1st milestone (vcf validation):\nIf no business card is present, return visit_card = false and stop.\nIf you find the address, define geolocation and add it for vcf, ex: GEO:37.4220;-122.0841\nExtract contact information and convert to normalized vCard format (.vcf).\nAll data should be normalized and in English, unless otherwise specified.\n2nd milestone (tags):\nTag can only be one or two words.\nUse the following logic for assigning tags:\nanalyze info on card, and define the subject, where working company or person, and provide tag: vine, development, software\ndefine profession and add it like a tag\nAdd country, related on phone or address, just two letters uppercase\nIf the company owner, add tag owner\nIf the company employee, add tag employee\nIf the card contains details about a person, add tag person.\nIf the card contains details about a company, add tag company.\nIf the card contains a QR image, add tag qr.\nIf the card contains a phone number, add tag phone.\nIf the card contains an email address, add tag email.\nIf the card contains address, add tag address.\nIf the card contains a website, add tag site.\nPrefer the simplest and most general tags. Do not add company names, combinations, or anything not directly confirmed by card data.\nNo commas, no unnecessary spaces, no duplicate tags.\nOutput example:\n{\n  \"tags\": [\n    {\"value\": \"person\", \"locales\": {\"en\": \"Person\", \"fi\": \"Henkilö\", \"ru\": \"Человек\"}},\n    {\"value\": \"email\", \"locales\": {\"en\": \"Email\", \"fi\": \"Sähköposti\", \"ru\": \"Эл. почта\"}},\n    {\"value\": \"site\", \"locales\": {\"en\": \"Site\", \"fi\": \"Sivusto\", \"ru\": \"Сайт\"}}\n  ]\n}\nAdditional requirements:\nIf there is any ambiguity or the information doesn't fully match the tag, do not add the tag.\nNever invent new tags that are not supported by the card's content or provided suggestions."
                    ]
                )
            ]
            let message = ModelContent(
                role: "user",
                parts: [
                    InlineDataPart(
                        data: Data(base64Encoded: imageBase64)!,
                        mimeType: "image/jpeg"
                    )
                ]
            )

            let chat = model.startChat(history: history)
            let response = try await chat.sendMessage([message])
            completion(.success(response.text ?? "No text in response"))
        } catch {
            completion(.failure(error))
        }
    }
}
