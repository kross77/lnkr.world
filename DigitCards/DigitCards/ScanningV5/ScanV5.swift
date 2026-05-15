import SwiftUI
import AVFoundation
import Vision
import CoreImage

struct Scan5ContentView: View {
    @State private var showCamera = false

    var body: some View {
        VStack(spacing: 30) {
            Button("Открыть камеру") {
                showCamera = true
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            Scan5LiveCameraView { image in
                showCamera = false
                // Тут можно что-то делать с финальным фото, если надо
            }
        }
    }
}

struct Scan5LiveCameraView: UIViewControllerRepresentable {
    var onCapture: (UIImage?) -> Void

    func makeCoordinator() -> Scan5CameraCoordinator {
        Scan5CameraCoordinator(self)
    }

    func makeUIViewController(context: Context) -> Scan5LiveCameraViewController {
        let vc = Scan5LiveCameraViewController()
        vc.onCapture = onCapture
        return vc
    }

    func updateUIViewController(_ uiViewController: Scan5LiveCameraViewController, context: Context) {}
}

class Scan5LiveCameraViewController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate, AVCapturePhotoCaptureDelegate {
    var captureSession: AVCaptureSession!
    var previewLayer: AVCaptureVideoPreviewLayer!
    var photoOutput: AVCapturePhotoOutput!
    var videoOutput: AVCaptureVideoDataOutput!
    var ciContext = CIContext()
    var onCapture: ((UIImage?) -> Void)?

    // Для отображения инфо поверх камеры
    let statusLabel = UILabel()
    let snapButton = UIButton(type: .system)
    var lastAnalysisTime = Date()
    var isProcessing = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        captureSession = AVCaptureSession()
        captureSession.sessionPreset = .photo

        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              captureSession.canAddInput(videoInput) else {
            onCapture?(nil)
            return
        }
        captureSession.addInput(videoInput)

        photoOutput = AVCapturePhotoOutput()
        guard captureSession.canAddOutput(photoOutput) else {
            onCapture?(nil)
            return
        }
        captureSession.addOutput(photoOutput)

        videoOutput = AVCaptureVideoDataOutput()
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String : kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "scan5.camera.video.queue"))
        guard captureSession.canAddOutput(videoOutput) else {
            onCapture?(nil)
            return
        }
        captureSession.addOutput(videoOutput)

        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.layer.bounds
        view.layer.addSublayer(previewLayer)

        // Status label overlay
        statusLabel.text = "Ищем визитку..."
        statusLabel.textAlignment = .center
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        statusLabel.textColor = .white
        statusLabel.font = UIFont.boldSystemFont(ofSize: 22)
        statusLabel.layer.cornerRadius = 12
        statusLabel.clipsToBounds = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 30),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 200),
            statusLabel.heightAnchor.constraint(equalToConstant: 46),
        ])

        // Snap button overlay
        snapButton.setTitle("Сделать снимок", for: .normal)
        snapButton.backgroundColor = UIColor.white.withAlphaComponent(0.7)
        snapButton.layer.cornerRadius = 12
        snapButton.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        snapButton.addTarget(self, action: #selector(capturePhoto), for: .touchUpInside)
        snapButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(snapButton)
        NSLayoutConstraint.activate([
            snapButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            snapButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            snapButton.widthAnchor.constraint(equalToConstant: 180),
            snapButton.heightAnchor.constraint(equalToConstant: 54),
        ])

        captureSession.startRunning()
    }

    // MARK: Live analysis

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        // Не чаще 7 раз в секунду анализируем
        guard !isProcessing, Date().timeIntervalSince(lastAnalysisTime) > 0.13 else { return }
        isProcessing = true
        lastAnalysisTime = Date()

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            isProcessing = false
            return
        }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = ciContext
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            isProcessing = false
            return
        }
        let image = UIImage(cgImage: cgImage)
        scan5AnalyzeBusinessCard(image: image) { good, message in
            DispatchQueue.main.async {
                self.statusLabel.text = message
                self.statusLabel.backgroundColor = good ? UIColor.green.withAlphaComponent(0.7) : UIColor.black.withAlphaComponent(0.7)
                self.statusLabel.textColor = good ? .black : .white
                self.isProcessing = false
            }
        }
    }

    // MARK: Снимок

    @objc func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        captureSession.stopRunning()
        if let data = photo.fileDataRepresentation(),
           let image = UIImage(data: data) {
            onCapture?(image)
        } else {
            onCapture?(nil)
        }
        dismiss(animated: true)
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
}

// MARK: Анализ визитки и размытия

func scan5AnalyzeBusinessCard(image: UIImage, completion: @escaping (Bool, String) -> Void) {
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
            let isBlurry = scan5IsImageBlurry(image)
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

func scan5IsImageBlurry(_ image: UIImage) -> Bool {
    guard let cgImage = image.cgImage else { return false }
    let ciImage = CIImage(cgImage: cgImage)
    let filter = CIFilter(name: "CILaplacian") ?? CIFilter(name: "CIEdges")
    filter?.setValue(ciImage, forKey: kCIInputImageKey)
    guard let output = filter?.outputImage else { return false }
    let context = CIContext(options: nil)
    guard let outputCGImage = context.createCGImage(output, from: output.extent) else { return false }
    let outputUIImage = UIImage(cgImage: outputCGImage)
    guard let pixelData = outputUIImage.cgImage?.dataProvider?.data as Data? else { return false }
    let variance = scan5VarianceOfData(pixelData)
    return variance < 100
}

func scan5VarianceOfData(_ data: Data) -> Double {
    let pixels = data.map { Double($0) }
    guard !pixels.isEmpty else { return 0 }
    let mean = pixels.reduce(0, +) / Double(pixels.count)
    let variance = pixels.reduce(0) { $0 + pow($1 - mean, 2) } / Double(pixels.count)
    return variance
}

class Scan5CameraCoordinator: NSObject {
    let parent: Scan5LiveCameraView
    init(_ parent: Scan5LiveCameraView) { self.parent = parent }
}
