//
//  AddPosterButton.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

struct AddPosterButton: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(.systemGray5))
                .frame(width: 120, height: 180)
            Image(systemName: "plus")
                .font(.system(size: 40, weight: .bold))
                .foregroundColor(.gray)
        }
        .shadow(radius: 2)
    }
}

