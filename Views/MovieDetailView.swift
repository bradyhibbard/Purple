//
//  MovieDetailView.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import SwiftUI

struct MovieDetailView: View {
    let movie: TMDBMovie
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: AppViewModel

    @State private var isDownloading = false
    @State private var downloadSuccess = false
    @State private var errorMessage: String? = nil

    var body: some View {
        VStack(spacing: 20) {
            if let url = movie.posterURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .cornerRadius(10)
                            .shadow(radius: 5)
                            .padding()
                    case .failure:
                        Image(systemName: "photo")
                    @unknown default:
                        EmptyView()
                    }
                }
            }

            Text(movie.title)
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if isDownloading {
                ProgressView("Downloading...")
            } else {
                Button("Add to Posters") {
                    downloadPoster()
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }

            if let error = errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
        .padding()
    }

    private func downloadPoster() {
        guard let url = movie.posterURL else {
            errorMessage = "No poster URL found."
            return
        }

        isDownloading = true
        errorMessage = nil

        URLSession.shared.dataTask(with: url) { data, response, error in
            DispatchQueue.main.async {
                isDownloading = false

                if let data = data {
                    // MovieDetailView.swift (inside downloadPoster() after writing data)
                    let safeTitle = slugify(movie.title)
                    let filename = "\(movie.id)-\(safeTitle).jpg"
                    let fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                        .appendingPathComponent(filename)

                    do {
                        try data.write(to: fileURL)

                        // ⬇️ store just the filename
                        let newPoster = Poster(
                            id: UUID(),
                            title: movie.title,
                            imagePath: filename,
                            isActive: false
                        )

                        viewModel.addInactivePoster(newPoster)
                        dismiss()
                    } catch {
                        errorMessage = "Failed to save poster."
                    }
                } else {
                    errorMessage = "Failed to download image."
                }
            }
        }.resume()
    }

    private func slugify(_ s: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        var slug = s
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "“", with: "\"")
            .replacingOccurrences(of: "”", with: "\"")
            .lowercased()
            .components(separatedBy: allowed.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
        if slug.isEmpty { slug = "poster" }
        return String(slug.prefix(80))

    }
}

