//
//  ContactEditorViewController.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//


import SwiftUI
import UIKit
import Contacts
import ContactsUI

// MARK: - UIKit Controller

class ContactEditorViewController: UIViewController, CNContactViewControllerDelegate {
    private var isEditorPresented = false
    

   
    private func presentContactEditor(scrollOffset: Binding<CGFloat>) {
        guard !isEditorPresented else { return }
        isEditorPresented = true

        // Sample editable contact
        let contact = CNMutableContact()
        contact.givenName = "John"
        contact.familyName = "Doe"
        contact.emailAddresses = [
            CNLabeledValue(label: CNLabelWork, value: "john@example.com" as NSString)
        ]

        let contactVC = CNContactViewController(forNewContact: contact)
        contactVC.delegate = self
        contactVC.allowsActions = false
        contactVC.allowsEditing = true
        contactVC.hidesBottomBarWhenPushed = true
        contactVC.navigationItem.hidesBackButton = true
        contactVC.navigationItem.leftBarButtonItem = nil // Remove system Cancel
        contactVC.navigationItem.rightBarButtonItem = nil // Remove system Done

        let nav = UINavigationController(rootViewController: contactVC)
        nav.setNavigationBarHidden(true, animated: false) // Hide system nav bar

        // Add custom bar with AsyncImage background
        let customBar = UIHostingController(rootView:
            ZStack {
                AsyncImage(url: URL(string: "https://images.unsplash.com/photo-1605098293544-25f4c32344c8?q=80&w=1035&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D")) { phase in
                    switch phase {
                    case .empty:
                        Color.clear
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Color.gray
                    @unknown default:
                        Color.clear
                    }
                }
                .ignoresSafeArea()
                .frame(height: 250)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                CustomEditorBar(
                    onCancel: { [weak self] in self?.dismissEditor() },
                    onSave: { [weak self] in self?.saveAndDismiss(contact) },
                    scrollOffset: scrollOffset
                )
            }
        )
    
        customBar.view.translatesAutoresizingMaskIntoConstraints = false
        nav.view.addSubview(customBar.view)
        NSLayoutConstraint.activate([
            customBar.view.leadingAnchor.constraint(equalTo: nav.view.leadingAnchor),
            customBar.view.trailingAnchor.constraint(equalTo: nav.view.trailingAnchor),
            customBar.view.topAnchor.constraint(equalTo: nav.view.topAnchor),
        ])

        present(nav, animated: true)
    }

    private func saveAndDismiss(_ contact: CNContact) {
        saveToVCF(contact)
        dismiss(animated: true)
    }

    @objc private func dismissEditor() {
        dismiss(animated: true)
    }

    // MARK: - CNContactViewControllerDelegate

    func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?) {
        print("Contact editing completed")
        if let contact = contact {
            saveToVCF(contact)
        }
        dismiss(animated: true)
    }

    private func saveToVCF(_ contact: CNContact) {
        do {
            let data = try CNContactVCardSerialization.data(with: [contact])
            let vcfString = String(data: data, encoding: .utf8) ?? "No VCF data"
            print("✅ VCF edited: \(vcfString)")
            //showAlert(title: "Saved", message: url.lastPathComponent)
        } catch {
            print("❌ Error saving VCF: \(error)")
            //showAlert(title: "Error", message: error.localizedDescription)
        }
    }
    

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(.init(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - SwiftUI Wrapper

struct ContactEditorView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ContactEditorViewController {
        ContactEditorViewController()
    }

    func updateUIViewController(_ uiViewController: ContactEditorViewController, context: Context) {}
}

// MARK: - SwiftUI Custom Bar
struct CustomEditorBar: View {
    var onCancel: () -> Void
    var onSave: () -> Void
    @Binding var scrollOffset: CGFloat
    var body: some View {
        let height = max(50, 250 - scrollOffset)
        HStack {
            Button("Cancel", action: onCancel)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.red)
                .padding(.leading, 16)
            Spacer()
            Button("Save", action: onSave)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.accentColor)
                .padding(.trailing, 16)
        }
        .frame(height: height)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.07), radius: 4, x: 0, y: 2)
        .animation(.easeInOut(duration: 0.2), value: height)
    }
}


// MARK: - SwiftUI Preview
#Preview {
    struct PreviewWrapper: View {
        @State private var showEditor = false
        var body: some View {
            VStack(alignment: .center, spacing: 20) {
                Button("Edit Contact") {
                    print("Edit Contact tapped")
                    showEditor = true
                }
                .font(.title2)
                .padding()
            }
            .sheet(isPresented: $showEditor) {
                ContactEditorView()
            }
            .safeAreaPadding()
        }
    }
    return PreviewWrapper()
}
