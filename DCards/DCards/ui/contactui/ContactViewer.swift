//
//  ContactViewer.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//
import SwiftData
import UIKit
import Contacts
import ContactsUI
import SwiftUI

struct ContactViewer: UIViewControllerRepresentable {
    let vcfData: Data
    var imageData: Data? = nil
    var isEditing: Bool = true
    var onComplete: ((CNContact?) -> Void)?
    var onCancel: (() -> Void)? = nil
    
    var dissmissAction: (() -> Void)? = nil
    
    
    func makeCoordinator() -> Coordinator {
            Coordinator(onComplete: onComplete, onCancel: onCancel)
    }
    
    class Coordinator: NSObject, CNContactViewControllerDelegate {
            var onComplete: ((CNContact?) -> Void)?
            var onCancel: (() -> Void)?
            weak var navigationController: UINavigationController?
            weak var contactVC: CNContactViewController?
            init(
                onComplete: ((CNContact?) -> Void)?,
                onCancel: (() -> Void)?
            ) {
                self.onComplete = onComplete
                self.onCancel = onCancel
            }
            func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?) {
                if let contact = contact {
                    // ✅ The user tapped **Save**, and `contact` contains the saved/updated contact
                    print("Saved! New given name: \(contact.givenName)")
                    onComplete?(contact)
                } else {
                    // ❌ The user tapped **Cancel**, so `contact` is nil
                    print("User canceled editing.")
                    onCancel?()
                }
                
                // Можно закрыть VC через rootVC.dismiss(animated: true)
            }
        
        func dismiss() {
            print("Dismiss called", navigationController)
                navigationController?.dismiss(animated: true)
            }
        }
    
    func defineContact() -> CNContact {
        let contacts = (try? CNContactVCardSerialization.contacts(with: vcfData)) ?? []
        if let contact = contacts.first {
            
//            if isEditing {
                let mutableContact = contact.mutableCopy() as! CNMutableContact
                if let imageData = imageData {
                    mutableContact.imageData = imageData
                }
                return mutableContact
//            } else {
//                if let imageData = imageData {
//                    contact.imageData = imageData
//                }
//                return contact
//            }
        } else {
            return  CNContact() // return an empty contact if no valid data
        }
    }
    

    func makeUIViewController(context: Context) -> UINavigationController {
        print("ContactViewer makeUIViewController", isEditing)
        let contacts = (try? CNContactVCardSerialization.contacts(with: vcfData)) ?? []
        let contactVC: CNContactViewController
        
        let contact =  defineContact()
        if isEditing {
            contactVC = CNContactViewController(forNewContact: contact)
        }else{
            contactVC = CNContactViewController(for: contact)
        }
        
        
        contactVC.delegate = context.coordinator
        
        contactVC.allowsActions = !isEditing // disable actions if not editing
        contactVC.allowsEditing = isEditing
        contactVC.navigationItem.hidesBackButton = true
        contactVC.navigationItem.rightBarButtonItem = nil
        contactVC.navigationItem.title = ""
        
        
        let navigationController = UINavigationController(rootViewController: contactVC)
        
        context.coordinator.navigationController = navigationController // <-- save the reference to the navigation controller
    
            
//        // Добавляем ваш кастомный header поверх стандартного navigationBar
//        let customBar = UIHostingController(rootView: CustomNavigationBar(
//            onSave: {
//                context.coordinator.dismiss()
//            }
//        ))
//        customBar.view.backgroundColor = .clear
//        customBar.view.translatesAutoresizingMaskIntoConstraints = false
//
//        navigationController.navigationBar.addSubview(customBar.view)
//        customBar.didMove(toParent: navigationController)
//
//
//        NSLayoutConstraint.activate([
//            customBar.view.topAnchor.constraint(equalTo: navigationController.navigationBar.topAnchor),
//            customBar.view.leadingAnchor.constraint(equalTo: navigationController.navigationBar.leadingAnchor),
//            customBar.view.trailingAnchor.constraint(equalTo: navigationController.navigationBar.trailingAnchor),
//            customBar.view.bottomAnchor.constraint(equalTo: navigationController.navigationBar.bottomAnchor)
//        ])
//        navigationController.setNavigationBarHidden(true, animated: false) // hide the system navigation bar
        return navigationController
    }
    
   

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}

struct CustomNavigationBar: View {
    var onSave: (() -> Void)
    var body: some View {
        HStack {
            Button(action: {
                // Handle back action
            }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.white)
            }
            Spacer()
            Text("Contact Details")
                .foregroundColor(.white)
                .font(.headline)
            Spacer()
            Button(action: {
                onSave();
                // Handle edit action
            }) {
                Image(systemName: "pencil")
                    .foregroundColor(.white)
            }
        }
        .padding()
    }
}
