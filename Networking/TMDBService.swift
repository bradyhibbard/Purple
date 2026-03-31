//
//  TMDBService.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation

struct TMDBService {
    static let apiKey = "19b441fa41f37522eccea14ca2575f56" // replace this

    static func searchMovies(query: String, completion: @escaping (Result<[TMDBMovie], Error>) -> Void) {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "https://api.themoviedb.org/3/search/movie?api_key=\(apiKey)&query=\(encodedQuery)"

        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "Invalid URL", code: 0)))
            return
        }

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "No data", code: 1)))
                return
            }

            do {
                let decoded = try JSONDecoder().decode(MovieSearchResponse.self, from: data)
                completion(.success(decoded.results))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}

struct MovieSearchResponse: Codable {
    let results: [TMDBMovie]
}

