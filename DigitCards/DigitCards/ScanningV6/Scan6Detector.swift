import SwiftUI
import AVFoundation
import Vision
import CoreImage

struct Scan6DetectorView: View {
    @State private var previews: [UIImage] = []
    @State private var showGallery = false
    @State private var selectedPreviewIndex: Int? = nil

    var body: some View {
        ZStack {
            Scan6CameraPreview { newPreview in
                if let new = newPreview,
                   !Scan6PreviewGalleryHelper.isSimilar(to: new, in: previews),
                   previews.count < 3 {
                    previews.append(new)
                }
            }
            VStack {
                Spacer()
                if !previews.isEmpty {
                    HStack(spacing: 18) {
                        ForEach(previews.indices, id: \.self) { idx in
                            Button(action: {
                                selectedPreviewIndex = idx
                                showGallery = true
                            }) {
                                Image(uiImage: previews[idx])
                                    .resizable()
                                    .aspectRatio(1.75, contentMode: .fill)
                                    .frame(width: 180, height: 100)
                                    .cornerRadius(16)
                                    .shadow(radius: 3)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .cornerRadius(20)
                    .padding(.bottom, 24)
                }
            }
        }
        .sheet(isPresented: $showGallery) {
            if let idx = selectedPreviewIndex {
                Scan6PreviewGalleryView(images: previews, initialIndex: idx) { selected in
                    showGallery = false
                    // Коллбек выбранного
                }
            }
        }
    }
}

// MARK: - Camera & detection

struct Scan6CameraPreview: UIViewControllerRepresentable {
    var onNewPreview: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> Scan6CameraVC {
        let vc = Scan6CameraVC()
        vc.onNewPreview = onNewPreview
        return vc
    }
    func updateUIViewController(_ uiViewController: Scan6CameraVC, context: Context) {}
}

class Scan6CameraVC: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    var session: AVCaptureSession!
    var previewLayer: AVCaptureVideoPreviewLayer!
    var videoOutput: AVCaptureVideoDataOutput!
    var ciContext = CIContext()
    var onNewPreview: ((UIImage?) -> Void)?
    var lastCardHash: [UInt8]? = nil
    var lastTime: Date = Date()

    override func viewDidLoad() {
        super.viewDidLoad()
        session = AVCaptureSession()
        session.sessionPreset = .high // Качественнее стрим
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }
        session.addInput(input)

        videoOutput = AVCaptureVideoDataOutput()
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "scan6.camera.video"))
        guard session.canAddOutput(videoOutput) else { return }
        session.addOutput(videoOutput)

        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.layer.bounds
        view.layer.addSublayer(previewLayer)
        session.startRunning()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard Date().timeIntervalSince(lastTime) > 0.15 else { return }
        lastTime = Date()

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        let image = UIImage(cgImage: cgImage).scan6FixOrientation()
        Scan6Detector.detectCard(image: image) { [weak self] isGood, _, card in
            guard let self = self, isGood, let card = card else { return }
            if let preview = Scan6Detector.perspectiveCropCard(from: image, rect: card) {
                // Проверка на отличия 15%
                let newHash = preview.scan6FastHash()
                if let last = self.lastCardHash, let newHash = newHash,
                   scan6HammingDistance(last, newHash) < Int(Double(newHash.count) * 0.15) {
                    return // слишком похоже, не добавляем
                }
                self.lastCardHash = newHash
                DispatchQueue.main.async {
                    self.onNewPreview?(preview)
                }
            }
        }
    }
}

// MARK: - Detection helpers

enum Scan6Detector {
    static func detectCard(image: UIImage, completion: @escaping (Bool, String, VNRectangleObservation?) -> Void) {
        guard let cgImage = image.cgImage else { completion(false, "fail", nil); return }
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let req = VNDetectRectanglesRequest { req, _ in
            if let card = (req.results as? [VNRectangleObservation])?.first {
                let area = card.boundingBox.width * card.boundingBox.height
                if area < 0.4 {
                    completion(false, "Слишком мелко", card)
                } else if isBlurry(image) {
                    completion(false, "Размыто", card)
                } else {
                    completion(true, "Ок", card)
                }
            } else {
                completion(false, "Не найдено", nil)
            }
        }
        req.maximumObservations = 1
        req.minimumAspectRatio = 0.5
        req.maximumAspectRatio = 2.0
        try? handler.perform([req])
    }

    /// Перспективная обрезка с учетом ориентации
    static func perspectiveCropCard(from image: UIImage, rect: VNRectangleObservation) -> UIImage? {
        let fixedImage = image.scan6FixOrientation()
        guard let cgImage = fixedImage.cgImage else { return nil }
        let w = CGFloat(cgImage.width)
        let h = CGFloat(cgImage.height)
        func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * w, y: (1 - p.y) * h) }
        let ciImage = CIImage(cgImage: cgImage)
        let filter = CIFilter(name: "CIPerspectiveCorrection")!
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgPoint: point(rect.topLeft)), forKey: "inputTopLeft")
        filter.setValue(CIVector(cgPoint: point(rect.topRight)), forKey: "inputTopRight")
        filter.setValue(CIVector(cgPoint: point(rect.bottomLeft)), forKey: "inputBottomLeft")
        filter.setValue(CIVector(cgPoint: point(rect.bottomRight)), forKey: "inputBottomRight")
        guard let output = filter.outputImage else { return nil }
        let context = CIContext(options: nil)
        guard let outputCGImage = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: outputCGImage)
    }

    static func isBlurry(_ image: UIImage) -> Bool {
        guard let cgImage = image.cgImage else { return false }
        let ciImage = CIImage(cgImage: cgImage)
        let filter = CIFilter(name: "CILaplacian") ?? CIFilter(name: "CIEdges")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        guard let output = filter?.outputImage else { return false }
        let context = CIContext(options: nil)
        guard let outputCGImage = context.createCGImage(output, from: output.extent) else { return false }
        let outputUIImage = UIImage(cgImage: outputCGImage)
        guard let pixelData = outputUIImage.cgImage?.dataProvider?.data as Data? else { return false }
        let variance = varianceOfData(pixelData)
        return variance < 100
    }

    static func varianceOfData(_ data: Data) -> Double {
        let pixels = data.map { Double($0) }
        guard !pixels.isEmpty else { return 0 }
        let mean = pixels.reduce(0, +) / Double(pixels.count)
        let variance = pixels.reduce(0) { $0 + pow($1 - mean, 2) } / Double(pixels.count)
        return variance
    }
}

// MARK: - Fix image orientation

extension UIImage {
    func scan6FixOrientation() -> UIImage {
        guard imageOrientation != .up else { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let normalizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return normalizedImage ?? self
    }
}
