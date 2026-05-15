import SwiftUI
import PhotosUI
import Vision

// MARK: - Модель данных

struct ScanV3TextBox: Identifiable {
    let id = UUID()
    let rect: CGRect // В нормализованных координатах 0...1
    let text: String?
    let type: ScanV3TextBoxType
}

enum ScanV3TextBoxType {
    case text
    case icon(String) // например: "facebook", "instagram"
}

// MARK: - Детектор текста

class ScanV3TextDetector: ObservableObject {
    @Published var boxes: [ScanV3TextBox] = []

    func detect(in image: UIImage) {
        guard let cgImage = image.cgImage else { return }
        let request = VNRecognizeTextRequest { request, error in
            guard let results = request.results as? [VNRecognizedTextObservation] else { return }
            let newBoxes = results.map { obs in
                ScanV3TextBox(
                    rect: obs.boundingBox,
                    text: obs.topCandidates(1).first?.string,
                    type: .text
                )
            }
            DispatchQueue.main.async {
                self.boxes = newBoxes
            }
        }
        request.recognitionLevel = .accurate
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
        // Здесь можно добавить Vision/CoreML для иконок
    }
}

// MARK: - Компонент выбора фото

struct ScanV3ImagePickerView: View {
    @Binding var selectedImage: UIImage?
    @State private var selectedItem: PhotosPickerItem? = nil

    var body: some View {
        PhotosPicker(selection: $selectedItem, matching: .images) {
            Text("Выбрать фото")
                .padding()
        }
        .onChange(of: selectedItem) { newItem in
            if let item = newItem {
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        await MainActor.run {
                            selectedImage = uiImage
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Основной вьювер с зумом и прямоугольниками

struct ScanV3PhotoViewer: View {
    let image: UIImage
    let boxes: [ScanV3TextBox]
    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var selectedBox: ScanV3TextBox?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Контейнер для картинки и overlay
                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .background(Color.black)
                        .clipped()

                    ForEach(boxes) { box in
                        Rectangle()
                            .fill(Color.green.opacity(0.3))
                            .overlay(
                                Rectangle().stroke(Color.green, lineWidth: 1)
                            )
                            .frame(
                                width: box.rect.width * geo.size.width,
                                height: box.rect.height * geo.size.height
                            )
                            .position(
                                x: box.rect.midX * geo.size.width,
                                y: (1 - box.rect.midY) * geo.size.height
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedBox = box
                            }
                    }
                }
                .scaleEffect(zoomScale)
                .offset(offset)
                .gesture(
                    SimultaneousGesture(
                        MagnificationGesture()
                            .onChanged { scale in
                                zoomScale = lastZoomScale * scale
                            }
                            .onEnded { _ in
                                lastZoomScale = zoomScale
                            },
                        DragGesture()
                            .onChanged { value in
                                offset = CGSize(
                                    width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height
                                )
                            }
                            .onEnded { _ in
                                lastOffset = offset
                            }
                    )
                )

                // Всплывающее окошко с данными бокса
                if let box = selectedBox {
                    VStack {
                        Spacer()
                        Text(
                            "Text: \(box.text ?? "-")\n" +
                            "Position: \(box.rect.origin)\n" +
                            "Size: \(box.rect.size)"
                        )
                        .padding()
                        .background(.thinMaterial)
                        .cornerRadius(12)
                        .padding()
                    }
                }
            }
            .clipped()
            .background(Color.black)
        }
    }
}

// MARK: - Главный экран

struct ScanV3View: View {
    @State private var image: UIImage?
    @StateObject private var detector = ScanV3TextDetector()

    var body: some View {
        VStack {
            ScanV3ImagePickerView(selectedImage: $image)
            if let img = image {
                ScanV3PhotoViewer(image: img, boxes: detector.boxes)
                    .onAppear { detector.detect(in: img) }
            }
        }
        .background(Color.black.ignoresSafeArea())
    }
}
