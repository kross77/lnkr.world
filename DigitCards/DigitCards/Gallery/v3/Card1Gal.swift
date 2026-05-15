import SwiftUI
import CoreData
import ContactsUI

// --------- SwiftUI Gallery View ----------
struct Card1Gal: View {
    @EnvironmentObject var cardStore: CardStore
    @State private var selected: BusinessCard? = nil

    var body: some View {
        
        NavigationView {
            
            ScrollView {
                let cols = [GridItem(.adaptive(minimum: 100))]
                LazyVGrid(columns: cols, spacing: 2) {
                    ForEach(cardStore.cards) { bc in
                        if let img = bc.image {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 100)
                                .clipped()
                                .onTapGesture { selected = bc }
                        } else {
                            Rectangle()
                                .fill(Color.gray)
                                .frame(height: 100)
                                .onTapGesture { selected = bc }
                        }
                    }
                }
                .padding(2)
                Scan12DemoContentView()
                    .environmentObject(cardStore)
            }
            .navigationTitle("Cards Gallery")
            .sheet(item: $selected) { bc in
                ContactEditScreen(
                    contact: Binding(get: {bc.contact}, set: { new in
                        print("contact editing", new);
                    })
                )
            }
            
            
        }
    }
}


struct ContactEditScreen: View {
    @Environment(\.presentationMode) var presentationMode
    @Binding var contact: CNMutableContact
    @State var isEditing = false;

    var body: some View {
        ZStack(alignment: .bottom) {
            // Your UIKit wrapped CNContactViewController
            ContactEditViewController(
                contact: contact,
                isEditing: self.isEditing,
                onDone: { presentationMode.wrappedValue.dismiss() }
            )
            .id(isEditing)
            // Your custom bottom bar
            // Bottom action panel
                       HStack(spacing: 40) {
                           // Close or Cancel
                           Button(action: {
                               if isEditing {
                                   isEditing = false
                               }
                               presentationMode.wrappedValue.dismiss()
                           }) {
                               Image(systemName: isEditing ? "xmark" : "xmark")
                                   .font(.system(size: 22, weight: .bold))
                           }

                           if !isEditing {
                               // Share
                               Button(action: {
                                   // handle share
                               }) {
                                   Image(systemName: "square.and.arrow.up")
                                       .font(.system(size: 22, weight: .bold))
                               }
                           }

                           if !isEditing {
                               // Edit (only when not editing)
                               Button(action: {
                                   isEditing = true
                               }) {
                                   Image(systemName: "pencil")
                                       .font(.system(size: 22, weight: .bold))
                               }
                           }

                           // Save (shows as Save-to-Contacts icon, only when editing)
                           if isEditing {
                               Button(action: {
                                   // handle save logic
                                   isEditing = false;
                               }) {
                                   Image(systemName: "tray.and.arrow.down")
                                       .font(.system(size: 22, weight: .bold))
                               }
                           }
                       }
                       .padding(.horizontal, 32)
                       .padding(.vertical, 16)
                       .background(
                           .ultraThinMaterial, in: Capsule()
                       )
                       .overlay(
                           Capsule()
                               .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                       )
                       .padding(.bottom, 24)
                   }
                   .ignoresSafeArea()
    }
}


// --------- Single Card Viewer ----------
struct Card1GalViewer: View {
    let bc: BusinessCard
    @ObservedObject var cardStore: CardStore
    @Environment(\.presentationMode) var presentationMode
    @State private var showEditSheet = false

    var body: some View {
        VStack(spacing: 16) {
            if let img = bc.image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .cornerRadius(8)
                    .shadow(radius: 4)
                    .padding()
            }

            Text("\(bc.contact.givenName) \(bc.contact.familyName)")
                .font(.title2)
                .bold()

            if !bc.tags.isEmpty {
                Text(bc.tags.joined(separator: ", "))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Divider().padding(.vertical)

            Button(action: { showEditSheet = true }) {
                Label("Редактировать", systemImage: "pencil")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)
            .sheet(isPresented: $showEditSheet) {
                ContactEditViewController(
                    contact: bc.contact,
                    isEditing: true,
                    onDone: {
                        print(bc.contact)
                    }
                )
            }

            Spacer()

            Button(role: .destructive) {
                cardStore.deleteCard(bc)
                presentationMode.wrappedValue.dismiss()
            } label: {
                Label("Удалить карточку", systemImage: "trash")
            }
            .padding()
        }
        .navigationTitle("Просмотр карты")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// --------- Edit Sheet View ----------
struct BusinessCardEditView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var cardStore: CardStore
    @State var businessCard: BusinessCard

    @State private var name: String
    @State private var tagsString: String

    init(cardStore: CardStore, businessCard: BusinessCard) {
        self.cardStore = cardStore
        self._businessCard = State(initialValue: businessCard)
        self._name = State(initialValue: "\(businessCard.contact.givenName) \(businessCard.contact.familyName)")
        self._tagsString = State(initialValue: businessCard.tags.joined(separator: ", "))
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Имя")) {
                    TextField("Имя", text: $name)
                }
                Section(header: Text("Теги")) {
                    TextField("Теги через запятую", text: $tagsString)
                }
            }
            .navigationBarTitle("Редактировать", displayMode: .inline)
            .navigationBarItems(leading: Button("Отмена") {
                presentationMode.wrappedValue.dismiss()
            }, trailing: Button("Сохранить") {
                let tags = tagsString.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                cardStore.updateCard(businessCard, fullName: name, tags: tags)
                presentationMode.wrappedValue.dismiss()
            })
        }
    }
}

// --------- Add to CardStore ----------
extension CardStore {
    func updateCard(_ businessCard: BusinessCard, fullName: String, tags: [String]) {
        do {
            let mo = try context.existingObject(with: businessCard.objectID) as! Card
            // Optionally split full name into parts
            let components = fullName.split(separator: " ", maxSplits: 1).map(String.init)
            let updatedContact = businessCard.contact
            if components.count > 0 { updatedContact.givenName = components[0] }
            if components.count > 1 { updatedContact.familyName = components[1] }
            mo.vcfData = try CNContactVCardSerialization.data(with: [updatedContact])
            mo.tagList = tags
            mo.searchString = ([fullName] + tags).joined(separator: " ").lowercased()
            try context.save()
            fetchAll()
        } catch {
            print("Failed to update:", error)
        }
    }
}

struct ContactEditViewController: UIViewControllerRepresentable {
    let contact: CNMutableContact
    var isEditing: Bool
    var onDone: () -> Void

    class Coordinator: NSObject, CNContactViewControllerDelegate {
        var parent: ContactEditViewController
        init(_ parent: ContactEditViewController) { self.parent = parent }
        func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?) {
            viewController.dismiss(animated: true)
            parent.onDone()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UINavigationController {
        let vc: CNContactViewController
        if isEditing {
            vc = CNContactViewController(forNewContact: contact)
            vc.allowsEditing = true
        } else {
            vc = CNContactViewController(for: contact)
            vc.allowsEditing = false
        }
        vc.delegate = context.coordinator
        vc.allowsActions = false
        return UINavigationController(rootViewController: vc)
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}

