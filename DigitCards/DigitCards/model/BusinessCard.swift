import CoreData
import SwiftUI
import Contacts
import ContactsUI
import Foundation

// MARK: — Расширяем строку для преобразования CNContact.identifier → UUID
private extension String {
    var toUUID: UUID {
        UUID(uuidString: self) ?? UUID()
    }
}

// MARK: — Core Data модель Card
@objc(Card)
public class Card: NSManagedObject { }

enum CardState: String, CaseIterable, Codable {
    case initializing
    case failure
    case success
}

extension Card {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Card> {
        NSFetchRequest<Card>(entityName: "Card")
    }

    @NSManaged public var searchString: String?
    @NSManaged public var state: String
    @NSManaged public var id: UUID
    @NSManaged public var vcfData: Data
    @NSManaged public var imageBase64: String?
    @NSManaged
    public var tags: String?
    
    var cardState: CardState {
            get {
                CardState(rawValue: state) ?? .initializing // Default to .initializing
            }
            set {
                state = newValue.rawValue
            }
        }
    
    var tagList: [String] {
        get {
            guard let data = tags?.data(using: .utf8) else { return [] }
            return (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                tags = String(data: data, encoding: .utf8)
            } else {
                tags = nil
            }
        }
    }
    
}



extension Card: Identifiable { }


struct BusinessCardSchema: Codable {
    let vcf: String?
    let visit_card: Bool
    let tags: [String]?
}

extension UIImage {
    static func fromBase64(_ base64: String) -> UIImage? {
        guard let data = Data(base64Encoded: base64),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }
}



// MARK: — Бизнес-модель, используемая в UI
struct BusinessCard: Identifiable {
    let objectID: NSManagedObjectID
    var contact: CNMutableContact
    var tags: [String]
    var image: UIImage?

    var id: UUID { contact.identifier.toUUID }

    init(cardMO: Card) throws {
        objectID = cardMO.objectID
        if cardMO.vcfData == nil {
            let cn = try CNContactVCardSerialization.contacts(with: cardMO.vcfData).first!
            contact = cn.mutableCopy() as! CNMutableContact
        }else{
            contact = CNMutableContact()
        }
        
        tags = cardMO.tagList
        if let base64 = cardMO.imageBase64, !base64.isEmpty {
            image = UIImage.fromBase64(base64)
        }
    }
}

// MARK: — Управление карточками, импорт/экспорт, редактирование через ContactsUI
class CardStore: NSObject, ObservableObject, CNContactViewControllerDelegate {
    let context: NSManagedObjectContext
    @Published var cards: [BusinessCard] = []
    private var onEditCompletion: (() -> Void)?

    init(context: NSManagedObjectContext) {
        self.context = context
        super.init()
        fetchAll()
    }
    
    func createPendingCard(image: UIImage?) throws -> Card {
        let mo = Card(context: context)
        mo.id = UUID()
        mo.cardState = .initializing
        mo.searchString = ""
        mo.vcfData = Data() // Empty for now; fill later
        mo.tagList = []
        if let img = image, let d = img.jpegData(compressionQuality: 0.7) {
            mo.imageBase64 = d.base64EncodedString()
        }
        try context.save()
        fetchAll()
        return mo
    }
    
    func updateAnalyzedCard(_ objectID: NSManagedObjectID, json: String, image: UIImage?) {
        do {
            let mo = try context.existingObject(with: objectID) as! Card
            let jsonData = Data(json.utf8)
            let card = try JSONDecoder().decode(BusinessCardSchema.self, from: jsonData)
            if let vcf = card.vcf, let vcfData = vcf.data(using: .utf8) {
                mo.vcfData = vcfData
            }
            mo.tagList = card.tags ?? []
            if let img = image, let d = img.jpegData(compressionQuality: 0.7) {
                mo.imageBase64 = d.base64EncodedString()
            }
            mo.cardState = .success
            try context.save()
            fetchAll()
        } catch {
            print("Failed to update analyzed card:", error)
            updateCardState(objectID: objectID, to: .failure)
        }
    }

    func fetchAll() {
        let req = Card.fetchRequest()
        let results = (try? context.fetch(req)) ?? []
        cards = results.compactMap { try? BusinessCard(cardMO: $0) }
    }

    func importVCF(_ vcfString: String, image: UIImage? = nil, tags: [String] = []) throws {
        guard let data = vcfString.data(using: .utf8) else {
            throw NSError(domain: "ImportVCF", code: 1, userInfo: [NSLocalizedDescriptionKey: "VCF string is not valid UTF-8"])
        }
        let contacts = try CNContactVCardSerialization.contacts(with: data)
        for cn in contacts {
            let mo = Card(context: context)
            mo.id = UUID()
            mo.vcfData = try CNContactVCardSerialization.data(with: [cn])
            mo.tagList = tags
            let fullName = "\(cn.givenName) \(cn.familyName)"
            mo.searchString = ([fullName] + tags).joined(separator: " ").lowercased()
            if let img = image, let d = img.jpegData(compressionQuality: 0.7) {
                mo.imageBase64 = d.base64EncodedString()
            }
        }
        try context.save()
        fetchAll()
    }

    func exportVCF(_ bc: BusinessCard) throws -> Data {
        try CNContactVCardSerialization.data(with: [bc.contact])
    }

    func editCard(_ bc: BusinessCard, presenter: UIViewController, completion: @escaping () -> Void) {
        print("edit card", bc.contact)
        let immutable = bc.contact.copy() as! CNContact
        let vc = CNContactViewController(for: immutable)
        vc.delegate = self
        vc.allowsEditing = true
        vc.allowsActions = false

        onEditCompletion = { [weak self] in
            guard let self = self else { return }
            do {
                let mo = try self.context.existingObject(with: bc.objectID) as! Card
                let updated = vc.contact.mutableCopy() as! CNMutableContact
                mo.vcfData = try CNContactVCardSerialization.data(with: [updated])
                let fullName = "\(updated.givenName) \(updated.familyName)"
                mo.searchString = fullName.lowercased()
                try self.context.save()
                self.fetchAll()
            } catch {
                print("Failed to update:", error)
            }
            completion()
        }

        presenter.present(vc, animated: true)
    }

    func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?) {
        viewController.dismiss(animated: true)
        if contact != nil {
            onEditCompletion?()
        }
    }

    func deleteCard(_ bc: BusinessCard) {
        do {
            let mo = try context.existingObject(with: bc.objectID)
            context.delete(mo)
            try context.save()
            fetchAll()
        } catch {
            print("Delete failed:", error)
        }
    }
    
    func updateCardState(objectID: NSManagedObjectID, to newState: CardState) {
            do {
                let mo = try context.existingObject(with: objectID) as! Card
                mo.cardState = newState
                try context.save()
                fetchAll() // if you want UI to update
            } catch {
                print("Failed to update state:", error)
            }
        }
}


actor BusinessCardAnalysisQueue {
    typealias AnalysisTask = (NSManagedObjectID, String, (Result<String, Error>) -> Void)
    private var queue: [AnalysisTask] = []
    private var isProcessing = false
    weak var cardStore: CardStore? // Add this if needed

    init(cardStore: CardStore?) {
        self.cardStore = cardStore
    }

    func enqueue(objectID: NSManagedObjectID, base64: String, completion: @escaping (Result<String, Error>) -> Void) {
        queue.append((objectID, base64, completion))
        processNextIfNeeded()
    }

    private func processNextIfNeeded() {
        guard !isProcessing, !queue.isEmpty else { return }
        isProcessing = true
        let (objectID, base64, completion) = queue.removeFirst()
        Task { [weak self] in
            await self?.cardStore?.updateCardState(objectID: objectID, to: .initializing)
            analizeBusinessCardImage(imageBase64: base64) { result in
                Task { @MainActor [weak self] in
                    switch result {
                    case .success:
                        await self?.cardStore?.updateCardState(objectID: objectID, to: .success)
                    case .failure:
                        await self?.cardStore?.updateCardState(objectID: objectID, to: .failure)
                    }
                    completion(result)
                    await self?.finishProcessing()
                }
            }
        }
    }

    private func finishProcessing() async {
        isProcessing = false
        processNextIfNeeded()
    }
}
