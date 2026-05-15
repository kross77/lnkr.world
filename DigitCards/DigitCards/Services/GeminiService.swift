import Foundation
import FirebaseAI

/// A service class to interact with the Gemini API for extracting contact information from text.
class GeminiService {
    
    /// Shared singleton instance for global access.
    static let shared = GeminiService()
    
    /// The generative model instance from FirebaseAI.
    private let model: GenerativeModel
    
    /// Private initializer to set up the generative model with the response schema.
    private init() {
        // Define the response schema using the Schema class
        let responseSchema = Schema.object(
            properties: [
                "created_at": .string(),
                "raw_data": .string(),
                "items": .array(
                    items: .object(
                        properties: [
                            "value": .string(),
                            "label": .string(),    // e.g. "name", "company_name", "address", "phone", "email", "social", "url", "job_title"
                            "metadata": .string()  // e.g. "order:1;type:first" or other details
                        ]
                    )
                ),
                "tags": .array(items: .string()) // e.g. ["engineering", "US", "gmail.com"]
            ]
        )
        
        // Initialize the Firebase AI backend
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        
        // Create the GenerativeModel with the specified configuration
        self.model = ai.generativeModel(
            modelName: "gemini-2.0-flash",
            generationConfig: GenerationConfig(
                responseMIMEType: "application/json",
                responseSchema: responseSchema
            )
        )
    }
    
    /// Parses contact information from the provided text using the Gemini API.
    ///
    /// - Parameters:
    ///   - text: The input text containing contact details.
    ///   - completion: A closure that receives the extracted contact information as a dictionary or nil if parsing fails.
    func parseContact(from text: String, completion: @escaping ([String: Any]?) -> Void) {
        // Construct the prompt to guide the Gemini API in extracting contact information.
        let prompt = """
        Extract and normalize contact information from the following text. Return the result as a JSON object with keys: created_at, raw_data, items, and tags.  
        If any piece of information cannot be recognized confidently, ignore it (do not include it in the output).

        • created_at: string  
        • raw_data: string  
        • items: array of objects, each with:  
            – value: string (normalized—e.g., phone in international format, emails lowercase, URLs without trailing slash, collapse duplicate spaces, and format names, company names, and addresses in title case)  
            – label: string    // one of: "name", "company_name", "address", "phone", "email", "social", "url", "job_title"  
            – metadata: string  // e.g. "order:1;type:first" or other details  

        For each item in “items”:  
          • If it’s a person’s name, set  
              – label = "name"  
              – metadata = "order:<position>;type:<first|last|other>"  
                (e.g. "order:1;type:first" for the first name, "order:2;type:last" for the surname, "order:3;type:other" for any middle names)  
          • If it’s a company, set  
              – label = "company_name"  
              – metadata can include additional company info (e.g. registration number)  
          • If it’s a job title or role, set  
              – label = "job_title"  
              – metadata can include department or level (e.g. "department:Marketing")  
          • If it’s an address, set  
              – label = "address"  
              – metadata can include geolocation, suite number, etc.  

        The “items” array should include, where present:  
          – person name(s)  
          – job title / company role  
          – company name  
          – phone number(s) (office, cell, fax)  
          – email address  
          – social network links  
          – website URL  
          – mailing address  

        • tags: array of strings derived by:  
          – analyzing the person’s or company’s area of work  
          – extracting the phone number’s country (from the country code)  
          – extracting the email provider  

        Text:  
        \(text)
        """

        
        // Perform the API call asynchronously.
        Task {
            do {
                // Generate content using the prompt.
                let response = try await model.generateContent(prompt)
                
                // Ensure the response contains text.
                guard let responseText = response.text else {
                    print("No response text received from Gemini API.")
                    completion(nil)
                    return
                }
                
                // Convert the response text to Data.
                guard let data = responseText.data(using: .utf8) else {
                    print("Failed to convert response text to Data.")
                    completion(nil)
                    return
                }
                
                // Parse the JSON data into a dictionary.
                let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
                completion(json)
                
            } catch {
                // Handle any errors during the API call.
                print("Error during Gemini API call: \(error.localizedDescription)")
                completion(nil)
            }
        }
    }
}
