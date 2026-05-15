//
//  Image.swift
//  DCards
//
//  Created by Ales Krasouski on 05/07/2025.
//

import SwiftUI


extension UIImage {
    static func fromBase64(_ base64: String) -> UIImage? {
        guard let data = Data(base64Encoded: base64),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }
    
    func resizedTo(width targetWidth: CGFloat) -> UIImage? {
        let scale = targetWidth / self.size.width
        let targetHeight = self.size.height * scale
        let size = CGSize(width: targetWidth, height: targetHeight)
        UIGraphicsBeginImageContextWithOptions(size, false, self.scale)
        self.draw(in: CGRect(origin: .zero, size: size))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage
    }
    
    
    func toBase64(compressionQuality: CGFloat = 0.8) -> String? {
        guard let jpegData = self.jpegData(compressionQuality: compressionQuality) else { return nil }
        return jpegData.base64EncodedString()
    }
}
