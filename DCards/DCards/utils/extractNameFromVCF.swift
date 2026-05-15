//
//  extractNameFromVCF.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//
import SwiftData
import Foundation

// MARK: - VCF Name Extraction Helper

func extractNameFromVCF(data: Data) -> String? {
    guard let text = String(data: data, encoding: .utf8) else { return nil }
    // Look for a line like "FN:John Doe"
    if let fnLine = text.components(separatedBy: .newlines).first(where: { $0.uppercased().hasPrefix("FN:") }) {
        return fnLine.dropFirst(3).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    return nil
}
