import SwiftUI
import Vision

// Модель для отладки — хранит наблюдение + распознанную строку
struct Scan2DebugObservation: Identifiable {
    let id = UUID()
    let box: CGRect       // нормализованные координаты (0..1)
    let text: String
}

// Обертка для зума и панорамирования изображения
struct Scan2ZoomableImage: View {
    let image: UIImage
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .scaleEffect(scale)
            .offset(offset)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        let delta = value / lastScale
                        lastScale = value
                        scale *= delta
                    }
                    .onEnded { _ in
                        lastScale = 1.0
                    }
            )
            .gesture(
                DragGesture()
                    .onChanged { value in
                        offset = CGSize(width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height)
                    }
                    .onEnded { _ in
                        lastOffset = offset
                    }
            )
    }
}

// Picker с выбором источника: камера или галерея
struct Scan2ImagePicker: UIViewControllerRepresentable {
    enum SourceType { case camera, library }
    @Binding var selectedImage: UIImage?
    @Environment(\.presentationMode) var presentationMode
    let sourceType: SourceType

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = (sourceType == .camera ? .camera : .photoLibrary)
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Scan2Coordinator { Scan2Coordinator(self) }

    class Scan2Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: Scan2ImagePicker
        init(_ parent: Scan2ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.selectedImage = info[.originalImage] as? UIImage
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

struct Scan2ScannerContentView: View {
    @State private var showingPicker = false
    @State private var pickerSource: Scan2ImagePicker.SourceType = .library
    @State private var uiImage: UIImage?
    @State private var debugObservations: [Scan2DebugObservation] = []
    @State private var selectedObservation: Scan2DebugObservation? = nil

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                ZStack {
                    if let image = uiImage {
                        GeometryReader { geo in
                            Scan2ZoomableImage(image: image)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                                .overlay(
                                    ForEach(debugObservations) { obs in
                                        let rect = convert(box: obs.box, in: geo.size, scale: scale(for: obs.box, in: geo.size))
                                        Rectangle()
                                            .path(in: rect)
                                            .stroke(Color.green, lineWidth: 2)
                                            .contentShape(Rectangle().path(in: rect))
                                            .onTapGesture {
                                                selectedObservation = obs
                                            }
                                    }
                                )
                        }
                        .frame(maxHeight: 300)
                        .alert(item: $selectedObservation) { obs in
                            Alert(title: Text("Detected Text"), message: Text(obs.text), dismissButton: .default(Text("OK")))
                        }
                    } else {
                        Rectangle()
                            .fill(Color(.systemGray6))
                            .frame(height: 300)
                            .overlay(Text("Tap button below to pick or capture").foregroundColor(.gray))
                    }
                }

                Spacer()

                HStack {
                    Button(action: { pickerSource = .camera; showingPicker = true }) {
                        Label("Camera", systemImage: "camera")
                            .padding().frame(maxWidth: .infinity)
                            .background(Color.blue).foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    Button(action: { pickerSource = .library; showingPicker = true }) {
                        Label("Gallery", systemImage: "photo")
                            .padding().frame(maxWidth: .infinity)
                            .background(Color.orange).foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal)
            }
            .navigationTitle("Debug OCR")
            .sheet(isPresented: $showingPicker, onDismiss: recognizeText) {
                Scan2ImagePicker(selectedImage: $uiImage, sourceType: pickerSource)
            }
        }
    }

    private func convert(box: CGRect, in size: CGSize, scale: CGSize) -> CGRect {
        // Прямоугольник с учётом текущих трансформаций
        let norm = CGRect(x: box.minX * size.width,
                          y: (1 - box.maxY) * size.height,
                          width: box.width * size.width,
                          height: box.height * size.height)
        let centered = norm.offsetBy(dx: (size.width - size.width * scale.width)/2,
                                     dy: (size.height - size.height * scale.height)/2)
        return CGRect(origin: CGPoint(x: centered.minX * scale.width + offset.width,
                                      y: centered.minY * scale.height + offset.height),
                      size: CGSize(width: norm.width * scale.width,
                                   height: norm.height * scale.height))
    }

    // Параметры текущего зума и смещения нужно прокинуть из Scan2ZoomableImage
    // В данном примере заглушки:
    private var offset: CGSize { .zero }
    private func scale(for box: CGRect, in size: CGSize) -> CGSize { CGSize(width: 1, height: 1) }

    private func recognizeText() {
        debugObservations = []
        guard let image = uiImage, let cg = image.cgImage else { return }

        let req = VNRecognizeTextRequest { request, _ in
            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
            let debugs: [Scan2DebugObservation] = observations.compactMap { obs in
                guard let candidate = obs.topCandidates(1).first else { return nil }
                return Scan2DebugObservation(box: obs.boundingBox, text: candidate.string)
            }
            DispatchQueue.main.async { self.debugObservations = debugs }
        }
        req.recognitionLevel = .accurate
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        DispatchQueue.global(qos: .userInitiated).async { try? handler.perform([req]) }
    }
}
