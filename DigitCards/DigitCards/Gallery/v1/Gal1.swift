import SwiftUI
import PhotosUI

struct Gal1CapturedPhoto: Identifiable, Equatable {
    let id = UUID()
    let image: UIImage

    static func ==(lhs: Gal1CapturedPhoto, rhs: Gal1CapturedPhoto) -> Bool {
        lhs.id == rhs.id
    }
}

struct Gal1GalleryIndex: Identifiable {
    let id: Int
}

struct Gal1: View {
    @State private var showCamera = false
    @State private var photos: [Gal1CapturedPhoto] = []
    @State private var selectedIndex: Gal1GalleryIndex? = nil
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var errorMsg: String?
    @State private var columnsCount: Double = 4 // Start from 4 columns for demo

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if photos.isEmpty {
                    Spacer()
                    Text("No photos yet")
                        .foregroundColor(.secondary)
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
                                ForEach(Array(photos.enumerated()), id: \.element.id) { idx, photo in
                                    Image(uiImage: photo.image)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: cellWidth, height: cellWidth)
                                        .clipped()
                                        .onTapGesture {
                                            selectedIndex = Gal1GalleryIndex(id: idx)
                                        }
                                }
                            }
                        }
                    }
                    .frame(minHeight: 200, maxHeight: .infinity)
                }

                // --- Slider for columns ---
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
            .navigationTitle("Gal1")
            .background(Color(.systemBackground).ignoresSafeArea())
            .sheet(isPresented: $showCamera) {
                Gal1CameraView { image in
                    if let image = image {
                        photos.append(Gal1CapturedPhoto(image: image))
                    }
                    showCamera = false
                }
            }
            .fullScreenCover(item: $selectedIndex, onDismiss: { selectedIndex = nil }) { item in
                Gal1GalleryViewer(photos: photos, currentIndex: item.id) {
                    selectedIndex = nil
                }
            }
            .onChange(of: selectedPhotoItems) { newItems in
                Task {
                    for item in newItems {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            let newPhoto = Gal1CapturedPhoto(image: image)
                            if !photos.contains(newPhoto) {
                                photos.append(newPhoto)
                            }
                        } else {
                            errorMsg = "Failed to load one of the images."
                        }
                    }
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

struct Gal1GalleryViewer: View {
    let photos: [Gal1CapturedPhoto]
    let initialIndex: Int
    let onClose: () -> Void

    @State private var selected: Int

    init(photos: [Gal1CapturedPhoto], currentIndex: Int, onClose: @escaping () -> Void) {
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
                    Image(uiImage: photo.image)
                        .resizable()
                        .scaledToFit()
                        .background(Color.black)
                        .tag(idx)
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
struct Gal1CameraView: UIViewControllerRepresentable {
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
        let parent: Gal1CameraView
        let completion: (UIImage?) -> Void

        init(_ parent: Gal1CameraView, completion: @escaping (UIImage?) -> Void) {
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

// Allow String for Alert
extension String: Identifiable {
    public var id: String { self }
}

// MARK: - Preview
#Preview {
    Gal1()
}
