//
//  TMDBSearchResultsView.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

struct TMDBSearchResultsView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            VStack {
                TextField("Search for a movie...", text: $viewModel.searchText, onCommit: performSearch)
                    .padding()
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .submitLabel(.search)

                if isLoading {
                    ProgressView("Loading...")
                        .padding()
                } else if let errorMessage = errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .padding()
                } else {
                    List(viewModel.searchResults) { movie in
                        NavigationLink(
                            destination: MovieDetailView(movie: movie, viewModel: viewModel)
                        ) {
                            HStack {
                                AsyncImage(url: movie.posterURL) { phase in
                                    switch phase {
                                    case .empty:
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 50, height: 75)
                                            .cornerRadius(6)
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 50, height: 75)
                                            .cornerRadius(6)
                                    case .failure:
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 50, height: 75)
                                            .overlay(Image(systemName: "photo"))
                                            .cornerRadius(6)
                                    @unknown default:
                                        EmptyView()
                                    }
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(movie.title)
                                        .font(.headline)
                                    Text(movie.releaseDate)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("TMDB Search")
        }
    }

    private func performSearch() {
        let q = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        TMDBService.searchMovies(query: q) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let movies):
                    viewModel.searchResults = movies
                case .failure(let error):
                    viewModel.searchResults = []
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}
