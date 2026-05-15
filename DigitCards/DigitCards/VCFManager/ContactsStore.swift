import Foundation
import Contacts

class ContactsStore: ObservableObject {
    @Published var contacts: [CNMutableContact] = []
    let fileURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("contacts.dat")
    }()
    
    init() { load() }
    
    func add(_ contact: CNMutableContact) {
        contacts.append(contact)
        save()
    }
    
    func update(_ contact: CNMutableContact, at index: Int) {
        contacts[index] = contact
        save()
    }
    
    func save() {
        do {
            let data = try NSKeyedArchiver.archivedData(withRootObject: contacts, requiringSecureCoding: true)
            try data.write(to: fileURL)
        } catch { print("Save failed:", error) }
    }
    
    func load() {
        do {
            let data = try Data(contentsOf: fileURL)
            if let arr = try NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, CNMutableContact.self], from: data)
                as? [CNMutableContact] {
                contacts = arr
            }
        } catch { contacts = [] }
    }
}
