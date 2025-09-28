//
//  TMDBModels.swift
//  ActorKnowledge
//

import Foundation

struct TMDBSearchResponse: Codable {
    let results: [TMDBSearchResult]
    let totalResults: Int
    let totalPages: Int
    
    enum CodingKeys: String, CodingKey {
        case results
        case totalResults = "total_results"
        case totalPages = "total_pages"
    }
}

struct TMDBSearchResult: Codable, Identifiable {
    let id: Int
    let title: String?
    let name: String?
    let releaseDate: String?
    let firstAirDate: String?
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let voteAverage: Double
    let popularity: Double
    let mediaType: String?
    
    enum CodingKeys: String, CodingKey {
        case id, title, name, overview, popularity
        case releaseDate = "release_date"
        case firstAirDate = "first_air_date"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case mediaType = "media_type"
    }
    
    var displayTitle: String {
        return title ?? name ?? "Unknown Title"
    }
    
    var year: Int? {
        let dateString = releaseDate ?? firstAirDate
        guard let dateString = dateString, dateString.count >= 4 else { return nil }
        return Int(String(dateString.prefix(4)))
    }
}

extension TMDBSearchResult {
    var isLikelyShow: Bool {
        if let mediaType = mediaType?.lowercased() {
            if mediaType == "tv" { return true }
            if mediaType == "movie" { return false }
        }

        if let firstAirDate = firstAirDate, !firstAirDate.isEmpty {
            return true
        }

        if title == nil, let name = name, !name.isEmpty {
            return true
        }

        return false
    }
}

struct TMDBCombinedCredits: Codable {
    let cast: [TMDBCombinedCastCredit]
}

struct TMDBCombinedCastCredit: Codable {
    let id: Int
    let mediaType: String
    let title: String?
    let name: String?
    let character: String?
    let posterPath: String?
    let backdropPath: String?
    let overview: String?
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let releaseDate: String?
    let firstAirDate: String?
    let episodeCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case id
        case mediaType = "media_type"
        case title, name, character
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case overview
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case popularity
        case releaseDate = "release_date"
        case firstAirDate = "first_air_date"
        case episodeCount = "episode_count"
    }
}

struct TMDBPersonSearchResponse: Codable {
    let results: [TMDBPersonSearchResult]
}

struct TMDBPersonSearchResult: Codable, Identifiable {
    let id: Int
    let name: String
    let knownForDepartment: String?
    let profilePath: String?
    let popularity: Double

    enum CodingKeys: String, CodingKey {
        case id, name, popularity
        case knownForDepartment = "known_for_department"
        case profilePath = "profile_path"
    }
}

struct TMDBPersonDetails: Codable {
    let id: Int
    let name: String
    let biography: String
    let birthday: String?
    let deathday: String?
    let placeOfBirth: String?
    let profilePath: String?
    let knownForDepartment: String?
    let alsoKnownAs: [String]
    let popularity: Double
    let homepage: String?

    enum CodingKeys: String, CodingKey {
        case id, name, biography, birthday, deathday, homepage, popularity
        case placeOfBirth = "place_of_birth"
        case profilePath = "profile_path"
        case knownForDepartment = "known_for_department"
        case alsoKnownAs = "also_known_as"
    }
}

struct TMDBMovieDetails: Codable {
    let id: Int
    let title: String
    let overview: String
    let releaseDate: String
    let runtime: Int?
    let budget: Int
    let revenue: Int
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let posterPath: String?
    let backdropPath: String?
    let genres: [TMDBGenre]
    let credits: TMDBCredits
    let externalIds: TMDBExternalIds
    
    enum CodingKeys: String, CodingKey {
        case id, title, overview, runtime, budget, revenue, popularity, genres, credits
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case externalIds = "external_ids"
    }
}

struct TMDBTVDetails: Codable {
    let id: Int
    let name: String
    let overview: String
    let firstAirDate: String
    let lastAirDate: String?
    let numberOfSeasons: Int
    let numberOfEpisodes: Int
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let posterPath: String?
    let backdropPath: String?
    let genres: [TMDBGenre]
    let aggregateCredits: TMDBAggregateCredits
    let externalIds: TMDBExternalIds
    let type: String
    let createdBy: [TMDBCreator]
    
    enum CodingKeys: String, CodingKey {
        case id, name, overview, popularity, genres, type
        case firstAirDate = "first_air_date"
        case lastAirDate = "last_air_date"
        case numberOfSeasons = "number_of_seasons"
        case numberOfEpisodes = "number_of_episodes"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case aggregateCredits = "aggregate_credits"
        case externalIds = "external_ids"
        case createdBy = "created_by"
    }
}

struct TMDBGenre: Codable {
    let id: Int
    let name: String
}

struct TMDBCredits: Codable {
    let cast: [TMDBCastMember]
    let crew: [TMDBCrewMember]
}

struct TMDBAggregateCredits: Codable {
    let cast: [TMDBAggregateCastMember]
}

struct TMDBCastMember: Codable {
    let id: Int
    let name: String
    let character: String
    let profilePath: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, character
        case profilePath = "profile_path"
    }
}

struct TMDBAggregateCastMember: Codable {
    let id: Int
    let name: String
    let roles: [TMDBRole]
    let profilePath: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, roles
        case profilePath = "profile_path"
    }
    
    var character: String {
        roles.map { $0.character }.joined(separator: ", ")
    }
    
    var episodeCount: Int {
        roles.reduce(0) { $0 + ($1.episodeCount ?? 0) }
    }
}

struct TMDBRole: Codable {
    let character: String
    let episodeCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case character
        case episodeCount = "episode_count"
    }
}

struct TMDBCrewMember: Codable {
    let id: Int
    let name: String
    let job: String
}

struct TMDBCreator: Codable {
    let id: Int
    let name: String
}

struct TMDBExternalIds: Codable {
    let imdbId: String?
    
    enum CodingKeys: String, CodingKey {
        case imdbId = "imdb_id"
    }
}
