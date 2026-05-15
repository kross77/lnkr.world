import SwiftUI

// Основное вью для галереи предпросмотра изображений
struct Scan7PreviewGalleryView: View {
    // Массив изображений для отображения
    let images: [UIImage]
    // Индекс изображения, с которого начинается просмотр
    var initialIndex: Int
    // Колбэк, вызывается при выборе изображения
    var onSelect: (UIImage) -> Void

    // Состояние для отслеживания текущего выбранного изображения
    @State private var selected: Int
    // Для анимаций SwiftUI между вью (не используется явно в коде, но можно применить для анимаций)
    @Namespace private var animation

    // Кастомный инициализатор с передачей selected через @State
    init(images: [UIImage], initialIndex: Int, onSelect: @escaping (UIImage) -> Void) {
        self.images = images
        self.initialIndex = initialIndex
        self.onSelect = onSelect
        // Инициализация состояния выбранного изображения
        _selected = State(initialValue: initialIndex)
    }

    var body: some View {
        ZStack {
            // Черный фон на весь экран
            Color.black.ignoresSafeArea()
            VStack {
                Spacer()
                // Основная область просмотра изображений — свайпается влево/вправо
                TabView(selection: $selected) {
                    // Отображаем каждое изображение как отдельную страницу
                    ForEach(images.indices, id: \.self) { idx in
                        Image(uiImage: images[idx])
                            .resizable()
                            .aspectRatio(1.75, contentMode: .fit) // Соотношение сторон для предпросмотра
                            .tag(idx) // Привязка для TabView
                            .padding(.horizontal, 32)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never)) // Скрыть индикатор страниц
                .frame(height: UIScreen.main.bounds.height * 0.55) // Ограничить высоту
                Spacer()
                // Галерея миниатюр снизу (кнопки выбора изображения)
                HStack(spacing: 22) {
                    ForEach(images.indices, id: \.self) { idx in
                        Button {
                            // При нажатии вызывается onSelect с выбранным изображением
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
                                        // Подсветка рамкой, если миниатюра выбрана
                                        .stroke(selected == idx ? Color.blue : Color.clear, lineWidth: 4)
                                )
                        }
                    }
                }
                .padding(.vertical, 16)
                .background(Color(white: 0.08).opacity(0.85)) // Темный полупрозрачный фон для миниатюр
                .cornerRadius(22)
                .padding(.bottom, 38) // Отступ снизу
            }
        }
    }
}

// MARK: - Helper

// Утилита для проверки, похожа ли новая картинка на одну из уже имеющихся (по хэшу)
enum Scan7PreviewGalleryHelper {
    /// Проверяет, есть ли в массиве похожие картинки (используется быстрый хэш)
    static func isSimilar(to new: UIImage, in images: [UIImage], threshold: Double = 0.15) -> Bool {
        guard let newHash = new.scan7FastHash() else { return false }
        for img in images {
            if let hash = img.scan7FastHash(),
               scan7HammingDistance(newHash, hash) < Int(Double(newHash.count) * threshold) {
                // Если Хэммингово расстояние между хэшами ниже порога — считаем, что изображение похоже
                return true
            }
        }
        return false
    }
}

// MARK: - UIImage extension

extension UIImage {
    /// Быстрый хэш для сравнения изображений: уменьшает размер до 8x8 и вытаскивает байты
    func scan7FastHash() -> [UInt8]? {
        guard let cg = self.cgImage else { return nil }
        let size = CGSize(width: 8, height: 8)
        UIGraphicsBeginImageContext(size)
        defer { UIGraphicsEndImageContext() }
        UIImage(cgImage: cg).draw(in: CGRect(origin: .zero, size: size))
        guard let small = UIGraphicsGetImageFromCurrentImageContext(),
              let data = small.cgImage?.dataProvider?.data as Data? else { return nil }
        // Преобразуем картинку в массив байт — это и есть "быстрый хэш"
        return [UInt8](data)
    }
}

/// Считает Хэммингово расстояние между двумя массивами байтов (чем меньше — тем картинки похожи)
func scan7HammingDistance(_ a: [UInt8], _ b: [UInt8]) -> Int {
    guard a.count == b.count else { return Int.max }
    // Суммируем количество несовпадающих байтов
    return zip(a, b).reduce(0) { $0 + ($1.0 == $1.1 ? 0 : 1) }
}
