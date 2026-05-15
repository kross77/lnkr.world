import SwiftUI
import Vision

/// Represents a detected piece of information on the business card
enum InfoType: String, Identifiable, CaseIterable {
    case name
    case companyName    = "company_name"
    case jobTitle       = "job_title"
    case phone
    case email
    case address
    case social
    case url
    case text

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .name:         return "person.fill"
        case .companyName:  return "building.2.fill"
        case .jobTitle:     return "briefcase.fill"
        case .phone:        return "phone.fill"
        case .email:        return "envelope.fill"
        case .address:      return "map.fill"
        case .social:       return "network"
        case .url:          return "link"
        case .text:         return "text.alignleft"
        }
    }

    /// Initialize from Gemini’s “label” field
    init(label: String) {
        switch label {
        case "name":              self = .name
        case "company_name":      self = .companyName
        case "job_title":         self = .jobTitle
        case "phone":             self = .phone
        case "email":             self = .email
        case "address":           self = .address
        case "social":            self = .social
        case "url":               self = .url
        default:                  self = .text
        }
    }
}

struct InfoItem: Identifiable {
    let id = UUID()
    let type: InfoType
    var text: String
}

/// SwiftUI view for a bubble with info and edit/delete actions
struct InfoBubbleView: View {
    @Binding var item: InfoItem
    let onDelete: () -> Void

    @State private var isEditing = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: item.type.icon)
            Text(item.text)
                .lineLimit(1)
            Spacer(minLength: 0)
            Button(action: { isEditing = true }) {
                Image(systemName: "pencil")
            }
            Button(action: onDelete) {
                Image(systemName: "trash")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray5))
        .cornerRadius(16)
        .sheet(isPresented: $isEditing) {
            NavigationView {
                Form {
                    Section(header: Text("Edit Info")) {
                        TextField("Value", text: $item.text)
                    }
                }
                .navigationBarItems(
                    leading: Button("Cancel") { isEditing = false },
                    trailing: Button("Done") { isEditing = false }
                )
                .navigationTitle("Edit \(item.type.rawValue.capitalized)")
            }
        }
    }
}

/// SwiftUI ImagePicker wrapper
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .camera
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            parent.selectedImage = info[.originalImage] as? UIImage
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

struct ScannerContentView: View {
    @State private var showingPicker = false
    @State private var uiImage: UIImage?
    @State private var infoItems: [InfoItem] = []

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                ZStack {
                    if let image = uiImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 300)
                    } else {
                        Rectangle()
                            .fill(Color(.systemGray6))
                            .frame(height: 300)
                            .overlay(Text("Tap \"Capture\" to scan").foregroundColor(.gray))
                    }
                }

                ScrollView(.vertical) {
                    LazyVStack(spacing: 8) {
                        ForEach($infoItems) { $item in
                            InfoBubbleView(item: $item) {
                                infoItems.removeAll { $0.id == item.id }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()

                HStack {
                    Button(action: { showingPicker = true }) {
                        Label("Capture / Pick Card", systemImage: "camera")
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    Button(action: save) {
                        Label("Save", systemImage: "square.and.arrow.down")
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal)
            }
            .navigationTitle("Scan Business Card")
            .sheet(isPresented: $showingPicker) {
                ImagePicker(selectedImage: $uiImage)
                    .onDisappear(perform: recognizeText)
            }
        }
    }

    private func recognizeText() {
        guard let image = uiImage, let cg = image.cgImage else { return }

        // 1. First do raw OCR
        let req: VNRecognizeTextRequest = VNRecognizeTextRequest { request, _ in
            // No [weak self] — capture self directly
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                return
            }

            let fullText = observations
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")

            // 2. Then hand that to Gemini
            GeminiService.shared.parseContact(from: fullText) { json in
                guard let items = json?["items"] as? [[String: Any]] else { return }

                let parsed: [InfoItem] = items.compactMap { dict -> InfoItem? in
                    guard
                        let value = dict["value"] as? String,
                        let label = dict["label"] as? String
                    else { return nil }

                    let type = InfoType(label: label)
                    return InfoItem(type: type, text: value)
                }

                DispatchQueue.main.async {
                    self.infoItems = parsed
                }
            }
        }

        req.recognitionLevel = VNRequestTextRecognitionLevel.accurate

        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            try? handler.perform([req])
        }
    }

    private func save() {
        // Handle saving infoItems array
        print("Saving items: \(infoItems)")
    }
}
