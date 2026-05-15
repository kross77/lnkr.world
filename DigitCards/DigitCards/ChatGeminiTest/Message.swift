//
//  Message.swift
//  DigitCards
//
//  Created by Ales Krasouski on 07/06/2025.
//
import Foundation

struct Message: Identifiable {
    let id = UUID()
    let content: String
    let isUser: Bool
}
