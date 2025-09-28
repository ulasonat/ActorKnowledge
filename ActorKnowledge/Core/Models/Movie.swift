//
//  Movie.swift
//  ActorKnowledge
//

import Foundation

struct Movie: Codable, Identifiable {
    let title: String
    let year: Int?
    let imdbId: String
    let tmdbId: Int
    let character: String
    let overview: String
    let genres: [String]
    let runtime: Int?
    let releaseDate: String
    let budget: Int
    let revenue: Int
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let posterPath: String?
    let backdropPath: String?
    let directors: [String]
    let writers: [String]
    
    var id: String { imdbId }
    
    enum CodingKeys: String, CodingKey {
        case title, year, character, overview, genres, runtime, budget, revenue, popularity, directors, writers
        case imdbId = "imdb_id"
        case tmdbId = "tmdb_id"
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
    }
    
    var posterURL: String? {
        guard let posterPath = posterPath else { return nil }
        return "https://image.tmdb.org/t/p/w500\(posterPath)"
    }
    
    var backdropURL: String? {
        guard let backdropPath = backdropPath else { return nil }
        return "https://image.tmdb.org/t/p/w1280\(backdropPath)"
    }
    
    var imdbURL: String {
        "https://www.imdb.com/title/\(imdbId)/"
    }
    
    var displayYear: String {
        guard let year = year else { return "Unknown" }
        return String(year)
    }
}
