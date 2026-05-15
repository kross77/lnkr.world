import SwiftUI
import Vision
import VisionKit

struct ImageGridView: View {
    // Sample data: array of image names or URLs
    let images: [UIImage] = (1...16).compactMap { UIImage(named: "card\($0)") }
    @Namespace private var animationNamespace

    let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(images.indices, id: \ .self) { index in
                        let image = images[index]
                        NavigationLink(destination: CardDetailView(image: image, namespace: animationNamespace)) {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: UIScreen.main.bounds.width / 4 - 12,
                                       height: UIScreen.main.bounds.width / 4 - 12)
                                .clipped()
                                .cornerRadius(8)
                                .matchedGeometryEffect(id: index, in: animationNamespace)
                        }
                    }
                }
                .padding(8)
            }
            .navigationTitle("Business Cards")
        }
    }
}

struct CardDetailView: View {
    let image: UIImage
    var namespace: Namespace.ID

    @State private var recognizedText: String = "Scanning..."
    @State private var isShowingScanner = false

    var body: some View {
        VStack {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .matchedGeometryEffect(id: image.hashValue, in: namespace)
                .onAppear {
                    recognizeText(from: image)
                }
                .frame(maxWidth: .infinity)

            ScrollView {
                Text(recognizedText)
                    .padding()
            }

            Button(action: { isShowingScanner = true }) {
                Label("Rescan Card", systemImage: "camera.viewfinder")
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .padding([.leading, .trailing, .bottom])
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isShowingScanner) {
            DocumentScannerView { scannedImage in
                isShowingScanner = false
                recognizeText(from: scannedImage)
            }
        }
    }

    private func recognizeText(from image: UIImage) {
        recognizedText = "Scanning..."

        guard let cgImage = image.cgImage else {
            recognizedText = "Failed to convert image."
            return
        }

        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNRecognizeTextRequest { request, error in
            if let err = error {
                recognizedText = "Error: \(err.localizedDescription)"
                return
            }
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                recognizedText = "No text found."
                return
            }
            let fullText = observations.compactMap { obs in
                obs.topCandidates(1).first?.string
            }.joined(separator: "\n")
            DispatchQueue.main.async {
                recognizedText = fullText
            }
        }
        request.recognitionLevel = .accurate

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try requestHandler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    recognizedText = "Failed to perform text recognition."
                }
            }
        }
    }
}

// Wrapper for VisionKit's document camera in SwiftUI
struct DocumentScannerView: UIViewControllerRepresentable {
    var completion: (UIImage) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScannerView

        init(parent: DocumentScannerView) {
            self.parent = parent
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            controller.dismiss(animated: true)
            guard scan.pageCount > 0 else { return }
            let image = scan.imageOfPage(at: 0)
            parent.completion(image)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            controller.dismiss(animated: true)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFailWithError error: Error) {
            controller.dismiss(animated: true)
        }
    }
}

struct ImageGridWithDetail_Previews: PreviewProvider {
    static var previews: some View {
        ImageGridView()
    }
}
