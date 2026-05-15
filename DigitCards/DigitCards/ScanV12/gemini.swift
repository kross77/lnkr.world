import FirebaseAI
import Foundation

let jsonSchema = Schema.object(
  properties: [
    "vcf": .string(),
    "visit_card": .boolean(),
    "tags": .array(items: .string())
  ],
  optionalProperties: ["vcf", "tags"]
);

public func analyzeBusinessCardImage(
    imageBase64: String,
    completion: @escaping (Result<String, Error>) -> Void
) {
    Task {
        do {
            let generationConfig = GenerationConfig(
                temperature: nil,
                responseMIMEType: "application/json",
                responseSchema: jsonSchema
            )

            let model = FirebaseAI.firebaseAI().generativeModel(
                modelName: "gemini-2.5-flash-lite-preview-06-17",
                generationConfig: generationConfig
            )

            let history = [
                ModelContent(
                    role: "user",
                    parts: [
                        "- if business card presented, return true, i\n -need to provide business card in .vcf format\n- put to tags info group \n- put info about person to notes\n"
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
            // You probably want to return response.text or the raw response
            completion(.success(response.text ?? "No text in response"))
        } catch {
            completion(.failure(error))
        }
    }
}
