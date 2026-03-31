//
//  TMDBService.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation

enum TMDBError: Error, LocalizedError {
    case missingAPIKey
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "TMDB API key not found in Config.plist."
        case .invalidURL: return "Could not build a valid search URL."
        }
    }
}

struct TMDBService {
    private static var apiKey: String {
        guard
            let path = Bundle.main.path(forResource: "Config", ofType: "plist"),
            let dict = NSDictionary(contentsOfFile: path),
            let key = dict["TMDBApiKey"] as? String
        else {
            // Config.plist must be added to the Xcode target and contain TMDBApiKey.
            fatalError("TMDB API key missing — add Config.plist to the app target.")
        }
        return key
    }

    static func searchMovies(query: String) async throws -> [TMDBMovie] {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "https://api.themoviedb.org/3/search/movie?api_key=\(apiKey)&query=\(encodedQuery)") else {
            throw TMDBError.invalidURL
        }

        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(MovieSearchResponse.self, from: data)
        return decoded.results
    }
}

struct MovieSearchResponse: Codable {
    let results: [TMDBMovie]
}
