import CoreData

final class DataController: ObservableObject {
    let container: NSPersistentContainer
    static let shared = DataController()

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Card") // Название .xcdatamodeld
        
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.loadPersistentStores { description, error in
            if let error = error {
                self.deletePersistentStore()
                fatalError("Core Data failed to load store: \(error.localizedDescription)")
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    func deletePersistentStore() {
        let coordinator = container.persistentStoreCoordinator
        if let store = container.persistentStoreDescriptions.first?.url {
            do {
                // Remove the store from the coordinator first
                if let storeRef = coordinator.persistentStore(for: store) {
                    try coordinator.remove(storeRef)
                }
                // Delete the actual sqlite file
                try FileManager.default.removeItem(at: store)
                // Also delete related SHM and WAL files
                try? FileManager.default.removeItem(at: store.deletingPathExtension().appendingPathExtension("shm"))
                try? FileManager.default.removeItem(at: store.deletingPathExtension().appendingPathExtension("wal"))
                print("Core Data store deleted.")
            } catch {
                print("Failed to delete Core Data store: \(error)")
            }
        }
    }
    
    func save() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Failed to save Core Data context: \(error)")
            }
        }
    }
}
