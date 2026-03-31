//
//  Poster.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

// Poster.swift (computed path-aware image)
import Foundation
import SwiftUI
import UIKit

struct Poster: Identifiable, Codable {
    let id: UUID
    let title: String
    let imagePath: String      // can be a filename (preferred) or an absolute path (legacy)
    var isActive: Bool

    private var resolvedFileURL: URL {
        // If it's already an absolute filesystem path, use it as-is
        if imagePath.hasPrefix("/") {
            return URL(fileURLWithPath: imagePath)
        }
        // If it looks like a file URL string (rare), handle that too
        if imagePath.hasPrefix("file://"), let url = URL(string: imagePath) {
            return url
        }
        // Otherwise treat it as a filename under Documents
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(imagePath)
    }

    var image: UIImage? {
        UIImage(contentsOfFile: resolvedFileURL.path)
    }
}



