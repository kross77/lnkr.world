import SwiftUI
import AVFoundation
import Vision

// MARK: - Детект результат (без углов — т.к. CAShapeLayer рисует рамку внутри контроллера)
struct Scan8DetectionResult {
    let log: String
    let loadPercent: Double
    let isGood: Bool?
}

// MARK: - SwiftUI-обертка для камеры
struct Scan8CameraPreview: UIViewControllerRepresentable {
    var detectionFrequency: Double
    var onDetection: (Scan8DetectionResult) -> Void

    func makeUIViewController(context: Context) -> Scan8CameraController {
        let vc = Scan8CameraController()
        vc.detectionFrequency = detectionFrequency
        vc.onDetection = onDetection
        return vc
    }

    func updateUIViewController(_ vc: Scan8CameraController, context: Context) {
        vc.detectionFrequency = detectionFrequency
    }
}

// MARK: - Основное вью
struct Scan8LiveCardScanView: View {
    @State private var detectionFrequency: Double = 3
    @State private var logs: [String] = []
    @State private var loadPercent: Double = 0
    @State private var isGood: Bool? = nil

    var body: some View {
        VStack(spacing: 12) {
            Scan8CameraPreview(
                detectionFrequency: detectionFrequency,
                onDetection: { result in
                    logs.insert(result.log, at: 0)
                    loadPercent = result.loadPercent
                    isGood = result.isGood
                }
            )
            .frame(height: 300)
            HStack {
                Text("Частота: \(Int(detectionFrequency))/сек")
                Slider(value: $detectionFrequency, in: 1...15, step: 1)
            }
            Text("Загрузка: \(Int(loadPercent))%")
            ScrollView {
                ForEach(logs.prefix(10), id: \.self) { Text($0).font(.caption) }
            }.frame(maxHeight: 120)
        }
        .padding()
    }
}

// MARK: - Контроллер камеры с CAShapeLayer-рамкой
class Scan8CameraController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    var captureSession = AVCaptureSession()
    var previewLayer: AVCaptureVideoPreviewLayer!
    var videoOutput = AVCaptureVideoDataOutput()
    var shapeLayer = CAShapeLayer()
    var onDetection: ((Scan8DetectionResult) -> Void)?
    var detectionFrequency: Double = 3
    var lastAnalysis: TimeInterval = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        setupSession()
        setupPreview()
        setupShapeLayer()
        captureSession.startRunning()
    }

    func setupSession() {
        captureSession.sessionPreset = .photo
        guard let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: cam) else { return }
        captureSession.addInput(input)
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
        captureSession.addOutput(videoOutput)
    }

    func setupPreview() {
        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)
    }

    func setupShapeLayer() {
        shapeLayer.strokeColor = UIColor.green.cgColor
        shapeLayer.fillColor = UIColor.clear.cgColor
        shapeLayer.lineWidth = 3
        view.layer.addSublayer(shapeLayer)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer.frame = view.bounds
        shapeLayer.frame = view.bounds
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = Date().timeIntervalSince1970
        let minInterval = 1.0 / detectionFrequency
        guard now - lastAnalysis > minInterval else { return }
        lastAnalysis = now

        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        process(buffer: buffer)
    }

    func process(buffer: CVImageBuffer) {
        let request = VNDetectRectanglesRequest(completionHandler: { request, _ in
            DispatchQueue.main.async {
                guard let rect = (request.results as? [VNRectangleObservation])?.first else {
                    self.shapeLayer.path = nil
                    self.onDetection?(Scan8DetectionResult(log: "Визитка не найдена", loadPercent: 0, isGood: nil))
                    return
                }
                let area = rect.boundingBox.width * rect.boundingBox.height
                let goodArea = area > 0.4
                let color = goodArea ? UIColor.green.cgColor : UIColor.red.cgColor
                self.shapeLayer.strokeColor = color
                self.draw(rect: rect)
                self.onDetection?(Scan8DetectionResult(
                    log: goodArea ? "Хорошая визитка" : "Слишком маленькая визитка",
                    loadPercent: 0,
                    isGood: goodArea
                ))
            }
        })
        request.maximumObservations = 1
        try? VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up).perform([request])
    }

    func draw(rect: VNRectangleObservation) {
        guard let preview = previewLayer else { return }
        let points = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft]
        let cgPoints = points.map { preview.layerPointConverted(fromCaptureDevicePoint: $0) }
        let path = UIBezierPath()
        path.move(to: cgPoints[0])
        path.addLine(to: cgPoints[1])
        path.addLine(to: cgPoints[2])
        path.addLine(to: cgPoints[3])
        path.close()
        shapeLayer.path = path.cgPath
    }
}
