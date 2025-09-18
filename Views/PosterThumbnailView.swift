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
        Image(uiImage: poster.image)
            .resizable()
            .scaledToFill()
            .frame(width: 120, height: 180)
            .clipped()
            .cornerRadius(10)
            .shadow(radius: 4)
    }
}
