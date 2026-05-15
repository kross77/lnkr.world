import SwiftUI
import UIKit
import AVFoundation
import Vision

// MARK: - State

enum CameraState: Equatable {
    case scanning
    case cardDetected(type: String, value: String)

    static func == (lhs: CameraState, rhs: CameraState) -> Bool {
        switch (lhs, rhs) {
        case (.scanning, .scanning):
            return true
        case (.cardDetected(let lt, let lv), .cardDetected(let rt, let rv)):
            return lt == rt && lv == rv
        default:
            return false
        }
    }
}

struct AnimatedCameraButton: View {
    let state: CameraState
    let action: () -> Void

    @State private var animatePulse = false
    @State private var showCheck = false

    private var isScanning: Bool {
        if case .scanning = state { return true }
        return false
    }
    private var isCardDetected: Bool {
        if case .cardDetected = state { return true }
        return false
    }
    private var detectedTypeText: String? {
        if case .cardDetected(let type, _) = state { return type }
        return nil
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .stroke(lineWidth: 6)
                    .foregroundColor(isCardDetected ? .green : .white.opacity(0.8))
                    .frame(width: 76, height: 76)
                    .scaleEffect(isScanning && animatePulse ? 1.12 : 1.0)
                    .shadow(color: .black.opacity(0.25), radius: 8, y: 2)
                Circle()
                    .fill(isCardDetected ? Color.green : Color.white)
                    .frame(width: 60, height: 60)
                    .overlay(
                        Group {
                            if isScanning {
                                Image(systemName: "camera")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.gray)
                                    .scaleEffect(animatePulse ? 1.12 : 1)
                                    .animation(.easeInOut(duration: 0.25), value: animatePulse)
                            }
                            if isCardDetected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.white)
                                    .scaleEffect(showCheck ? 1 : 0.5)
                                    .opacity(showCheck ? 1 : 0)
                                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: showCheck)
                            }
                        }
                    )
            }
            .frame(width: 80, height: 80)
        }
        // <-- No .disabled() at all!
        .onChange(of: state) { newState in
            if case .scanning = newState {
                animatePulse = true
                showCheck = false
            } else if case .cardDetected = newState {
                animatePulse = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    showCheck = true
                }
            }
        }
        .onAppear {
            if isScanning {
                animatePulse = true
            }
        }
        .animation(.easeInOut(duration: 0.15), value: animatePulse)
        .accessibilityLabel(isCardDetected ? "Save \(detectedTypeText ?? "card")" : "Take photo")
    }
}


// MARK: - UIKit Camera Controller

protocol ScannerCameraDelegate: AnyObject {
    func cameraDidCapture(_ image: UIImage)
    func cameraDidCancel()
    func cameraDidUpdate(state: CameraState)
}

class ScannerCameraViewController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let captureSession = AVCaptureSession()
    private var cameraPreviewLayer: AVCaptureVideoPreviewLayer!
    private let shapeLayer = CAShapeLayer()
    private var textLayers: [CATextLayer] = []
    private var frameCounter = 0
    private var lastBarcodeValue: String?
    private var photoOutput: AVCapturePhotoOutput!
    weak var delegate: ScannerCameraDelegate?
    private(set) var cameraState: CameraState = .scanning {
        didSet {
            delegate?.cameraDidUpdate(state: cameraState)
        }
    }
    private var currentTorchMode: Bool = false

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCaptureSession()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        cameraPreviewLayer.frame = view.bounds
        updateVideoOrientation()
    }
    
    private func updateVideoOrientation() {
        guard let connection = cameraPreviewLayer.connection else { return }
        if connection.isVideoOrientationSupported {
            switch UIDevice.current.orientation {
            case .portrait: connection.videoOrientation = .portrait
            case .portraitUpsideDown: connection.videoOrientation = .portraitUpsideDown
            case .landscapeLeft: connection.videoOrientation = .landscapeRight // front camera
            case .landscapeRight: connection.videoOrientation = .landscapeLeft // front camera
            default: connection.videoOrientation = .portrait
            }
        }
    }
    
    private func setupCaptureSession() {
        captureSession.sessionPreset = .photo
        guard let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: cam) else {
            print("❌ Unable to access back camera")
            return
        }
        captureSession.addInput(input)

        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
        captureSession.addOutput(videoOutput)

        photoOutput = AVCapturePhotoOutput()
        captureSession.addOutput(photoOutput)

        cameraPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        cameraPreviewLayer.videoGravity = .resizeAspectFill
        cameraPreviewLayer.connection?.videoOrientation = .portrait
        cameraPreviewLayer.frame = view.bounds
        view.layer.insertSublayer(cameraPreviewLayer, at: 0)

        shapeLayer.strokeColor = UIColor.yellow.cgColor
        shapeLayer.lineWidth = 2
        shapeLayer.fillColor = UIColor.clear.cgColor
        view.layer.addSublayer(shapeLayer)

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession.startRunning()
        }
    }

    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        if let device = AVCaptureDevice.default(for: .video), device.hasTorch, currentTorchMode {
            settings.flashMode = .on
        } else {
            settings.flashMode = .off
        }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func setTorch(on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
            currentTorchMode = on
        } catch {
            print("Torch could not be used")
        }
    }

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from _: AVCaptureConnection) {
        frameCounter += 1
        if frameCounter % 3 != 0 { return }
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let rectReq = VNDetectRectanglesRequest(completionHandler: rectangleHandler)
        let textReq = VNRecognizeTextRequest(completionHandler: textHandler)
        textReq.recognitionLevel = .accurate
        textReq.usesLanguageCorrection = true

        let barcodeReq = VNDetectBarcodesRequest(completionHandler: barcodeHandler)
        barcodeReq.symbologies = [.qr]

        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        try? handler.perform([rectReq, textReq, barcodeReq])
    }

    // MARK: - Vision Handlers

    private func rectangleHandler(_ request: VNRequest, _ error: Error?) {
        guard let rects = request.results as? [VNRectangleObservation], let _ = rects.first else {
            DispatchQueue.main.async {
                self.shapeLayer.path = nil
                self.clearTextLayers()
                self.cameraState = .scanning
            }
            return
        }
        // Rectangle detected; you can draw if you want
    }

    private func textHandler(_ request: VNRequest, _ error: Error?) {
        guard let results = request.results as? [VNRecognizedTextObservation] else { return }
        DispatchQueue.main.async {
            self.clearTextLayers()
            var foundType: String? = nil
            var foundValue: String? = nil
            results.forEach { obs in
                guard let s = obs.topCandidates(1).first?.string else { return }
                if s.isValidEmail {
                    foundType = "Email"
                    foundValue = s
                } else if s.isValidPhone {
                    foundType = "Phone"
                    foundValue = s
                }
            }
            if let type = foundType, let value = foundValue {
                self.cameraState = .cardDetected(type: type, value: value)
            } else {
                self.cameraState = .scanning
            }
        }
    }

    private func barcodeHandler(_ request: VNRequest, _ error: Error?) {
        guard let results = request.results as? [VNBarcodeObservation] else { return }
        results.forEach { obs in
            if let payload = obs.payloadStringValue,
               payload != lastBarcodeValue {
                lastBarcodeValue = payload
                DispatchQueue.main.async {
                    self.cameraState = .cardDetected(type: "QR", value: payload)
                }
            }
        }
    }

    // MARK: - Drawing & Overlay

    private func drawRectangle(_ rect: VNRectangleObservation) {
        let tl = cameraPreviewLayer.layerPointConverted(fromCaptureDevicePoint: rect.topLeft)
        let tr = cameraPreviewLayer.layerPointConverted(fromCaptureDevicePoint: rect.topRight)
        let bl = cameraPreviewLayer.layerPointConverted(fromCaptureDevicePoint: rect.bottomLeft)
        let br = cameraPreviewLayer.layerPointConverted(fromCaptureDevicePoint: rect.bottomRight)

        let path = UIBezierPath()
        path.move(to: tl)
        path.addLine(to: tr)
        path.addLine(to: br)
        path.addLine(to: bl)
        path.close()
        shapeLayer.path = path.cgPath
    }

    private func overlayText(_ text: String, boundingBox: CGRect) {
        let origin = CGPoint(x: boundingBox.minX, y: boundingBox.maxY)
        let point = cameraPreviewLayer.layerPointConverted(fromCaptureDevicePoint: origin)

        let tlayer = CATextLayer()
        tlayer.string = text
        tlayer.fontSize = 14
        tlayer.foregroundColor = UIColor.red.cgColor
        tlayer.frame = CGRect(x: point.x, y: point.y, width: 200, height: 24)
        tlayer.contentsScale = UIScreen.main.scale

        view.layer.addSublayer(tlayer)
        textLayers.append(tlayer)
    }

    private func clearTextLayers() {
        textLayers.forEach { $0.removeFromSuperlayer() }
        textLayers.removeAll()
    }
}

// MARK: - Photo Capture Delegate

extension ScannerCameraViewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let imageData = photo.fileDataRepresentation(),
           let image = UIImage(data: imageData) {
            delegate?.cameraDidCapture(image)
        }
    }
}

// MARK: - UIViewControllerRepresentable Bridge

struct ScannerCameraView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPhoto: (UIImage) -> Void
    @Binding var cameraState: CameraState
    @Binding var captureTrigger: Bool
    @Binding var flashOn: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> ScannerCameraViewController {
        let vc = ScannerCameraViewController()
        vc.delegate = context.coordinator
        context.coordinator.controller = vc
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerCameraViewController, context: Context) {
        if captureTrigger {
            uiViewController.capturePhoto()
            DispatchQueue.main.async { captureTrigger = false }
        }
        uiViewController.setTorch(on: flashOn)
    }

    class Coordinator: NSObject, ScannerCameraDelegate {
        var parent: ScannerCameraView
        weak var controller: ScannerCameraViewController?
        init(_ parent: ScannerCameraView) { self.parent = parent }
        func cameraDidCapture(_ image: UIImage) {
            parent.onPhoto(image)
            parent.isPresented = false
        }
        func cameraDidCancel() {
            parent.isPresented = false
        }
        func cameraDidUpdate(state: CameraState) {
            DispatchQueue.main.async {
                self.parent.cameraState = state
            }
        }
    }
}

struct ScannerContentView: View {
  
    @State private var showScanner = false
    @State private var lastPhoto: UIImage?
    @State private var cameraState: CameraState = .scanning
    @State private var triggerCapture = false
    @State private var flashOn = false
    
    @State private var jsonResult: String?           // <-- Add these
    @State private var errorMessage: String?
    

    func imageInfo(_ image: UIImage?) -> String? {
        guard let image = image,
              let data = image.jpegData(compressionQuality: 1.0) else { return nil }
        let sizeMB = Double(data.count) / (1024 * 1024)
        let width = Int(image.size.width * image.scale)
        let height = Int(image.size.height * image.scale)
        return "Resolution: \(width)x\(height), Size: \(String(format: "%.2f", sizeMB)) MB"
    }

    var body: some View {
        VStack(spacing: 20) {
            IconBouncyButton(iconName: "camera.viewfinder") {
                showScanner = true
            }
        }
        .onChange(of: lastPhoto) { img in
            print("Last photo changed: \(imageInfo(img))")
            guard let img else { return }
            if let base64 = img.toBase64() {
                do {
                    print("Image converted to base64 successfully")
                    let card = Card.create(imageBase64: base64)
                    print("Card created with ID:", card.id)
                    card.analyze()
                    let modelContext = sharedModelContainer.mainContext;
                    modelContext.insert(card)
                    print("Card analysis started")
                } catch {
                    print("Failed to create card:", error)
                }
            } else {
                errorMessage = "Failed to convert image to base64"
                jsonResult = nil
                print(errorMessage ?? "Unknown error")
            }
        }
        .sheet(isPresented: $showScanner) {
            ZStack {
                ScannerCameraView(
                    isPresented: $showScanner,
                    onPhoto: { img in
                                    if let compressed = img.resizedTo(width: 960) {
                                        lastPhoto = compressed
                                    } else {
                                        lastPhoto = img
                                    }
                                },
                    cameraState: $cameraState,
                    captureTrigger: $triggerCapture,
                    flashOn: $flashOn
                )
                VStack {
                    HStack {
                        Spacer()
                        Button(action: {
                            flashOn.toggle()
                        }) {
                            Image(systemName: flashOn ? "bolt.fill" : "bolt.slash.fill")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(flashOn ? .yellow : .white)
                                .padding(20)
                                .background(.black.opacity(0.3))
                                .clipShape(Circle())
                                .shadow(radius: 8)
                        }
                        .padding(.trailing, 20)
                        .padding(.top, 50)
                    }
                    Spacer()
                    AnimatedCameraButton(state: cameraState) {
                        triggerCapture = true
                    }
                    .padding(.bottom, 32)
                }
            }
            .ignoresSafeArea()
        }
    }
}
