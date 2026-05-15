//
//  Card.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import CoreLocation

// MARK: - Card Model

enum CardState: String, Codable, CaseIterable, Identifiable {
    case initializing
    case analyzing
    case failure
    case success
    var id: String { rawValue }
}


@Model
final class Card {
    @Attribute(.unique) var id: UUID
    var searchString: String
    var isBusinessCard: Bool = true
    var state: CardState
    @Relationship var tags: [Tag] = []
    var vcfData: Data
    var imageBase64: String?
    var createdAt: Date = Date()
    var createdLatitude: Double?
    var createdLongitude: Double?
    var addressLatitude: Double?
    var addressLongitude: Double?
    
    var createdLocation: CLLocationCoordinate2D? {
        get {
            guard let lat = createdLatitude, let lon = createdLongitude else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
        set {
            createdLatitude = newValue?.latitude
            createdLongitude = newValue?.longitude
        }
    }
    var addressLocation: CLLocationCoordinate2D? {
        get {
            guard let lat = addressLatitude, let lon = addressLongitude else { return nil }
            return CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
        set {
            addressLatitude = newValue?.latitude
            addressLongitude = newValue?.longitude
        }
    }

    init(
        id: UUID = UUID(),
        searchString: String = "",
        state: CardState = .initializing,
        tags: [Tag] = [],
        imageBase64: String? = nil,
        vcfData: Data = Data(),
        createdLocation: CLLocationCoordinate2D? = nil,
        addressLocation: CLLocationCoordinate2D? = nil
    ) {
        self.id = id
        self.searchString = searchString
        self.state = state
        self.tags = tags
        self.imageBase64 = imageBase64
        self.vcfData = vcfData
        self.createdLatitude = createdLocation?.latitude
        self.createdLongitude = createdLocation?.longitude
        self.addressLatitude = addressLocation?.latitude
        self.addressLongitude = addressLocation?.longitude
    }
    
    
    public func delete() {
        self.modelContext?.delete(self)
    }
    
    
    static func create(imageBase64: String) -> Card{
        return Card(
            searchString: "",
            state: .initializing,
            tags: [],
            imageBase64: imageBase64,
            vcfData: Data()
        )
    }
    
    public func analyze() {
        let card = self;
        print("Starting analysis for card: \(card.id)")
        guard let imageBase64 = card.imageBase64 else { return }
        BusinessCardAnalyzerQueue.shared.analyze(card: card) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let responseString):
                    print("Analysis result for card \(card.id): \(responseString)")
                    if let data = responseString.data(using: .utf8),
                       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                        print("Parsed JSON: \(json)")
                        
                        
                        if json["visit_card"] as? Bool == false {
                            card.isBusinessCard = false
                            card.searchString = "Not a business card"
                            card.state = .failure;
                            return
                        }
                            
                        
                        
                        if let tagsData = try? JSONSerialization.data(withJSONObject: json["tags"]),
                           let tags = try? JSONDecoder().decode([JSONTag].self, from: tagsData) {
                            print("Raw tags from JSON: \(tags)")
                            let definedTags = tags.compactMap { tag -> Tag? in
                                let tagJson: [String: Any] = ["value": tag.value, "locales": tag.locales]
                                if let data = try? JSONSerialization.data(withJSONObject: tagJson),
                                   let jsonString = String(data: data, encoding: .utf8) {
                                    return Tag.define(from: jsonString)
                                }
                                return nil
                            }
                            print("Defined tags: \(definedTags.map { $0.value })")
                            card.tags = definedTags
                            card.tags.forEach { tag in
                                if let context = self.modelContext {
                                    print("Saving tag: \(tag.value)")
                                    context.insert(tag)
                                }
                            }
                        }
//
//                        if let tags = json["tags"] as? [[String: Any]] {
//
//                        }else{
//                            print("No tags found in JSON")
//                        }
//
                        if let vcfString = json["vcf"] as? String,
                           
                            //
                           
                            let vcfData = Data(base64Encoded: vcfString) ?? vcfString.data(using: .utf8) {
                            card.vcfData = vcfData
                        }
                        // Try to extract name from VCF if possible
                        if let vcfString = json["vcf"] as? String,
                           let vcfData = Data(base64Encoded: vcfString) ?? vcfString.data(using: .utf8),
                           let name = extractNameFromVCF(data: vcfData) {
                            card.searchString = name
                        } else {
                            card.searchString = "Business Card"
                        }
                        card.state = .success
                    } else {
                        print("Failed to parse JSON response for card \(card.id)")
                        card.state = .failure
                    }
                case .failure(_):
                    print("Analysis failed for card \(card.id)")
                    card.state = .failure
                }
            }
        }
    }
}
