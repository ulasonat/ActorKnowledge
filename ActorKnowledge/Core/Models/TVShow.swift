//
//  TVShow.swift
//  ActorKnowledge
//

import Foundation

struct TVShow: Codable, Identifiable {
    let title: String
    let year: Int?
    let imdbId: String
    let tmdbId: Int
    let character: String
    let episodes: Int
    let overview: String
    let genres: [String]
    let numberOfSeasons: Int
    let episodesTotal: Int
    let firstAirDate: String
    let lastAirDate: String
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let type: String
    let createdBy: [String]
    let posterPath: String?
    let backdropPath: String?
    
    var id: String { imdbId }
    
    enum CodingKeys: String, CodingKey {
        case title, year, character, episodes, overview, genres, type, popularity
        case imdbId = "imdb_id"
        case tmdbId = "tmdb_id"
        case numberOfSeasons = "number_of_seasons"
        case episodesTotal = "episodes_total"
        case firstAirDate = "first_air_date"
        case lastAirDate = "last_air_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case createdBy = "created_by"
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
