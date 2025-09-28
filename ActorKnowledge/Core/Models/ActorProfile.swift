//
//  ActorProfile.swift
//  ActorKnowledge
//

import Foundation

struct ActorData: Codable {
    let profile: ActorProfile?
    let movies: [Movie]
    let tv: [TVShow]
}

struct ActorProfile: Codable, Identifiable {
    let tmdbId: Int
    let imdbId: String?
    let name: String
    let alsoKnownAs: [String]
    let gender: Int
    let knownForDepartment: String
    let homepage: String?
    let birthday: String?
    let deathday: String?
    let placeOfBirth: String?
    let age: Int?
    let biography: String
    let popularity: Double
    let profileUrl: String?
    let adult: Bool
    let externalIds: [String: AnyCodable] // Changed to handle mixed types
    let images: ActorImages
    let totalMovieCredits: Int
    let totalTvCredits: Int
    
    var id: Int { tmdbId }
    
    enum CodingKeys: String, CodingKey {
        case tmdbId = "tmdb_id"
        case imdbId = "imdb_id"
        case name
        case alsoKnownAs = "also_known_as"
        case gender
        case knownForDepartment = "known_for_department"
        case homepage
        case birthday
        case deathday
        case placeOfBirth = "place_of_birth"
        case age
        case biography
        case popularity
        case profileUrl = "profile_url"
        case adult
        case externalIds = "external_ids"
        case images
        case totalMovieCredits = "total_movie_credits"
        case totalTvCredits = "total_tv_credits"
    }
    
    var totalKnownContent: Int {
        totalMovieCredits + totalTvCredits
    }
    
    var externalIdsStringDict: [String: String] {
        var result: [String: String] = [:]
        for (key, value) in externalIds {
            if let stringValue = value.stringValue {
                result[key] = stringValue
            } else if let intValue = value.intValue {
                result[key] = String(intValue)
            }
        }
        return result
    }
}

struct ActorImages: Codable {
    let profiles: [String]
    let tagged: [String]
}

// Helper to handle mixed JSON types
struct AnyCodable: Codable {
    let value: Any
    
    var stringValue: String? {
        if let string = value as? String {
            return string
        } else if let int = value as? Int {
            return String(int)
        } else if let double = value as? Double {
            return String(Int(double))
        }
        return nil
    }
    
    var intValue: Int? {
        if let int = value as? Int {
            return int
        } else if let string = value as? String {
            return Int(string)
        } else if let double = value as? Double {
            return Int(double)
        }
        return nil
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let intValue = try? container.decode(Int.self) {
            value = intValue
        } else if let doubleValue = try? container.decode(Double.self) {
            value = doubleValue
        } else if let stringValue = try? container.decode(String.self) {
            value = stringValue
        } else if let boolValue = try? container.decode(Bool.self) {
            value = boolValue
        } else if container.decodeNil() {
            value = NSNull()
        } else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot decode value")
            )
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        if let intValue = value as? Int {
            try container.encode(intValue)
        } else if let doubleValue = value as? Double {
            try container.encode(doubleValue)
        } else if let stringValue = value as? String {
            try container.encode(stringValue)
        } else if let boolValue = value as? Bool {
            try container.encode(boolValue)
        } else {
            try container.encodeNil()
        }
    }
}
