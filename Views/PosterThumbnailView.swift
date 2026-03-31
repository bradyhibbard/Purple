//
//  PosterThumbnailView.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

struct PosterThumbnailView: View {
    let poster: Poster

    var body: some View {
        Group {
            if let ui = poster.image {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray5))
                    Image(systemName: "photo")
                        .font(.system(size: 28, weight: .regular))
                        .foregroundColor(.gray)
                }
            }
        }
        .frame(width: 120, height: 180)
        .clipped()
        .cornerRadius(10)
        .shadow(radius: 4)
    }
}
