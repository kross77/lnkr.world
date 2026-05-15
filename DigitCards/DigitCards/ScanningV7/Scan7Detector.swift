import SwiftUI
import AVFoundation
import Vision
import CoreImage

// Основной экран детектора визиток/карт
struct Scan7DetectorView: View {
    // Массив предпросмотров (картинок), добавляемых пользователю
    @State private var previews: [UIImage] = []
    // Флаг для отображения галереи предпросмотров (sheet)
    @State private var showGallery = false
    // Индекс выбранного предпросмотра для галереи
    @State private var selectedPreviewIndex: Int? = nil

    var body: some View {
        ZStack {
            // Камерный предпросмотр с обработкой новых кадров
            Scan7CameraPreview(onNewPreview: { newPreview in
                // Добавляем новый предпросмотр, если он уникален (нет похожих) и не превышено 3 шт.
                if let new = newPreview,
                   !Scan7PreviewGalleryHelper.isSimilar(to: new, in: previews),
                   previews.count < 3 {
                    previews.append(new)
                }
            })
            VStack {
                Spacer()
                // Если появились предпросмотры, рисуем мини-галерею снизу
                if !previews.isEmpty {
                    HStack(spacing: 18) {
                        ForEach(previews.indices, id: \.self) { idx in
                            Button(action: {
                                // Открываем sheet-галерею по тапу на миниатюру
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
                    .background(.ultraThinMaterial) // Супертонкий блюр для эстетики
                    .cornerRadius(20)
                    .padding(.bottom, 24)
                }
            }
        }
        // Галерея предпросмотров открывается как модальный sheet
        .sheet(isPresented: $showGallery) {
            if let idx = selectedPreviewIndex {
                Scan7PreviewGalleryView(images: previews, initialIndex: idx) { selected in
                    showGallery = false
                    // Можно обработать выбор изображения
                }
            }
        }
    }
}

// MARK: - Камера и захват кадров

// SwiftUI-обертка для камерного контроллера
struct Scan7CameraPreview: UIViewControllerRepresentable {
    var onNewPreview: (UIImage?) -> Void // Колбэк для передачи новых предпросмотров

    func makeUIViewController(context: Context) -> Scan7CameraVC {
        let vc = Scan7CameraVC()
        vc.onNewPreview = onNewPreview // Передаем колбэк
        return vc
    }
    func updateUIViewController(_ uiViewController: Scan7CameraVC, context: Context) {}
}

// UIViewController с AVFoundation для обработки потока камеры и фото
class Scan7CameraVC: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate, AVCapturePhotoCaptureDelegate {
    // Компоненты камеры
    var session: AVCaptureSession!
    var previewLayer: AVCaptureVideoPreviewLayer!
    var videoOutput: AVCaptureVideoDataOutput!
    var photoOutput: AVCapturePhotoOutput!
    var ciContext = CIContext()
    var onNewPreview: ((UIImage?) -> Void)?
    var isProcessingPhoto = false // Флаг, чтобы не захватывать кадры, пока идет обработка
    var lastCardHash: [UInt8]? = nil // Хэш последней карточки (для защиты от дублей)
    var lastTime: Date = Date() // Время последнего анализа

    override func viewDidLoad() {
        super.viewDidLoad()
        // 1. Инициализация сессии камеры
        session = AVCaptureSession()
        session.sessionPreset = .photo
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }
        session.addInput(input)

        // 2. Видео-вывод: потоковое изображение
        videoOutput = AVCaptureVideoDataOutput()
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "scan7.camera.video"))
        guard session.canAddOutput(videoOutput) else { return }
        session.addOutput(videoOutput)

        // 3. Фото-вывод: отдельный снимок при обнаружении карты
        photoOutput = AVCapturePhotoOutput()
        guard session.canAddOutput(photoOutput) else { return }
        session.addOutput(photoOutput)

        // 4. Предпросмотр для UI
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.layer.bounds
        view.layer.addSublayer(previewLayer)
        session.startRunning()
    }

    // Делегат: обработка каждого видео-кадра из камеры
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        // Не начинаем анализировать, если уже идет обработка фото или еще не прошло 0.45 сек
        guard !isProcessingPhoto, Date().timeIntervalSince(lastTime) > 0.45 else { return }
        lastTime = Date()

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        let image = UIImage(cgImage: cgImage).scan7FixOrientation()
        // Запускаем детектор карты (визитки)
        Scan7Detector.detectCard(image: image) { [weak self] isGood, _, card in
            guard let self = self else { return }
            if isGood, card != nil {
                // Останавливаем дальнейший анализ и делаем фото для более четкого результата
                isProcessingPhoto = true
                let settings = AVCapturePhotoSettings()
                DispatchQueue.main.async {
                    self.photoOutput.capturePhoto(with: settings, delegate: self)
                }
            }
        }
    }

    // Делегат: обработка результата фотосъемки
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data)?.scan7FixOrientation() else {
            isProcessingPhoto = false
            return
        }
        // Проверяем наличие карты на фото
        Scan7Detector.detectCard(image: image) { [weak self] isGood, _, card in
            guard let self = self else { return }
            if isGood, let card = card {
                // Перспективно вырезаем карту (ровняем по углам)
                if let preview = Scan7Detector.perspectiveCropCard(from: image, rect: card) {
                    let newHash = preview.scan7FastHash()
                    // Проверка: не дублируем предыдущий предпросмотр
                    if let last = self.lastCardHash, let newHash = newHash,
                       scan7HammingDistance(last, newHash) < Int(Double(newHash.count) * 0.15) {
                        isProcessingPhoto = false
                        return
                    }
                    self.lastCardHash = newHash
                    // Вызываем колбэк для UI
                    DispatchQueue.main.async {
                        self.onNewPreview?(preview)
                    }
                }
            }
            // Сбрасываем флаг: теперь можно снова анализировать поток
            self.isProcessingPhoto = false
        }
    }
}

// MARK: - Детектирование и обработка изображения

enum Scan7Detector {
    /// Детектор карты (визитки) на фото с помощью Vision
    static func detectCard(image: UIImage, completion: @escaping (Bool, String, VNRectangleObservation?) -> Void) {
        guard let cgImage = image.cgImage else { completion(false, "fail", nil); return }
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let req = VNDetectRectanglesRequest { req, _ in
            // Берем первую найденную прямоугольную область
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
        // Настройка параметров поиска (соотношение сторон и т.д.)
        req.maximumObservations = 1
        req.minimumAspectRatio = 0.5
        req.maximumAspectRatio = 2.0
        try? handler.perform([req])
    }

    /// Перспективная коррекция (вырезаем карту ровно по углам)
    static func perspectiveCropCard(from image: UIImage, rect: VNRectangleObservation) -> UIImage? {
        let fixedImage = image.scan7FixOrientation()
        guard let cgImage = fixedImage.cgImage else { return nil }
        let w = CGFloat(cgImage.width)
        let h = CGFloat(cgImage.height)

        // Перевод координат из Vision в пиксели
        func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * w, y: (1 - p.y) * h) }
        let ciImage = CIImage(cgImage: cgImage)

        // CIFilter для коррекции перспективы (углов)
        let filter = CIFilter(name: "CIPerspectiveCorrection")!
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgPoint: point(rect.topLeft)),     forKey: "inputTopLeft")
        filter.setValue(CIVector(cgPoint: point(rect.topRight)),    forKey: "inputTopRight")
        filter.setValue(CIVector(cgPoint: point(rect.bottomLeft)),  forKey: "inputBottomLeft")
        filter.setValue(CIVector(cgPoint: point(rect.bottomRight)), forKey: "inputBottomRight")
        guard let output = filter.outputImage else { return nil }

        // Сохраняем пропорции визитки (чтобы crop не был искажен)
        let box = rect.boundingBox
        let aspectRatio = box.width / box.height
        var extent = output.extent

        if aspectRatio > 1 {
            // Горизонтальная визитка
            let newWidth = extent.height * aspectRatio
            let newX = extent.midX - newWidth / 2
            extent = CGRect(x: newX, y: extent.origin.y, width: newWidth, height: extent.height)
        } else {
            // Вертикальная визитка
            let newHeight = extent.width / aspectRatio
            let newY = extent.midY - newHeight / 2
            extent = CGRect(x: extent.origin.x, y: newY, width: extent.width, height: newHeight)
        }

        let context = CIContext(options: nil)
        guard let outputCGImage = context.createCGImage(output, from: extent) else { return nil }
        var cardImage = UIImage(cgImage: outputCGImage)

        // Проверяем ориентацию: если topLeft ниже bottomLeft, значит вверх ногами
        let topLeftY = point(rect.topLeft).y
        let bottomLeftY = point(rect.bottomLeft).y
        if topLeftY < bottomLeftY {
            if let rotated = cardImage.scan7Rotated180Degrees() {
                cardImage = rotated
            }
        }

        // Если визитка очень вертикальная — переворачиваем в landscape
        if cardImage.size.height > cardImage.size.width * 1.4 {
            if let rotated = cardImage.scan7RotatedBy90Degrees() {
                cardImage = rotated
            }
        }

        // Crop 2% с краев, чтобы убрать артефакты черного фона после коррекции перспективы
        let cropInset: CGFloat = 0.02
        let cropRect = CGRect(x: cardImage.size.width * cropInset,
                              y: cardImage.size.height * cropInset,
                              width: cardImage.size.width * (1 - 2*cropInset),
                              height: cardImage.size.height * (1 - 2*cropInset))
        if let cg = cardImage.cgImage?.cropping(to: cropRect.scaled(to: cardImage.scale)) {
            cardImage = UIImage(cgImage: cg, scale: cardImage.scale, orientation: .up)
        }

        return cardImage
    }

    /// Проверка на "размытие" картинки с помощью фильтра и оценки дисперсии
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
        // Если дисперсия маленькая — картинка размыта
        return variance < 100
    }

    /// Дисперсия для оценки резкости по значениям пикселей
    static func varianceOfData(_ data: Data) -> Double {
        let pixels = data.map { Double($0) }
        guard !pixels.isEmpty else { return 0 }
        let mean = pixels.reduce(0, +) / Double(pixels.count)
        let variance = pixels.reduce(0) { $0 + pow($1 - mean, 2) } / Double(pixels.count)
        return variance
    }
}

// MARK: - Расширения для работы с изображениями

extension CGRect {
    // Масштабирование CGRect с учетом scale (точки → пиксели)
    func scaled(to scale: CGFloat) -> CGRect {
        return CGRect(x: origin.x * scale,
                      y: origin.y * scale,
                      width: width * scale,
                      height: height * scale)
    }
}

extension UIImage {
    // Исправление ориентации картинки (после фотосъемки)
    func scan7FixOrientation() -> UIImage {
        guard imageOrientation != .up else { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let normalizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return normalizedImage ?? self
    }
    // Поворот на 180°
    func scan7Rotated180Degrees() -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        guard let ctx = UIGraphicsGetCurrentContext() else { return nil }
        ctx.translateBy(x: size.width/2, y: size.height/2)
        ctx.rotate(by: .pi)
        draw(in: CGRect(x: -size.width/2, y: -size.height/2, width: size.width, height: size.height))
        let result = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return result
    }
    // Поворот на 90°
    func scan7RotatedBy90Degrees() -> UIImage? {
        let size = CGSize(width: self.size.height, height: self.size.width)
        UIGraphicsBeginImageContext(size)
        guard let context = UIGraphicsGetCurrentContext() else { return nil }
        context.translateBy(x: size.width/2, y: size.height/2)
        context.rotate(by: .pi / 2)
        context.translateBy(x: -self.size.width/2, y: -self.size.height/2)
        self.draw(in: CGRect(origin: .zero, size: self.size))
        let rotated = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return rotated
    }
}
