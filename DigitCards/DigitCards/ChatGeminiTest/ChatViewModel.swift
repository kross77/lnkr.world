import Foundation
import FirebaseAI


/// ViewModel for managing chat interactions.
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var inputText: String = ""
    
    /// Sends a message and processes the response.
    func sendMessage() {
        let trimmedText = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        
        let userMessage = Message(content: trimmedText, isUser: true)
        messages.append(userMessage)
        inputText = ""
        
        // Use the GeminiService to parse contact information.
        GeminiService.shared.parseContact(from: trimmedText) { [weak self] result in
            DispatchQueue.main.async {
                if let result = result {
                    // Format the JSON result for display.
                    if let jsonData = try? JSONSerialization.data(withJSONObject: result, options: .prettyPrinted),
                       let jsonString = String(data: jsonData, encoding: .utf8) {
                        let botMessage = Message(content: jsonString, isUser: false)
                        self?.messages.append(botMessage)
                    } else {
                        let botMessage = Message(content: "Failed to format response.", isUser: false)
                        self?.messages.append(botMessage)
                    }
                } else {
                    let botMessage = Message(content: "No response received.", isUser: false)
                    self?.messages.append(botMessage)
                }
            }
        }
    }
}
