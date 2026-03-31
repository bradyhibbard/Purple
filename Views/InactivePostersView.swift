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

    @State private var selectedPoster: Poster?
    @State private var showActions = false
    @State private var showAddPosterScreen = false

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 16)], spacing: 20) {

                    // Existing inactive posters
                    ForEach(viewModel.inactivePosters) { poster in
                        PosterThumbnailView(poster: poster)
                            .onTapGesture {
                                selectedPoster = poster
                                showActions = true
                            }
                    }

                    // MARK: Add New Poster Tile
                    Button {
                        showAddPosterScreen = true
                    } label: {
                        VStack {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(UIColor.secondarySystemBackground))
                                    .frame(width: 120, height: 180)
                                    .overlay(
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 40))
                                            .foregroundColor(.accentColor)
                                    )
                            }
                            Text("Add New")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
            .navigationTitle("Choose a Poster")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }

            // Action chooser: Set Active or Delete from Library
            .confirmationDialog(
                "What would you like to do?",
                isPresented: $showActions,
                presenting: selectedPoster
            ) { poster in
                Button("Set Active") {
                    viewModel.activatePoster(poster)
                    dismiss() // mirrors your original behavior on select
                }
                Button("Delete from Library", role: .destructive) {
                    viewModel.deletePosterFromLibrary(poster)
                }
                Button("Cancel", role: .cancel) { }
            } message: { poster in
                Text(poster.title)
            }

            // Add New Poster Sheet
            .sheet(isPresented: $showAddPosterScreen) {
                TMDBSearchResultsView(viewModel: viewModel)
            }
        }
    }
}
