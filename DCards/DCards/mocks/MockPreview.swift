//
//  MockPreview.swift
//  DCards
//
//  Created by Ales Krasouski on 06/07/2025.
//

import SwiftUI

#Preview {
    let image = UIImage.fromBase64(businessCardsPreviews[0])
    VStack(alignment: .center){
        Text("Business Card Preview")
            .font(.headline)
            .padding()
        if let image = image {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 200, height: 200)
                .padding()
        } else {
            Text("No image available")
                .foregroundColor(.red)
                .padding()
        }
        CardImageView(imageBase64: businessCardsPreviews[0], title: "John Doe")
            .padding()
            
    }
}
