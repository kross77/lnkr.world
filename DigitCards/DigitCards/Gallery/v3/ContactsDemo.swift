//
//  ContentView.swift
//  DigitCards
//
//  Created by Ales Krasouski on 04/07/2025.
//


import SwiftUI

struct ContactsContentView: View {
    @State private var addresses: [String] = ["123 Main St, New York"]
    @State private var phones: [String] = ["+1 123-456-7890"]
    @State private var isPresentingAdd = false
    @State private var newValue = ""
    @State private var addType: AddType?

    enum AddType { case address, phone }
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Addresses")) {
                    ForEach(addresses, id: \.self) { address in
                        Text(address)
                    }
                    .onDelete { addresses.remove(atOffsets: $0) }
                }
                
                Section(header: Text("Phones")) {
                    ForEach(phones, id: \.self) { phone in
                        Text(phone)
                    }
                    .onDelete { phones.remove(atOffsets: $0) }
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationTitle("Contacts")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        addType = .address
                        newValue = ""
                        isPresentingAdd = true
                    } label: {
                        Image(systemName: "plus.square.on.square")
                        Text("Address")
                    }
                    Button {
                        addType = .phone
                        newValue = ""
                        isPresentingAdd = true
                    } label: {
                        Image(systemName: "plus.circle")
                        Text("Phone")
                    }
                }
            }
            .sheet(isPresented: $isPresentingAdd) {
                VStack {
                    Text(addType == .address ? "Add New Address" : "Add New Phone")
                        .font(.headline)
                    TextField(addType == .address ? "Enter address" : "Enter phone number", text: $newValue)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding()
                    HStack {
                        Button("Cancel") {
                            isPresentingAdd = false
                        }
                        Spacer()
                        Button("Add") {
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                if addType == .address {
                                    addresses.append(trimmed)
                                } else if addType == .phone {
                                    phones.append(trimmed)
                                }
                            }
                            isPresentingAdd = false
                        }
                    }
                    .padding()
                }
                .padding()
            }
        }
    }
}
