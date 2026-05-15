import UIKit
import AVFoundation
import Vision

extension String {
    var isValidEmail: Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES[c] %@", emailRegEx).evaluate(
            with: self)
    }
    var isValidPhone: Bool {
        let phoneRegex = "^[0-9]{10}$"
        return NSPredicate(format: "SELF MATCHES %@", phoneRegex).evaluate(with: self)
    }
}

class Scan11CameraViewController: UIViewController,
                                 AVCaptureVideoDataOutputSampleBufferDelegate {
    private let captureSession = AVCaptureSession()
    private var cameraPreviewLayer: AVCaptureVideoPreviewLayer!
    private let shapeLayer = CAShapeLayer()
    private var textLayers: [CATextLayer] = []
    private var frameCounter = 0
    private var lastBarcodeValue: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCaptureSession()
    }

    private func setupCaptureSession() {
        captureSession.sessionPreset = .photo
        guard let cam = AVCaptureDevice
            .default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: cam) else {
            print("❌ Unable to access back camera")
            return
        }
        captureSession.addInput(input)

        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.setSampleBufferDelegate(self,
                                            queue: DispatchQueue(label: "videoQueue"))
        captureSession.addOutput(videoOutput)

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

        let handler = VNImageRequestHandler(cvPixelBuffer: buffer,
                                            orientation: .up,
                                            options: [:])
        try? handler.perform([rectReq, textReq, barcodeReq])
    }

    // MARK: - Vision Handlers

    private func rectangleHandler(_ request: VNRequest, _ error: Error?) {
        guard let rects = request.results as? [VNRectangleObservation],
              let rect = rects.first else {
            DispatchQueue.main.async {
                self.shapeLayer.path = nil
                self.clearTextLayers()
            }
            return
        }
        DispatchQueue.main.async {
            self.drawRectangle(rect)
        }
    }

    private func textHandler(_ request: VNRequest, _ error: Error?) {
        guard let results = request.results as? [VNRecognizedTextObservation] else { return }
        DispatchQueue.main.async {
            self.clearTextLayers()
            results.forEach { obs in
                guard let s = obs.topCandidates(1).first?.string else { return }
                self.overlayText(s, boundingBox: obs.boundingBox)
                print("🌟 Recognized text:", s)

                if s.isValidEmail {
                    print("✅ Email detected:", s)
                    self.promptUser(found: "Email", value: s)
                } else if s.isValidPhone {
                    print("📞 Phone detected:", s)
                    self.promptUser(found: "Phone", value: s)
                }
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
                    self.handleDetectedBarcode(value: payload)
                }
            }
        }
    }

    // MARK: - Drawing & Overlay

    private func drawRectangle(_ rect: VNRectangleObservation) {
        let tl = cameraPreviewLayer.layerPointConverted(
            fromCaptureDevicePoint: rect.topLeft)
        let tr = cameraPreviewLayer.layerPointConverted(
            fromCaptureDevicePoint: rect.topRight)
        let bl = cameraPreviewLayer.layerPointConverted(
            fromCaptureDevicePoint: rect.bottomLeft)
        let br = cameraPreviewLayer.layerPointConverted(
            fromCaptureDevicePoint: rect.bottomRight)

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
        let point = cameraPreviewLayer.layerPointConverted(
            fromCaptureDevicePoint: origin)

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

    // MARK: - Alerts & Prompts

    private func promptUser(found type: String, value: String) {
        let alert = UIAlertController(
            title: "\(type) Detected",
            message: "\(value)\nTake photo?",
            preferredStyle: .alert)
        alert.addAction(.init(title: "Cancel", style: .cancel))
        alert.addAction(.init(title: "Take Photo", style: .default) { _ in
            self.capturePhoto()
        })
        present(alert, animated: true)
    }

    private func handleDetectedBarcode(value: String) {
        print("🔳 QR code detected:", value)
        let alert = UIAlertController(title: "QR Detected",
                                      message: value,
                                      preferredStyle: .alert)
        alert.addAction(.init(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func capturePhoto() {
        print("📷 Photo capture requested!")
        // Implement photo capture or frame snapshot here
    }
}

import SwiftUI

struct Scan11CameraView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Scan11CameraViewController {
        // Create and return your Scan11CameraViewController
        return Scan11CameraViewController()
    }

    func updateUIViewController(_ uiViewController: Scan11CameraViewController, context: Context) {
        // No dynamic updates required at the moment
    }
}

