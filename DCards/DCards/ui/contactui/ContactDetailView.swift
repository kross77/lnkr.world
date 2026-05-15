//
//  ContactDetailView.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//


import SwiftData
import UIKit
import Contacts
import ContactsUI
import SwiftUI
import Foundation

struct ContactDetailView: View {
    @State private var isEditing = false
    let card: Card
    @Environment(\.dismiss) private var dismiss
    
    @State private var mutableContact: CNMutableContact? = nil
    @Environment(\.modelContext) private var modelContext

    @State private var showShareSheet = false
    @State private var showActionSheet = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    init(card: Card) {
        self.card = card
        print("ContactDetailView init", card)
    }
        
    
    var body: some View {
        ZStack{
            ContactViewer(
                vcfData: card.vcfData,
                imageData: Data(base64Encoded: card.imageBase64 ?? ""),
                isEditing: isEditing,
                onComplete: { contact in
                    // update the contact
//                    card.searchString
                    card.vcfData = (try? CNContactVCardSerialization.data(with: [contact!])) ?? Data()
                    do {
                        try modelContext.save()
                    } catch {
                        print("Failed to save card: \(error)")
                    }
                    isEditing = false
                },
                onCancel: {
                    print("ContactViewer onCancel")
                    isEditing = false
                }
            )
            .id("\(card.id)-\(isEditing ? "editing" : "viewing")")
            .navigationBarBackButtonHidden(isEditing)
            .ignoresSafeArea()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if !isEditing {
                    HStack(spacing: 8) {
                        Button(action: {
                            showActionSheet = true
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.accentColor.opacity(0.5))
                                    .frame(width: 35, height: 35)
                                Image(systemName: "square.and.arrow.up")
                                    .foregroundColor(.white)
                                    .font(.system(size: 12, weight: .bold))
                            }
                        }
                        Button(action: {
                            withAnimation {
                                isEditing = true
                            }
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.accentColor.opacity(0.5))
                                    .frame(width: 35, height: 35)
                                Image(systemName: "pencil")
                                    .foregroundColor(.white)
                                    .font(.system(size: 12, weight: .bold))
                            }
                        }
                    }
                }
            }
        }
        .confirmationDialog("Contact Actions", isPresented: $showActionSheet, titleVisibility: .visible) {
            Button("Save to Contacts") {
                saveToContacts()
            }
            Button("Share Contact") {
                exportVCF()
            }
            Button("Cancel", role: .cancel) {}
        }
//        .sheet(isPresented: $showShareSheet) {
//            if let vcf = try? CNContactVCardSerialization.data(with: [mutableContact ?? (try? CNContactVCardSerialization.contacts(with: card.vcfData).first?.mutableCopy() as? CNMutableContact) ?? CNMutableContact()]) {
//                ShareSheet(
//                    isPresented: $showShareSheet,
//                    onSaveToContact: {
//                        saveToContacts()
//                        showShareSheet = false
//                    },
//                    onExportVCF: {
//                        exportVCF()
//                        showShareSheet = false
//                    },
//                    onExportCSV: {
//                        exportCSV()
//                        showShareSheet = false
//                    }
//                )
//            } else {
////                alertTitle = "Export Failed"
////                alertMessage = "Unable to export contact. Please check the VCF data."
////                showShareSheet = false
////                showAlert = true
//            }
//        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }
    
    @MainActor
    private func exportVCF() {
        let vcfData = card.vcfData
        if vcfData.isEmpty {
            alertTitle = "Export Failed"
            alertMessage = "Unable to export contact. Please check the VCF data."
            showAlert = true
            return
        }
        // Write VCF data to a temporary file named "exported.vcf"
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("exported.vcf")
        do {
            try vcfData.write(to: fileURL)
            let activityViewController = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
            if let rootVC = UIApplication.shared.windows.first?.rootViewController {
                rootVC.present(activityViewController, animated: true, completion: nil)
            }
        } catch {
            alertTitle = "Export Failed"
            alertMessage = "Unable to write VCF file."
            showAlert = true
        }
    }
    
    private func exportCSV() {
        let csvData = generateCSVData(from: card.vcfData)
        if csvData.isEmpty {
            alertTitle = "Export Failed"
            alertMessage = "Unable to convert VCF to CSV. Please check the VCF data."
            showAlert = true
            return
        }
        let activityViewController = UIActivityViewController(activityItems: [csvData], applicationActivities: nil)
        if let rootVC = UIApplication.shared.windows.first?.rootViewController {
            rootVC.present(activityViewController, animated: true, completion: nil)
        }
        
    }
        
    private func generateCSVData(from vcfData: Data) -> String {
        guard let vcfString = String(data: vcfData, encoding: .utf8) else { return "" }
        return vcfToCsv(vcfString: vcfString)
    }
        
    private func saveToContacts() {
        let store = CNContactStore()
        let saveRequest = CNSaveRequest()
        if let contact = try? CNContactVCardSerialization.contacts(with: card.vcfData).first?.mutableCopy() as? CNMutableContact {
            saveRequest.add(contact, toContainerWithIdentifier: nil)
            do {
                try store.execute(saveRequest)
            } catch {
                print("Failed to save contact: \(error)")
            }
        }
    }
    


    func vcfToCsv(vcfString: String) -> String {
        // 1. Cleanup unwanted parts (e.g., PHOTO, CHARSET headers, etc)
        var vcf = vcfString
        vcf = vcf.replacingOccurrences(of: ";", with: "")
        vcf = vcf.replacingOccurrences(of: #"CHARSET=.*:"#, with: ":", options: .regularExpression)
        vcf = vcf.replacingOccurrences(of: #"^PHOTO.*"#, with: "", options: .regularExpression)
        vcf = vcf.replacingOccurrences(of: #"^ .*\n"#, with: "", options: [.regularExpression, .caseInsensitive])

        // 2. Split into VCARDs
        let vcardBlocks = vcf
            .components(separatedBy: "END:VCARD")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.contains("BEGIN:VCARD") }
        
        // 3. Extract all field names (for columns)
        var allKeys: Set<String> = []
        var vcardDictionaries: [[String: String]] = []
        
        for vcard in vcardBlocks {
            var fields: [String: String] = [:]
            // Split by lines
            let lines = vcard
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            for line in lines {
                // Only parse lines with ':'
                guard let colonIndex = line.firstIndex(of: ":") else { continue }
                let key = String(line[..<colonIndex])
                    .components(separatedBy: ";").first? // remove stuff like "TEL;TYPE=CELL"
                    .uppercased() ?? ""
                let value = String(line[line.index(after: colonIndex)...])
                if key == "BEGIN" || key == "END" || key == "VERSION" || key.isEmpty { continue }
                fields[key] = value
                allKeys.insert(key)
            }
            if !fields.isEmpty {
                vcardDictionaries.append(fields)
            }
        }

        let sortedKeys = Array(allKeys).sorted()

        // 4. Build CSV string
        var csvRows: [String] = []
        // Header
        csvRows.append(sortedKeys.joined(separator: ";"))
        // Data rows
        for fields in vcardDictionaries {
            let row = sortedKeys.map { fields[$0] ?? "" }.joined(separator: ";")
            csvRows.append(row)
        }
        return csvRows.joined(separator: "\n")
    }
}
