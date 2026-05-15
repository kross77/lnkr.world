import SwiftUI

struct Scan6PreviewGalleryView: View {
    let images: [UIImage]
    var initialIndex: Int
    var onSelect: (UIImage) -> Void

    @State private var selected: Int
    @Namespace private var animation

    init(images: [UIImage], initialIndex: Int, onSelect: @escaping (UIImage) -> Void) {
        self.images = images
        self.initialIndex = initialIndex
        self.onSelect = onSelect
        _selected = State(initialValue: initialIndex)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
                Spacer()
                TabView(selection: $selected) {
                    ForEach(images.indices, id: \.self) { idx in
                        Image(uiImage: images[idx])
                            .resizable()
                            .aspectRatio(1.75, contentMode: .fit)
                            .tag(idx)
                            .padding(.horizontal, 32)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .frame(height: UIScreen.main.bounds.height * 0.55)
                Spacer()
                HStack(spacing: 22) {
                    ForEach(images.indices, id: \.self) { idx in
                        Button {
                            onSelect(images[idx])
                        } label: {
                            Image(uiImage: images[idx])
                                .resizable()
                                .aspectRatio(1.75, contentMode: .fill)
                                .frame(width: 130, height: 74)
                                .cornerRadius(14)
                                .shadow(radius: 3)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(selected == idx ? Color.blue : Color.clear, lineWidth: 4)
                                )
                        }
                    }
                }
                .padding(.vertical, 16)
                .background(Color(white: 0.08).opacity(0.85))
                .cornerRadius(22)
                .padding(.bottom, 38)
            }
        }
    }
}

// MARK: - Helper

enum Scan6PreviewGalleryHelper {
    static func isSimilar(to new: UIImage, in images: [UIImage], threshold: Double = 0.15) -> Bool {
        guard let newHash = new.scan6FastHash() else { return false }
        for img in images {
            if let hash = img.scan6FastHash(), scan6HammingDistance(newHash, hash) < Int(Double(newHash.count) * threshold) {
                return true
            }
        }
        return false
    }
}

extension UIImage {
    func scan6FastHash() -> [UInt8]? {
        guard let cg = self.cgImage else { return nil }
        let size = CGSize(width: 8, height: 8)
        UIGraphicsBeginImageContext(size)
        defer { UIGraphicsEndImageContext() }
        UIImage(cgImage: cg).draw(in: CGRect(origin: .zero, size: size))
        guard let small = UIGraphicsGetImageFromCurrentImageContext(),
              let data = small.cgImage?.dataProvider?.data as Data? else { return nil }
        return [UInt8](data)
    }
}

func scan6HammingDistance(_ a: [UInt8], _ b: [UInt8]) -> Int {
    guard a.count == b.count else { return Int.max }
    return zip(a, b).reduce(0) { $0 + ($1.0 == $1.1 ? 0 : 1) }
}
