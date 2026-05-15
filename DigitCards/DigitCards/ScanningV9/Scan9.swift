import SwiftUI
import AVFoundation
import Vision

struct Scan9DetectionResult {
    let log: String
    let loadPercent: Double
    let isGood: Bool?
}

struct Scan9CameraPreview: UIViewControllerRepresentable {
    var detectionFrequency: Double
    var onDetection: (Scan9DetectionResult) -> Void

    func makeUIViewController(context: Context) -> Scan9CameraController {
        let vc = Scan9CameraController()
        vc.detectionFrequency = detectionFrequency
        vc.onDetection = onDetection
        return vc
    }

    func updateUIViewController(_ vc: Scan9CameraController, context: Context) {
        vc.detectionFrequency = detectionFrequency
    }
}

struct Scan9LiveCardScanView: View {
    @State private var detectionFrequency: Double = 3
    @State private var logs: [String] = []
    @State private var loadPercent: Double = 0
    @State private var isGood: Bool? = nil

    var body: some View {
        VStack(spacing: 12) {
            Scan9CameraPreview(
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

class Scan9CameraController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    var captureSession = AVCaptureSession()
    var previewLayer: AVCaptureVideoPreviewLayer!
    var videoOutput = AVCaptureVideoDataOutput()
    var shapeLayer = CAShapeLayer()
    var characterLayer = CAShapeLayer()
    var onDetection: ((Scan9DetectionResult) -> Void)?
    var detectionFrequency: Double = 3
    var lastAnalysis: TimeInterval = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        setupSession()
        setupPreview()
        setupShapeLayer()
        setupCharacterLayer()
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
    func setupCharacterLayer() {
        characterLayer.strokeColor = UIColor.red.cgColor
        characterLayer.fillColor = UIColor.clear.cgColor
        characterLayer.lineWidth = 1.2
        view.layer.addSublayer(characterLayer)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer.frame = view.bounds
        shapeLayer.frame = view.bounds
        characterLayer.frame = view.bounds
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
                    self.characterLayer.path = nil
                    self.onDetection?(Scan9DetectionResult(log: "Визитка не найдена", loadPercent: 0, isGood: nil))
                    return
                }
                let area = rect.boundingBox.width * rect.boundingBox.height
                let goodArea = area > 0.4
                self.draw(rect: rect)
                self.scan9ExtractCharacters(in: buffer) { hasText, text, charRects in
                    let good = goodArea && hasText
                    DispatchQueue.main.async {
                        self.shapeLayer.strokeColor = good ? UIColor.green.cgColor : UIColor.red.cgColor
                        self.drawCharacters(charRects)
                        let log: String
                        if !goodArea {
                            log = "Слишком маленькая визитка"
                        } else if !hasText {
                            log = "Нет текста на визитке"
                        } else {
                            log = "Текст: \(text)\nСимволов: \(charRects.count)"
                        }
                        self.onDetection?(Scan9DetectionResult(
                            log: log,
                            loadPercent: 0,
                            isGood: good
                        ))
                    }
                }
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

    func drawCharacters(_ charRects: [CGRect]) {
        guard let preview = previewLayer else { return }
        let fullSize = preview.frame.size
        let path = UIBezierPath()
        for rect in charRects {
            let x = rect.origin.x * fullSize.width
            let y = (1 - rect.origin.y - rect.size.height) * fullSize.height
            let w = rect.width * fullSize.width
            let h = rect.height * fullSize.height
            path.append(UIBezierPath(rect: CGRect(x: x, y: y, width: w, height: h)))
        }
        characterLayer.path = path.cgPath
    }

    // MARK: - Исправленный character detection
    func scan9ExtractCharacters(in imageBuffer: CVImageBuffer, completion: @escaping (Bool, String, [CGRect]) -> Void) {
        let request = VNRecognizeTextRequest { request, error in
            guard let results = request.results as? [VNRecognizedTextObservation], error == nil else {
                completion(false, "", [])
                return
            }
            var allText = ""
            var allCharRects: [CGRect] = []
            for observation in results {
                guard let candidate = observation.topCandidates(1).first else { continue }
                allText += candidate.string + " "
                let str = candidate.string
                for i in str.indices {
                    let charRange = i..<str.index(after: i)
                    if let box = try? candidate.boundingBox(for: charRange) {
                        allCharRects.append(box.boundingBox)
                    }
                }
            }
            completion(!allText.isEmpty, allText, allCharRects)
        }
        request.recognitionLevel = VNRequestTextRecognitionLevel.fast
        request.recognitionLanguages = ["en", "ru"]
        let handler = VNImageRequestHandler(cvPixelBuffer: imageBuffer, orientation: .up, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            try? handler.perform([request])
        }
    }
}
