//
//  ActorRepository.swift
//  ActorKnowledge
//

import Foundation

final class ActorRepository: ObservableObject {
    static let shared = ActorRepository()
    
    @Published private(set) var actorMap: [String: ActorData] = [:]
    @Published private(set) var isLoaded = false
    @Published private(set) var loadingError: String?
    
    private let dataManager = DataManager()
    
    private init() {}
    
    func loadActorData() async {
        do {
            let data = try await dataManager.loadActorData()
            await MainActor.run {
                self.actorMap = data
                self.isLoaded = true
                self.loadingError = nil
            }
            print("✅ Loaded \(data.count) actors from JSON")
        } catch {
            await MainActor.run {
                self.loadingError = "Failed to load actor data: \(error.localizedDescription)"
                self.isLoaded = true
            }
            print("❌ Error loading actor data: \(error)")
        }
    }
    
    func getActorData(for name: String) -> ActorData? {
        return actorMap[name]
    }
    
    func findKnownActors(from cast: [(Int, String)], showCameos: Bool = true, excludeContent: String? = nil) -> [ActorProfile] {
        let actors = cast.compactMap { (_, name) in
            actorMap[name]?.profile
        }
        
        let filteredActors = actors.filter { actor in
            guard let excludeImdbId = excludeContent else { return true }
            
            let actorData = actorMap[actor.name]
            
            // Check if actor appears in other content besides the excluded one
            let otherMovies = actorData?.movies.filter { $0.imdbId != excludeImdbId } ?? []
            let otherTV = showCameos ?
                (actorData?.tv.filter { $0.imdbId != excludeImdbId } ?? []) :
                (actorData?.tv.filter { $0.imdbId != excludeImdbId && $0.episodes > 1 } ?? [])
            
            return !otherMovies.isEmpty || !otherTV.isEmpty
        }
        
        // Break down the sorting logic into a helper function
        return filteredActors.sorted { actor1, actor2 in
            let count1 = getContentCount(for: actor1, showCameos: showCameos, excludeContent: excludeContent)
            let count2 = getContentCount(for: actor2, showCameos: showCameos, excludeContent: excludeContent)
            return count1 > count2
        }
    }
    
    // Helper function to calculate content count for an actor
    private func getContentCount(for actor: ActorProfile, showCameos: Bool, excludeContent: String?) -> Int {
        guard let actorData = actorMap[actor.name] else { return 0 }
        
        let movies: [Movie]
        let tvShows: [TVShow]
        
        if let excludeImdbId = excludeContent {
            // Filter out the excluded content
            movies = actorData.movies.filter { $0.imdbId != excludeImdbId }
            tvShows = showCameos ?
                actorData.tv.filter { $0.imdbId != excludeImdbId } :
                actorData.tv.filter { $0.imdbId != excludeImdbId && $0.episodes > 1 }
        } else {
            // No exclusion
            movies = actorData.movies
            tvShows = showCameos ?
                actorData.tv :
                actorData.tv.filter { $0.episodes > 1 }
        }
        
        return movies.count + tvShows.count
    }
    
    func getMovies(for actor: ActorProfile) -> [Movie] {
        return actorMap[actor.name]?.movies.sorted { $0.popularity > $1.popularity } ?? []
    }
    
    func getTVShows(for actor: ActorProfile, showCameos: Bool = true) -> [TVShow] {
        let shows = actorMap[actor.name]?.tv ?? []
        let filteredShows = showCameos ? shows : shows.filter { $0.episodes > 1 }
        return filteredShows.sorted { $0.popularity > $1.popularity }
    }

    func getMoviesDirected(by name: String) -> [Movie] {
        var uniqueMovies: [String: Movie] = [:]

        for actorData in actorMap.values {
            for movie in actorData.movies where movie.directors.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                uniqueMovies[movie.imdbId] = movie
            }
        }

        return uniqueMovies.values.sorted { lhs, rhs in
            if lhs.voteAverage == rhs.voteAverage {
                if lhs.voteCount == rhs.voteCount {
                    return lhs.popularity > rhs.popularity
                }
                return lhs.voteCount > rhs.voteCount
            }
            return lhs.voteAverage > rhs.voteAverage
        }
    }
    
    func getAllActors() -> [ActorProfile] {
        return actorMap.compactMap { $0.value.profile }.sorted { $0.name < $1.name }
    }
    
    func searchActors(query: String) -> [ActorProfile] {
        let lowercaseQuery = query.lowercased()
        return actorMap.compactMap { $0.value.profile }
            .filter { $0.name.lowercased().contains(lowercaseQuery) }
            .sorted { $0.popularity > $1.popularity }
    }
    
    func reload() async {
        await loadActorData()
    }
}
