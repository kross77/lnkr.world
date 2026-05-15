//
//  BusinessCardAnalyzerQueue.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//

import Foundation
import SwiftUI
import SwiftData


class BusinessCardAnalyzerQueue {
    static let shared = BusinessCardAnalyzerQueue()
    private let queue: OperationQueue

    private init() {
        queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1 // Serial queue
    }

    func analyze(card: Card, completion: @escaping (Result<String, Error>) -> Void) {
        queue.addOperation {
            let semaphore = DispatchSemaphore(value: 0)
            guard let imageBase64 = card.imageBase64 else {
                completion(.failure(NSError(domain: "BusinessCardAnalyzerQueue", code: 0, userInfo: [NSLocalizedDescriptionKey: "Image data is missing"])))
                semaphore.signal()
                return
            }
            card.state = .analyzing
            let useOCR = UserDefaults.standard.bool(forKey: "useVisionOCR")
            if useOCR, let text = extractTextFromImageBase64(imageBase64) {
                analyzeBusinessCardText(text: text) { result in
                    completion(result)
                    semaphore.signal()
                }
            } else {
                analyzeBusinessCardImage(imageBase64: imageBase64) { result in
                    completion(result)
                    semaphore.signal()
                }
            }
            semaphore.wait()
        }
    }
}
