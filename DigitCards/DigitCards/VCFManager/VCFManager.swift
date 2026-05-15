import SwiftUI
import Contacts
import ContactsUI

struct VCFManagerView: View {
    @StateObject var store = ContactsStore()
    @State private var first = ""
    @State private var last = ""
    @State private var editingIndex: Int? = nil
    @State private var showEditor = false

    var body: some View {
        NavigationView {
            VStack {
                HStack {
                    TextField("First name", text: $first).textFieldStyle(RoundedBorderTextFieldStyle())
                    TextField("Last name", text: $last).textFieldStyle(RoundedBorderTextFieldStyle())
                    Button("Add") {
                        let c = CNMutableContact()
                        c.givenName = first
                        c.familyName = last
                        store.add(c)
                        first = ""; last = ""
                    }.disabled(first.isEmpty)
                }
                .padding()

                List {
                    ForEach(Array(store.contacts.enumerated()), id: \.offset) { idx, contact in
                        Button("\(contact.givenName) \(contact.familyName)") {
                            editingIndex = idx
                            showEditor = true
                        }
                    }
                }
            }
            .navigationTitle("My Contacts")
        }
        .sheet(isPresented: $showEditor) {
            if let idx = editingIndex {
                ContactEditorWrapper(contact: store.contacts[idx]) { updated in
                    store.update(updated, at: idx)
                    showEditor = false
                }
            }
        }
    }
}

struct ContactEditorWrapper: UIViewControllerRepresentable {
    var contact: CNMutableContact
    var onDone: (CNMutableContact) -> Void

    func makeUIViewController(context: Context) -> UINavigationController {
        let editor = CNContactViewController(forNewContact: contact)
        editor.delegate = context.coordinator
        editor.allowsEditing = true
        editor.allowsActions = false

        let nav = UINavigationController(rootViewController: editor)
        return nav
    }

    func updateUIViewController(_ ui: UINavigationController, context: Context) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(onDone)
    }

    class Coordinator: NSObject, CNContactViewControllerDelegate {
        var onDone: (CNMutableContact) -> Void

        init(_ onDone: @escaping (CNMutableContact) -> Void) {
            self.onDone = onDone
        }

        func contactViewController(_ controller: CNContactViewController, didCompleteWith contact: CNContact?) {
            controller.dismiss(animated: true) {
                if let new = contact?.mutableCopy() as? CNMutableContact {
                    self.onDone(new)
                }
            }
        }
    }
}

