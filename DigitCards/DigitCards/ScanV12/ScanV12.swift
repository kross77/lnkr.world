import SwiftUI
import UIKit
import AVFoundation
import Vision

// MARK: - State

enum Scan12CameraState: Equatable {
    case scanning
    case cardDetected(type: String, value: String)

    static func == (lhs: Scan12CameraState, rhs: Scan12CameraState) -> Bool {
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
    let state: Scan12CameraState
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

protocol Scan12CameraDelegate: AnyObject {
    func scan12CameraDidCapture(_ image: UIImage)
    func scan12CameraDidCancel()
    func scan12CameraDidUpdate(state: Scan12CameraState)
}

class Scan12CameraViewController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let captureSession = AVCaptureSession()
    private var cameraPreviewLayer: AVCaptureVideoPreviewLayer!
    private let shapeLayer = CAShapeLayer()
    private var textLayers: [CATextLayer] = []
    private var frameCounter = 0
    private var lastBarcodeValue: String?
    private var photoOutput: AVCapturePhotoOutput!
    weak var delegate: Scan12CameraDelegate?
    private(set) var cameraState: Scan12CameraState = .scanning {
        didSet {
            delegate?.scan12CameraDidUpdate(state: cameraState)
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

        captureSession.startRunning()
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

extension Scan12CameraViewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let imageData = photo.fileDataRepresentation(),
           let image = UIImage(data: imageData) {
            delegate?.scan12CameraDidCapture(image)
        }
    }
}

// MARK: - UIViewControllerRepresentable Bridge

struct Scan12CameraView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPhoto: (UIImage) -> Void
    @Binding var cameraState: Scan12CameraState
    @Binding var captureTrigger: Bool
    @Binding var flashOn: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> Scan12CameraViewController {
        let vc = Scan12CameraViewController()
        vc.delegate = context.coordinator
        context.coordinator.controller = vc
        return vc
    }

    func updateUIViewController(_ uiViewController: Scan12CameraViewController, context: Context) {
        if captureTrigger {
            uiViewController.capturePhoto()
            DispatchQueue.main.async { captureTrigger = false }
        }
        uiViewController.setTorch(on: flashOn)
    }

    class Coordinator: NSObject, Scan12CameraDelegate {
        var parent: Scan12CameraView
        weak var controller: Scan12CameraViewController?
        init(_ parent: Scan12CameraView) { self.parent = parent }
        func scan12CameraDidCapture(_ image: UIImage) {
            parent.onPhoto(image)
            parent.isPresented = false
        }
        func scan12CameraDidCancel() {
            parent.isPresented = false
        }
        func scan12CameraDidUpdate(state: Scan12CameraState) {
            DispatchQueue.main.async {
                self.parent.cameraState = state
            }
        }
    }
}

extension UIImage {
    func resizedTo(width targetWidth: CGFloat) -> UIImage? {
        let scale = targetWidth / self.size.width
        let targetHeight = self.size.height * scale
        let size = CGSize(width: targetWidth, height: targetHeight)
        UIGraphicsBeginImageContextWithOptions(size, false, self.scale)
        self.draw(in: CGRect(origin: .zero, size: size))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage
    }
    
    
    func toBase64(compressionQuality: CGFloat = 0.8) -> String? {
            guard let jpegData = self.jpegData(compressionQuality: compressionQuality) else { return nil }
            return jpegData.base64EncodedString()
        }
}



struct Scan12DemoContentView: View {
    @EnvironmentObject var cardStore: CardStore
    @State private var showScanner = false
    @State private var lastPhoto: UIImage?
    @State private var cameraState: Scan12CameraState = .scanning
    @State private var triggerCapture = false
    @State private var flashOn = false
    
    
    @State private var queueManager: BusinessCardAnalysisQueue? = nil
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
            if let img = lastPhoto {
                if let info = imageInfo(img) {
                    Text(info)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            MultiPhotoPicker(maxSelection: 8) { newImg in
                
                if let base64 = newImg.toBase64() {
                do {
                  let mo = try cardStore.createPendingCard(image: newImg)
                  // Show it immediately in the gallery
                   Task {
                      if let queueManager {
                          await queueManager.enqueue(objectID: mo.objectID, base64: base64) { result in
                              switch result {
                              case .success(let json):
                                  cardStore.updateAnalyzedCard(mo.objectID, json: json, image: newImg)
                              case .failure:
                                  cardStore.updateCardState(objectID: mo.objectID, to: .failure)
                              }
                          }
                      } else {
                          // You can't show an Alert like this outside of SwiftUI View's body.
                          print("Queue manager not ready")
                      }
                   }
                 } catch {
                     print("Failed to create card:", error)
                 }
            }
        }
        .onAppear {
                if queueManager == nil {
                    queueManager = BusinessCardAnalysisQueue(cardStore: cardStore)
                }
            }
        .onChange(of: lastPhoto) { img in
            guard let img else { return }
            if let base64 = img.toBase64() {
                do {
                    let mo = try cardStore.createPendingCard(image: img)
                    // Show it immediately in the gallery
                    Task {
                        if let queueManager {
                            await queueManager.enqueue(objectID: mo.objectID, base64: base64) { result in
                                switch result {
                                case .success(let json):
                                    cardStore.updateAnalyzedCard(mo.objectID, json: json, image: img)
                                case .failure:
                                    cardStore.updateCardState(objectID: mo.objectID, to: .failure)
                                }
                            }
                        } else {
                            // You can't show an Alert like this outside of SwiftUI View's body.
                            print("Queue manager not ready")
                        }
                    }
                } catch {
                    print("Failed to create card:", error)
                }
                
                //                analizeBusinessCardImage(imageBase64: base64) { result in
                //                    switch result {
                //                    case .success(let json):
                //                        jsonResult = json
                //                        errorMessage = nil
                //                        // Decode JSON to object
                //                        if let jsonData = json.data(using: .utf8) {
                //                            do {
                //                                let card = try JSONDecoder().decode(BusinessCardSchema.self, from: jsonData)
                //                                
                //                                print("Detecting card...", card)
                //                                if(card.visit_card){
                //                                    if let vcf = card.vcf {
                //                                        try? cardStore.importVCF(vcf, image: lastPhoto, tags: card.tags ?? [])
                //                                    }else{
                //                                        print("can't import vcf")
                //                                    }
                //                                }
                //                                print("Decoded card:", card)
                //                                // use `card` as needed
                //                            } catch {
                //                                print("JSON decode error:", error)
                //                                errorMessage = "Failed to decode business card: \(error.localizedDescription)"
                //                            }
                //                        } else {
                //                            errorMessage = "Invalid JSON string"
                //                        }
                //                    case .failure(let error):
                //                        errorMessage = error.localizedDescription
                //                        print(errorMessage ?? "Unknown error")
                //                        jsonResult = nil
                //                    }
                //                }
            } else {
                errorMessage = "Failed to convert image to base64"
                jsonResult = nil
                print(errorMessage ?? "Unknown error")
            }
        }
        }
        .sheet(isPresented: $showScanner) {
            ZStack {
                Scan12CameraView(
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
