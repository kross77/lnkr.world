import SwiftUI
import AVFoundation
import Roboflow
import Combine

// MARK: - DetectionResult Model
struct DetectionResult: Identifiable {
    let id = UUID()
    let className: String
    let confidence: Double
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat
}

// MARK: - Observable for Results
class DetectionResultsObservable: ObservableObject {
    @Published var results: [DetectionResult] = []
}

// MARK: - SwiftUI Camera+Panel Layout
struct CameraWithDetectionsPanel: View {
    @StateObject var detectionResults = DetectionResultsObservable()

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // Camera preview (2/3)
                BusinessCardDetectorView(detectionResults: detectionResults)
                    .frame(height: geometry.size.height * 2 / 3)
                    .clipped()

                // Panel (1/3)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Detected Fields")
                        .font(.headline)
                        .padding([.top, .leading])
                    if detectionResults.results.isEmpty {
                        Text("No detections yet")
                            .foregroundColor(.gray)
                            .padding(.leading)
                    }
                    List(detectionResults.results) { detection in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(detection.className) (\(String(format: "%.2f", detection.confidence)))")
                                .font(.system(size: 15, weight: .bold))
                            Text("x: \(Int(detection.x)), y: \(Int(detection.y)), width: \(Int(detection.width)), height: \(Int(detection.height))")
                                .font(.system(size: 13))
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 2)
                    }
                    .listStyle(.plain)
                }
                .frame(height: geometry.size.height / 3)
                .background(.ultraThinMaterial)
            }
        }
        .edgesIgnoringSafeArea(.all)
    }
}

// MARK: - UIViewControllerRepresentable for Camera
struct BusinessCardDetectorView: UIViewControllerRepresentable {
    @ObservedObject var detectionResults: DetectionResultsObservable

    func makeUIViewController(context: Context) -> BusinessCardDetectorViewController {
        let vc = BusinessCardDetectorViewController()
        vc.detectionResults = detectionResults
        return vc
    }
    func updateUIViewController(_ uiViewController: BusinessCardDetectorViewController, context: Context) {}
}

// MARK: - Camera ViewController (No overlays)
class BusinessCardDetectorViewController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let apiKey = "XEJ5bZZQgoalCc8fC6Pp"
    private let modelName = "business-card-sg7cv"
    private let modelVersion: Int = 1

    private var rf: RoboflowMobile?
    private var model: RFObjectDetectionModel?
    private let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private var previewLayer: AVCaptureVideoPreviewLayer?

    // Observable to push results to SwiftUI
    var detectionResults: DetectionResultsObservable? = nil

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupCamera()
        setupRoboflow()
    }

    private func setupRoboflow() {
        rf = RoboflowMobile(apiKey: apiKey)
        rf?.load(model: modelName, modelVersion: modelVersion) { [weak self] loadedModel, error, name, type in
            if let error = error {
                print("Error loading Roboflow model:", error.localizedDescription)
            } else if let loadedModel = loadedModel as? RFObjectDetectionModel {
                loadedModel.configure(threshold: 0.5, overlap: 0.3, maxObjects: 5)
                self?.model = loadedModel
                print("Roboflow model loaded!")
            } else {
                print("Loaded model is not an object detection model")
            }
        }
    }

    private func setupCamera() {
        session.sessionPreset = .high
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            print("Cannot access camera")
            return
        }
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if session.canAddInput(input) { session.addInput(input) }
            videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
            if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }
        } catch {
            print("Error setting up camera input:", error)
        }

        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer?.videoGravity = .resizeAspectFill
        previewLayer?.frame = view.bounds
        if let previewLayer = previewLayer {
            view.layer.insertSublayer(previewLayer, at: 0)
        }
        session.startRunning()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let model = model else { return }

        model.detect(pixelBuffer: pixelBuffer) { [weak self] detections, error in
            if let detections = detections {
                DispatchQueue.main.async {
                    self?.updateDetectionResults(detections)
                }
            }
        }
    }

    private func updateDetectionResults(_ detections: [RFObjectDetectionPrediction]) {
        // Use model input size from your Roboflow dashboard (adjust if needed!)
        let modelInputWidth: CGFloat = 1280
        let modelInputHeight: CGFloat = 720

        var newResults: [DetectionResult] = []
        for detection in detections {
            let values = detection.getValues()
            let x = CGFloat(values["x"] as? Float ?? 0)
            let y = CGFloat(values["y"] as? Float ?? 0)
            let width = CGFloat(values["width"] as? Float ?? 0)
            let height = CGFloat(values["height"] as? Float ?? 0)
            let className = values["class"] as? String ?? ""
            let confidence = values["confidence"] as? Double ?? 0.0
            newResults.append(DetectionResult(className: className, confidence: confidence, x: x, y: y, width: width, height: height))
        }
        detectionResults?.results = newResults
    }
}
