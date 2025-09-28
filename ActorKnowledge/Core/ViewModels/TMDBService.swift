//
//  TMDBService.swift
//  ActorKnowledge
//

import Foundation

class TMDBService: ObservableObject {
    private let baseURL = "https://api.themoviedb.org/3"
    private var apiKey: String
    
    init() {
        // Embedded API key with fallback to user defaults
        self.apiKey = UserDefaults.standard.string(forKey: "TMDB_API_KEY") ?? "256ececd9af1fe69b68b2565b6eca47f"
    }
    
    func updateAPIKey(_ key: String) {
        self.apiKey = key
    }
    
    private func fetch(_ url: URL, retries: Int = 5) async throws -> Data {
        var backoff = 1.0
        
        for attempt in 0..<retries {
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 429 {
                    // Rate limited, wait longer
                    try await Task.sleep(nanoseconds: UInt64(backoff * 2 * 1_000_000_000))
                    backoff = min(backoff * 2, 32)
                    continue
                }
                
                return data
            } catch {
                if attempt == retries - 1 {
                    throw error
                }
            }
            
            try await Task.sleep(nanoseconds: UInt64(backoff * 1_000_000_000))
            backoff = min(backoff * 2, 32)
        }
        
        throw URLError(.timedOut)
    }
    
    func search(query: String, mediaType: String) async throws -> [TMDBSearchResult] {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "\(baseURL)/search/\(mediaType)?api_key=\(apiKey)&query=\(encodedQuery)"
        
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        
        let data = try await fetch(url)
        let response = try JSONDecoder().decode(TMDBSearchResponse.self, from: data)
        return response.results
    }
    
    func getMovieDetails(id: Int) async throws -> TMDBMovieDetails {
        let urlString = "\(baseURL)/movie/\(id)?api_key=\(apiKey)&append_to_response=credits,external_ids"
        
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        
        let data = try await fetch(url)
        return try JSONDecoder().decode(TMDBMovieDetails.self, from: data)
    }
    
    func getTVDetails(id: Int) async throws -> TMDBTVDetails {
        let urlString = "\(baseURL)/tv/\(id)?api_key=\(apiKey)&append_to_response=aggregate_credits,external_ids"
        
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        
        let data = try await fetch(url)
        return try JSONDecoder().decode(TMDBTVDetails.self, from: data)
    }

    func getPersonCombinedCredits(id: Int) async throws -> TMDBCombinedCredits {
        let urlString = "\(baseURL)/person/\(id)/combined_credits?api_key=\(apiKey)"

        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }

        let data = try await fetch(url)
        return try JSONDecoder().decode(TMDBCombinedCredits.self, from: data)
    }

    func searchPeople(query: String) async throws -> [TMDBPersonSearchResult] {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "\(baseURL)/search/person?api_key=\(apiKey)&query=\(encodedQuery)"

        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }

        let data = try await fetch(url)
        let response = try JSONDecoder().decode(TMDBPersonSearchResponse.self, from: data)
        return response.results
    }

    func getPersonDetails(id: Int) async throws -> TMDBPersonDetails {
        let urlString = "\(baseURL)/person/\(id)?api_key=\(apiKey)&append_to_response=external_ids,images"

        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }

        let data = try await fetch(url)
        return try JSONDecoder().decode(TMDBPersonDetails.self, from: data)
    }
}
