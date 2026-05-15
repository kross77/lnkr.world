import SwiftUI
import PhotosUI

enum CardGroupType {
    case event
    case category
}

struct RootNavigatorView: View {
    var body: some View {
        NavigationView {
            List {
                NavigationLink(destination: CreateCardGroupView(type: .event)) {
                    Label("Создать событие", systemImage: "calendar.badge.plus")
                }
                NavigationLink(destination: CreateCardGroupView(type: .category)) {
                    Label("Создать категорию", systemImage: "tag.badge.plus")
                }
            }
            .navigationTitle("Навигатор")
        }
    }
}

struct CreateCardGroupView: View {
    let type: CardGroupType
    
    @Environment(\.presentationMode) private var presentationMode
    @State private var selectedImage: UIImage? = nil
    @State private var showImageFormPicker = false
    @State private var showImageOptions = false
    @State private var imageSource: UIImagePickerController.SourceType = .photoLibrary
    @State private var titleText: String = ""
    @State private var locationText: String = ""
    @State private var showLocationSheet = false
    @State private var date: Date = Date()

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    ZStack {
                        if let image = selectedImage {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipped()
                                .cornerRadius(8)
                        } else {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.secondary.opacity(0.2))
                                .frame(height: 200)
                                .overlay(Text("No Image").foregroundColor(.secondary))
                        }
                    }
                    .onTapGesture {
                        showImageOptions = true
                    }
                }

                Section(header: Text(type == .event ? "Название события" : "Название категории")) {
                    TextField("Введите название", text: $titleText)
                }

                Section(header: Text("Местоположение")) {
                    HStack {
                        TextField("Местоположение", text: $locationText)
                        Button(action: { showLocationSheet = true }) {
                            Image(systemName: "magnifyingglass")
                        }
                    }
                }

                if type == .event {
                    Section(header: Text("Когда")) {
                        DatePicker(
                            "Дата и время",
                            selection: $date,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }
                }
            }
            Divider()
            HStack {
                Button("Отмена") {
                    presentationMode.wrappedValue.dismiss()
                }
                .frame(maxWidth: .infinity)
                Button("Сохранить") {
                    // save logic
                    presentationMode.wrappedValue.dismiss()
                }
                .disabled(titleText.isEmpty)
                .frame(maxWidth: .infinity)
            }
            .padding()
        }
        .navigationTitle(type == .event ? "Новое событие" : "Новая категория")
        .confirmationDialog("Добавить фото", isPresented: $showImageOptions, titleVisibility: .visible) {
            Button("Сфотографировать") {
                imageSource = .camera
                showImageFormPicker = true
            }
            Button("Выбрать из галереи") {
                imageSource = .photoLibrary
                showImageFormPicker = true
            }
            Button("Отмена", role: .cancel) {}
        }
        .sheet(isPresented: $showImageFormPicker) {
            ImageFormPicker(sourceType: imageSource, selectedImage: $selectedImage)
        }
        .sheet(isPresented: $showLocationSheet) {
            LocationPickerView(selectedLocation: $locationText)
        }
    }
}

// MARK: - ImageFormPicker
struct ImageFormPicker: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    @Binding var selectedImage: UIImage?
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImageFormPicker
        init(_ parent: ImageFormPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage { parent.selectedImage = image }
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - LocationPicker Stub
struct LocationPickerView: View {
    @Binding var selectedLocation: String
    @Environment(\.presentationMode) private var presentationMode
    var body: some View {
        NavigationView {
            Form {
                TextField("Введите адрес или выберите на карте", text: $selectedLocation)
            }
            .navigationTitle("Локация")
            .navigationBarItems(trailing: Button("Готово") { presentationMode.wrappedValue.dismiss() })
        }
    }
}

// MARK: - Previews
struct RootNavigatorView_Previews: PreviewProvider {
    static var previews: some View {
        RootNavigatorView()
    }
}
