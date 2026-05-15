import SwiftUI
import PhotosUI

// Обертка для индекса
struct Gal2GalleryIndex: Identifiable {
    let id: Int
}

struct Gal2GalleryView: View {
    @StateObject private var photoStore = Gal2PhotoStore()
    @State private var showCamera = false
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var selectedIndex: Gal2GalleryIndex? = nil
    @State private var errorMsg: String?
    @State private var columnsCount: Double = 4

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if photoStore.photos.isEmpty {
                    Spacer()
                    Text("No photos yet").foregroundColor(.secondary)
                    Spacer()
                } else {
                    GeometryReader { geometry in
                        let count = max(1, Int(columnsCount))
                        let cellWidth = geometry.size.width / CGFloat(count)
                        ScrollView {
                            LazyVGrid(
                                columns: Array(repeating: .init(.flexible(), spacing: 0), count: count),
                                spacing: 0
                            ) {
                                ForEach(Array(photoStore.photos.enumerated()), id: \.element.id) { idx, photo in
                                    if let img = photo.image {
                                        Image(uiImage: img)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: cellWidth, height: cellWidth)
                                            .clipped()
                                            .onTapGesture { selectedIndex = Gal2GalleryIndex(id: idx) }
                                            .drawingGroup()
                                    }
                                }
                            }
                        }
                    }
                    .frame(minHeight: 200, maxHeight: .infinity)
                }

                HStack {
                    Text("Columns: \(Int(columnsCount))")
                    Slider(value: $columnsCount, in: 1...15, step: 1)
                        .frame(maxWidth: 200)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 14)

                HStack(spacing: 18) {
                    Button(action: { showCamera = true }) {
                        HStack {
                            Image(systemName: "camera")
                            Text("Camera")
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.15))
                        .foregroundColor(.blue)
                        .clipShape(Capsule())
                    }

                    PhotosPicker(
                        selection: $selectedPhotoItems,
                        maxSelectionCount: 100,
                        matching: .images,
                        photoLibrary: .shared()
                    ) {
                        HStack {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text("Browse")
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.green.opacity(0.15))
                        .foregroundColor(.green)
                        .clipShape(Capsule())
                    }
                }
                .padding(.vertical, 18)
            }
            .navigationTitle("Gal2 Gallery")
            .background(Color(.systemBackground).ignoresSafeArea())
            .sheet(isPresented: $showCamera) {
                Gal2CameraView { image in
                    if let image = image {
                        photoStore.add(image: image)
                    }
                    showCamera = false
                }
            }
            .fullScreenCover(item: $selectedIndex, onDismiss: { selectedIndex = nil }) { item in
                Gal2GalleryViewer(
                    photos: photoStore.photos,
                    currentIndex: item.id,
                    onClose: { selectedIndex = nil }
                )
            }
            .onChange(of: selectedPhotoItems) { newItems in
                Task {
                    var loadedImages: [UIImage] = []
                    for item in newItems {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            loadedImages.append(image)
                        } else {
                            errorMsg = "Failed to load one of the images."
                        }
                    }
                    photoStore.addCloned(images: loadedImages)
                }
            }
            .alert(item: $errorMsg) { msg in
                Alert(title: Text("Error"), message: Text(msg), dismissButton: .default(Text("OK")))
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Gallery Viewer
struct Gal2GalleryViewer: View {
    let photos: [Gal2CapturedPhoto]
    let initialIndex: Int
    let onClose: () -> Void

    @State private var selected: Int

    init(photos: [Gal2CapturedPhoto], currentIndex: Int, onClose: @escaping () -> Void) {
        self.photos = photos
        self.initialIndex = currentIndex
        self.onClose = onClose
        self._selected = State(initialValue: currentIndex)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            TabView(selection: $selected) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { idx, photo in
                    if let img = photo.image {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .background(Color.black)
                            .tag(idx)
                    }
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
            .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
            .onAppear { selected = initialIndex }

            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 34))
                    .padding(.top, 44)
                    .padding(.trailing, 18)
                    .foregroundColor(.white.opacity(0.92))
            }
        }
    }
}

// MARK: - CameraView (SwiftUI wrapper for UIImagePickerController)
struct Gal2CameraView: UIViewControllerRepresentable {
    var completion: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self, completion: completion)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.modalPresentationStyle = .fullScreen
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: Gal2CameraView
        let completion: (UIImage?) -> Void

        init(_ parent: Gal2CameraView, completion: @escaping (UIImage?) -> Void) {
            self.parent = parent
            self.completion = completion
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            let image = info[.originalImage] as? UIImage
            completion(image)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            completion(nil)
        }
    }
}



// MARK: - Preview
#Preview {
    Gal2GalleryView()
}
