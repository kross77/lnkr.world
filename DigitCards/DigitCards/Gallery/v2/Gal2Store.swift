import SwiftUI

struct Gal2CapturedPhoto: Identifiable, Equatable {
    let id: UUID
    let filename: String

    /// Лениво грузит изображение с диска (или возвращает nil)
    var image: UIImage? {
        let url = Gal2PhotoStore.photosDirectory.appendingPathComponent(filename)
        return UIImage(contentsOfFile: url.path)
    }

    static func ==(lhs: Gal2CapturedPhoto, rhs: Gal2CapturedPhoto) -> Bool {
        lhs.id == rhs.id
    }
}

@MainActor
final class Gal2PhotoStore: ObservableObject {
    @Published private(set) var photos: [Gal2CapturedPhoto] = []

    /// Папка для хранения всех фото (~/Documents/Gal2Photos)
    static let photosDirectory: URL = {
        let fm = FileManager.default
        let url = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Gal2Photos")
        if !fm.fileExists(atPath: url.path) {
            try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }()

    init() {
        loadPhotos()
    }

    // Добавить фото (например, после снимка камерой)
    func add(image: UIImage) {
        guard let resized = image.resized(to: 1000),
              let data = resized.jpegData(compressionQuality: 0.7) else { return }
        let id = UUID()
        let filename = "\(id.uuidString).jpg"
        let url = Self.photosDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            let photo = Gal2CapturedPhoto(id: id, filename: filename)
            photos.append(photo)
            saveIndex()
        } catch {
            print("Failed to save image: \(error)")
        }
    }

    func addCloned(image: UIImage) {
        add(image: image)
    }

    func addCloned(images: [UIImage]) {
        for image in images {
            addCloned(image: image)
        }
    }

    func clear() {
        let fm = FileManager.default
        for photo in photos {
            let url = Self.photosDirectory.appendingPathComponent(photo.filename)
            try? fm.removeItem(at: url)
        }
        photos.removeAll()
        saveIndex()
    }

    // -- Храним только массив имен файлов в index.json
    private func indexFileURL() -> URL {
        Self.photosDirectory.appendingPathComponent("index.json")
    }

    private func saveIndex() {
        let items = photos.map { ["id": $0.id.uuidString, "filename": $0.filename] }
        do {
            let data = try JSONSerialization.data(withJSONObject: items, options: [])
            try data.write(to: indexFileURL(), options: .atomic)
        } catch {
            print("Failed to save index: \(error)")
        }
    }

    private func loadPhotos() {
        let fm = FileManager.default
        let url = indexFileURL()
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [[String: String]] else { return }
        var loaded: [Gal2CapturedPhoto] = []
        for item in json {
            if let idStr = item["id"], let id = UUID(uuidString: idStr), let filename = item["filename"] {
                // проверяем, существует ли файл
                let fileURL = Self.photosDirectory.appendingPathComponent(filename)
                if fm.fileExists(atPath: fileURL.path) {
                    loaded.append(Gal2CapturedPhoto(id: id, filename: filename))
                }
            }
        }
        self.photos = loaded
    }
}

// MARK: - UIImage Resize helper
extension UIImage {
    func resized(to maxDimension: CGFloat) -> UIImage? {
        let size = self.size
        let ratio = min(maxDimension / size.width, maxDimension / size.height, 1)
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        self.draw(in: CGRect(origin: .zero, size: newSize))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage
    }
}
