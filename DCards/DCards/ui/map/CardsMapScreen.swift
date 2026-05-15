//
//  Card.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//


import SwiftUI
import MapKit
import CoreLocation
import SwiftData


// === Аннотация для карты ===
class CardAnnotation: NSObject, MKAnnotation {
    let card: Card
    let coordinate: CLLocationCoordinate2D
    
    init(card: Card, coordinate: CLLocationCoordinate2D) {
        self.card = card
        self.coordinate = coordinate
    }
    
    var title: String? { card.searchString }
    var subtitle: String? { card.tags.map { $0.value }.joined(separator: ", ") }
}

// === Вьюшка для аннотации (превью) ===
class CardAnnotationView: MKAnnotationView {}

// === UIViewRepresentable для карты с кластерами и превью ===
struct ClusteredMapView: UIViewRepresentable {
    let cards: [Card]
    var onSelect: ((Card) -> Void)?
    var onClusterSelect: (([Card]) -> Void)?
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.register(CardAnnotationView.self, forAnnotationViewWithReuseIdentifier: "Card")
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "Cluster")
        mapView.showsUserLocation = false
        mapView.pointOfInterestFilter = .excludingAll
        mapView.setRegion(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 55.75, longitude: 37.61), span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)), animated: false)
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        mapView.removeAnnotations(mapView.annotations)
        let annotations = cards.compactMap { card -> CardAnnotation? in
            let loc = card.createdLocation ?? card.addressLocation
            if let loc = loc { return CardAnnotation(card: card, coordinate: loc) }
            return nil
        }
        mapView.addAnnotations(annotations)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        let parent: ClusteredMapView
        init(_ parent: ClusteredMapView) { self.parent = parent }
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let cluster = annotation as? MKClusterAnnotation {
                let view = mapView.dequeueReusableAnnotationView(withIdentifier: "Cluster", for: cluster) as? MKMarkerAnnotationView
                view?.markerTintColor = .systemBlue
                view?.glyphText = "\(cluster.memberAnnotations.count)"
                return view
            }
            guard let cardAnn = annotation as? CardAnnotation else { return nil }
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: "Card", for: cardAnn) as? CardAnnotationView
            view?.annotation = cardAnn
            view?.canShowCallout = false // Отключаем callout
            view?.clusteringIdentifier = "card"
            // Превьюшка-аватарка
            if let imageBase64 = cardAnn.card.imageBase64,
               let data = Data(base64Encoded: imageBase64),
               let img = UIImage(data: data) {
                view?.image = img.resizeImageTo(size: CGSize(width: 44, height: 44))
            } else {
                view?.image = UIImage(systemName: "person.crop.rectangle")
            }
            // Кнопка деталки
            let btn = UIButton(type: .detailDisclosure)
            view?.rightCalloutAccessoryView = btn
            return view
        }
        func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) {
            if let cardAnn = view.annotation as? CardAnnotation {
                parent.onSelect?(cardAnn.card)
            }
        }
        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            if let cardAnn = view.annotation as? CardAnnotation {
                parent.onSelect?(cardAnn.card)
            } else if let cluster = view.annotation as? MKClusterAnnotation {
                let cards = cluster.memberAnnotations.compactMap { ($0 as? CardAnnotation)?.card }
                parent.onClusterSelect?(cards)
            }
        }
    }
}

// Хелпер для ресайза UIImage
extension UIImage {
    func resizeImageTo(size: CGSize) -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, 0.0)
        self.draw(in: CGRect(origin: .zero, size: size))
        let resized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return resized
    }
}

struct CardsMapScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    // --- Пример данных, замени на свой источник! ---
    let cards: [Card]
    init() {
        // For mock data, create a ModelContainer and use its mainContext
        let container = try? ModelContainer(for: Tag.self)
        guard let context = container?.mainContext else {
            self.cards = []
            return
        }
        let mockTags: [Tag]  = [
            Tag.define(from: "{ \"value\": \"developer\", \"locales\": [\"ru\": \"разработчик\", \"en\": \"developer\" ] }"),
            Tag.define(from: "{ \"value\": \"designer\", \"locales\": [\"ru\": \"дизайнер\", \"en\": \"designer\" ] }"),
            Tag.define(from: "{ \"value\": \"manager\", \"locales\": [\"ru\": \"менеджер\", \"en\": \"manager\" ] }"),
            Tag.define(from: "{ \"value\": \"marketing\", \"locales\": [\"ru\": \"маркетинг\", \"en\": \"marketing\" ] }"),
            Tag.define(from: "{ \"value\": \"sales\", \"locales\": [\"ru\": \"продажи\", \"en\": \"sales\" ] }")
        ].compactMap { $0 }
        
        self.cards = [
            Card(
                searchString: "Иван Иванов",
                tags: [mockTags[0], mockTags[1]],
                imageBase64: businessCardsPreviews[0],
                vcfData: "BEGIN:VCARD\nVERSION:3.0\nFN:Иван Иванов\nORG:Swift\nEND:VCARD".data(using: .utf8)!,
                createdLocation: CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
            ),
            Card(
                searchString: "Ольга Смирнова",
                tags: [mockTags[2], mockTags[3]],
                imageBase64: businessCardsPreviews[1],
                vcfData: "BEGIN:VCARD\nVERSION:3.0\nFN:Ольга Смирнова\nORG:B2B\nEND:VCARD".data(using: .utf8)!,
                createdLocation: CLLocationCoordinate2D(latitude: 55.751, longitude: 37.621)
            ),
            Card(
                searchString: "Петр Петров",
                tags: [mockTags[0], mockTags[4]],
                imageBase64: businessCardsPreviews[2],
                vcfData: "BEGIN:VCARD\nVERSION:3.0\nFN:Петр Петров\nORG:UI/UX\nEND:VCARD".data(using: .utf8)!,
                createdLocation: CLLocationCoordinate2D(latitude: 55.752, longitude: 37.622)
            ),
            Card(
                searchString: "Анна Кузнецова",
                tags: [mockTags[1], mockTags[3]],
                imageBase64: businessCardsPreviews[3],
                vcfData: "BEGIN:VCARD\nVERSION:3.0\nFN:Анна Кузнецова\nORG:Digital\nEND:VCARD".data(using: .utf8)!,
                createdLocation: CLLocationCoordinate2D(latitude: 55.753, longitude: 37.623)
            ),
            Card(
                searchString: "Сергей Волков",
                tags: [mockTags[2], mockTags[4]],
                imageBase64: businessCardsPreviews[4],
                vcfData: "BEGIN:VCARD\nVERSION:3.0\nFN:Сергей Волков\nORG:Data\nEND:VCARD".data(using: .utf8)!,
                createdLocation: CLLocationCoordinate2D(latitude: 55.754, longitude: 37.624)
            )
        ]
    }
    
    
    @State private var selectedCard: Card?
    @State private var clusterCards: [Card]? = nil
    @State private var showContactDetail: Bool = false
    var body: some View {
        NavigationStack {
            VStack {
                ClusteredMapView(cards: cards, onSelect: { card in
                    self.selectedCard = card
                    self.clusterCards = nil
                    self.showContactDetail = true
                }, onClusterSelect: { cards in
                    withAnimation {
                        self.clusterCards = cards
                    }
                })
                .edgesIgnoringSafeArea(.all)
                .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in
                    if clusterCards != nil {
                        withAnimation {
                            clusterCards = nil
                        }
                    }
                })
                if let clusterCards = clusterCards {
                    GeometryReader { geo in
                        HStack {
                            Spacer()
                            NavigationView {
                                List(clusterCards, id: \ .id) { card in
                                    NavigationLink(destination: ContactDetailView(card: card)) {
                                        HStack(spacing: 12) {
                                            CardImageView(imageBase64: card.imageBase64, title: card.searchString)
                                            VStack(alignment: .leading) {
                                                Text(card.searchString)
                                                if !card.tags.isEmpty {
                                                    Text(card.tags.map { $0.value }.joined(separator: ", "))
                                                        .font(.caption)
                                                        .foregroundColor(.secondary)
                                                }
                                            }
                                        }
                                    }
                                }
                                .navigationTitle("Карточки в кластере")
                                .toolbar {
                                    ToolbarItem(placement: .cancellationAction) {
                                        Button("Закрыть") {
                                            withAnimation { self.clusterCards = nil }
                                        }
                                    }
                                }
                            }
                            .frame(height: geo.size.height)
                            .background(Color(.systemBackground).opacity(0.95))
                            .cornerRadius(20)
                            .shadow(radius: 10)
                            .modifier(SlideFadeIn())
                        }
                    }
                    .edgesIgnoringSafeArea(.all)
                }
            }
            .navigationDestination(isPresented: $showContactDetail) {
                if let card = selectedCard {
                    ContactDetailView(card: card)
                }
            }
        }
    }
}

// === Для предпросмотра в SwiftUI Canvas ===
struct CardsMapScreen_Previews: PreviewProvider {
    static var previews: some View {
        CardsMapScreen()
    }
}

// Custom modifier for smooth slide+fade in
struct SlideFadeIn: ViewModifier {
    @State private var show = false
    func body(content: Content) -> some View {
        content
            .opacity(show ? 1 : 0)
            .offset(y: show ? 0 : 50)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: show)
            .onAppear { show = true }
    }
}
