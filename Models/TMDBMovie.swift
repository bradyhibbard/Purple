//
//  TMDBMovie.swift
//  Postr
//
//  Created by Brady Hibbard on 9/18/25.
//

import Foundation

struct TMDBMovie: Identifiable, Codable {
    let id: Int
    let title: String
    let releaseDate: String
    let posterPath: String?
    let overview: String?

    var posterURL: URL? {
        guard let path = posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(path)")
    }

    enum CodingKeys: String, CodingKey {
        case id, title, overview
        case releaseDate = "release_date"
        case posterPath = "poster_path"
    }
}

