//
//  InactivePostersView.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

struct InactivePostersView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 16)], spacing: 20) {
                    ForEach(viewModel.inactivePosters) { poster in
                        PosterThumbnailView(poster: poster)
                            .onTapGesture {
                                viewModel.activePosters.append(poster)
                                dismiss()
                            }
                    }
                }
                .padding()
            }
            .navigationTitle("Choose a Poster")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

