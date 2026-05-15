import UIKit
import Vision

func extractTextFromImageBase64(_ base64: String) -> String? {
    guard let data = Data(base64Encoded: base64),
          let image = UIImage(data: data),
          let cgImage = image.cgImage else { return nil }

    var recognized = ""
    let request = VNRecognizeTextRequest { request, error in
        if let results = request.results as? [VNRecognizedTextObservation] {
            recognized = results.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        }
    }
    request.recognitionLevel = .accurate
    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    do {
        try handler.perform([request])
    } catch {
        return nil
    }
    return recognized
}
