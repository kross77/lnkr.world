import SwiftUI
import PhotosUI
import Vision
import CoreImage

struct Scan4ContentView: View {
    @State private var showPicker = false
    @State private var selectedImage: UIImage?
    @State private var analysisResult: String?

    var body: some View {
        VStack(spacing: 20) {
            if let image = selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
            }
            if let result = analysisResult {
                Text(result)
                    .font(.headline)
                    .foregroundColor(result.contains("хорошо") ? .green : .red)
            }
            Button("Выбрать фото визитки") {
                showPicker = true
            }
        }
        .sheet(isPresented: $showPicker) {
            Scan4PhotoPicker(image: $selectedImage) { image in
                if let image = image {
                    scan4AnalyzeBusinessCard(image: image) { good, message in
                        DispatchQueue.main.async {
                            self.analysisResult = message
                        }
                    }
                }
            }
        }
        .padding()
    }
}

struct Scan4PhotoPicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    var onPicked: (UIImage?) -> Void

    func makeCoordinator() -> Scan4Coordinator {
        Scan4Coordinator(self)
    }
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    class Scan4Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: Scan4PhotoPicker
        init(_ parent: Scan4PhotoPicker) { self.parent = parent }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
                parent.onPicked(nil)
                return
            }
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                DispatchQueue.main.async {
                    if let uiImage = object as? UIImage {
                        self.parent.image = uiImage
                        self.parent.onPicked(uiImage)
                    } else {
                        self.parent.onPicked(nil)
                    }
                }
            }
        }
    }
}

// MARK: - Анализ изображения

func scan4AnalyzeBusinessCard(image: UIImage, completion: @escaping (Bool, String) -> Void) {
    guard let cgImage = image.cgImage else {
        completion(false, "Изображение не удалось обработать")
        return
    }
    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    let rectangleRequest = VNDetectRectanglesRequest { request, error in
        if let results = request.results as? [VNRectangleObservation], let card = results.first {
            let cardArea = card.boundingBox.width * card.boundingBox.height
            if cardArea < 0.4 {
                completion(false, "Визитка слишком маленькая или не полностью в кадре")
                return
            }
            // Проверка на размытие через Core Image
            let isBlurry = scan4IsImageBlurry(image)
            if isBlurry {
                completion(false, "Изображение размыто")
            } else {
                completion(true, "Визитка видна хорошо")
            }
        } else {
            completion(false, "Визитка не найдена")
        }
    }
    rectangleRequest.maximumObservations = 1
    rectangleRequest.minimumAspectRatio = 0.5
    rectangleRequest.maximumAspectRatio = 2.0
    try? handler.perform([rectangleRequest])
}

/// Простая эвристика: изображение считается размытым, если дисперсия лапласиана низкая
func scan4IsImageBlurry(_ image: UIImage) -> Bool {
    guard let cgImage = image.cgImage else { return false }
    let ciImage = CIImage(cgImage: cgImage)
    let filter = CIFilter(name: "CILaplacian") ?? CIFilter(name: "CIEdges")
    filter?.setValue(ciImage, forKey: kCIInputImageKey)
    guard let output = filter?.outputImage else { return false }
    let context = CIContext(options: nil)
    guard let outputCGImage = context.createCGImage(output, from: output.extent) else { return false }
    let outputUIImage = UIImage(cgImage: outputCGImage)
    guard let pixelData = outputUIImage.cgImage?.dataProvider?.data as Data? else { return false }
    let variance = scan4VarianceOfData(pixelData)
    return variance < 100 // эмпирически: меньше — размыто
}

func scan4VarianceOfData(_ data: Data) -> Double {
    let pixels = data.map { Double($0) }
    guard !pixels.isEmpty else { return 0 }
    let mean = pixels.reduce(0, +) / Double(pixels.count)
    let variance = pixels.reduce(0) { $0 + pow($1 - mean, 2) } / Double(pixels.count)
    return variance
}
