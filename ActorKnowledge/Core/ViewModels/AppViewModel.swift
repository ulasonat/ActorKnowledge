//
//  AppViewModel.swift
//  ActorKnowledge
//

import SwiftUI
import Combine

struct DirectorSummary: Equatable, Identifiable {
    let id: Int
    let name: String
    let knownForDepartment: String?
    let profilePath: String?
    let popularity: Double

    var profileURL: URL? {
        guard let profilePath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(profilePath)")
    }
}

struct ExploreContent {
    let movies: [ExploreItem]
    let shows: [ExploreItem]
}

struct ExploreItem: Identifiable, Hashable {
    enum MediaKind {
        case movie
        case tv

        init?(rawValue: String) {
            switch rawValue.lowercased() {
            case "movie": self = .movie
            case "tv": self = .tv
            default: return nil
            }
        }
    }

    let id: Int
    let title: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let voteAverage: Double
    let popularity: Double
    let releaseDate: String?
    let firstAirDate: String?
    let mediaKind: MediaKind
    let character: String?
    let voteCount: Int
    let episodeCount: Int?

    var year: Int? {
        let dateString = mediaKind == .movie ? releaseDate : firstAirDate
        guard let dateString = dateString, dateString.count >= 4 else { return nil }
        return Int(dateString.prefix(4))
    }

    func toSearchResult() -> TMDBSearchResult {
        TMDBSearchResult(
            id: id,
            title: mediaKind == .movie ? title : nil,
            name: mediaKind == .tv ? title : nil,
            releaseDate: releaseDate,
            firstAirDate: firstAirDate,
            overview: overview,
            posterPath: posterPath,
            backdropPath: backdropPath,
            voteAverage: voteAverage,
            popularity: popularity,
            mediaType: mediaKind == .movie ? "movie" : "tv"
        )
    }
}

enum ActorDetailOrigin {
    case search
    case movie(TMDBSearchResult)
    case show(TMDBSearchResult)

    var backButtonTitle: String {
        switch self {
        case .search:
            return "Back to Search"
        case .movie:
            return "Back to Movie"
        case .show:
            return "Back to Show"
        }
    }

}

enum AppView: Equatable {
    case start
    case movieDetail(TMDBSearchResult)
    case actorDetail(ActorProfile, ActorDetailOrigin)
    case directorDetail(DirectorSummary)
    
    static func == (lhs: AppView, rhs: AppView) -> Bool {
        switch (lhs, rhs) {
        case (.start, .start):
            return true
        case let (.movieDetail(lhsResult), .movieDetail(rhsResult)):
            return lhsResult.id == rhsResult.id
        case let (.actorDetail(lhsActor, _), .actorDetail(rhsActor, _)):
            return lhsActor.id == rhsActor.id
        case let (.directorDetail(lhsDirector), .directorDetail(rhsDirector)):
            return lhsDirector.id == rhsDirector.id
        default:
            return false
        }
    }
}

@MainActor
class AppViewModel: ObservableObject {
    @Published var currentView: AppView = .start
    @Published var searchText = ""
    @Published var selectedTab = 0 // 0 Movie, 1 TV, 2 Actor, 3 Director
    @Published var searchResults: [TMDBSearchResult] = []
    @Published var actorSearchResults: [ActorProfile] = []
    @Published var directorSearchResults: [DirectorSummary] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingSyncSheet = false
    @Published var showingAPIKeyAlert = false
    @Published var showingDisambiguationSheet = false
    @Published var showingSettings = false
    @Published var apiKeyInput = ""
    @Published var newActorsCount = 0
    @Published var syncProgress = ""
    @Published var isSyncing = false
    
    @AppStorage("RecentSearches") private var recentSearchesData: Data = Data()
    @AppStorage("showCameos") var showCameos = true
    @AppStorage("showBadges") var showBadges = true
    @AppStorage("excludeCurrentContent") var excludeCurrentContent = true
    @AppStorage("showExploreSection") var showExploreSection = false
    
    // Make tmdbService internal so it can be accessed from other parts of the app
    let tmdbService = TMDBService()
    private let actorRepository = ActorRepository.shared
    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>?
    private var exploreCache: [Int: ExploreContent] = [:]
    private var directorDetailsCache: [Int: TMDBPersonDetails] = [:]

    private enum SearchTrigger {
        case typing
        case manual
    }
    
    var recentSearches: [String] {
        get {
            (try? JSONDecoder().decode([String].self, from: recentSearchesData)) ?? []
        }
        set {
            recentSearchesData = (try? JSONEncoder().encode(Array(newValue.prefix(10)))) ?? Data()
        }
    }
    
    init() {
        observeSearchTextChanges()
        observeSelectedTabChanges()
        checkAPIKey()
        
        // Load actor data
        Task {
            await loadActorData()
        }
    }
    
    func loadActorData() async {
        await actorRepository.loadActorData()
    }
    
    private func observeSearchTextChanges() {
        $searchText
            .removeDuplicates()
            .debounce(for: .milliseconds(350), scheduler: RunLoop.main)
            .sink { [weak self] searchText in
                guard let self = self else { return }
                let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

                guard !trimmed.isEmpty else {
                    self.searchTask?.cancel()
                    self.searchResults = []
                    self.actorSearchResults = []
                    self.directorSearchResults = []
                    self.showingDisambiguationSheet = false
                    self.errorMessage = nil
                    self.isLoading = false
                    return
                }

                self.searchTask?.cancel()
                self.searchTask = Task { [weak self] in
                    guard let self = self else { return }
                    await self.performSearch(with: trimmed, trigger: .typing)
                }
            }
            .store(in: &cancellables)
    }

    private func observeSelectedTabChanges() {
        $selectedTab
            .removeDuplicates()
            .sink { [weak self] _ in
                guard let self = self else { return }
                let trimmed = self.searchText.trimmingCharacters(in: .whitespacesAndNewlines)

                self.searchTask?.cancel()

                guard !trimmed.isEmpty else {
                    self.searchResults = []
                    self.actorSearchResults = []
                    self.directorSearchResults = []
                    self.showingDisambiguationSheet = false
                    self.errorMessage = nil
                    self.isLoading = false
                    return
                }

                self.searchTask = Task { [weak self] in
                    guard let self = self else { return }
                    await self.performSearch(with: trimmed, trigger: .typing)
                }
            }
            .store(in: &cancellables)
    }

    private func performSearch(with query: String, trigger: SearchTrigger) async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedQuery.isEmpty else {
            await MainActor.run {
                self.searchResults = []
                self.actorSearchResults = []
                self.showingDisambiguationSheet = false
                self.isLoading = false
            }
            return
        }

        let tab = selectedTab

        await MainActor.run {
            self.isLoading = true
            self.errorMessage = nil
        }

        if tab == 2 {
            let results = Array(actorRepository.searchActors(query: trimmedQuery).prefix(30))

            await MainActor.run {
                guard self.selectedTab == tab else { return }
                self.actorSearchResults = results
                self.searchResults = []
                self.directorSearchResults = []
                self.isLoading = false
                self.showingDisambiguationSheet = false

                if trigger == .manual {
                    self.addToRecentSearches(trimmedQuery)
                    if let destination = results.first(where: { $0.name.compare(trimmedQuery, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) ?? results.first {
                        self.openActorDetail(destination, origin: .search)
                    } else {
                        self.errorMessage = "No actors found for \"\(trimmedQuery)\"."
                    }
                }
            }

            return
        } else if tab == 3 {
            do {
                let people = try await tmdbService.searchPeople(query: trimmedQuery)
                let directors = people.filter { person in
                    guard let department = person.knownForDepartment?.lowercased() else { return false }
                    return department.contains("direct")
                }

                let summaries = directors.map { person in
                    DirectorSummary(
                        id: person.id,
                        name: person.name,
                        knownForDepartment: person.knownForDepartment,
                        profilePath: person.profilePath,
                        popularity: person.popularity
                    )
                }

                if Task.isCancelled { return }

                await MainActor.run {
                    guard self.selectedTab == tab else { return }
                    self.directorSearchResults = summaries
                    self.actorSearchResults = []
                    self.searchResults = []
                    self.isLoading = false
                    self.showingDisambiguationSheet = false
                    self.errorMessage = nil

                    if trigger == .manual {
                        self.addToRecentSearches(trimmedQuery)
                        if let match = summaries.first(where: { $0.name.compare(trimmedQuery, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) ?? summaries.first {
                            self.openDirectorDetail(match)
                        } else {
                            self.errorMessage = "No directors found for \"\(trimmedQuery)\"."
                        }
                    }
                }
            } catch is CancellationError {
                await MainActor.run {
                    self.isLoading = false
                }
            } catch {
                if Task.isCancelled { return }
                await MainActor.run {
                    guard self.selectedTab == tab else { return }
                    self.directorSearchResults = []
                    self.actorSearchResults = []
                    self.searchResults = []
                    self.isLoading = false
                    if trigger == .manual {
                        self.errorMessage = "Director search failed: \(error.localizedDescription)"
                    }
                }
            }
            return
        }

        do {
            let mediaType = tab == 0 ? "movie" : "tv"
            let results = try await tmdbService.search(
                query: trimmedQuery,
                mediaType: mediaType
            )

            if Task.isCancelled { return }

            await MainActor.run {
                guard self.selectedTab == tab else { return }
                self.searchResults = results
                self.actorSearchResults = []
                self.directorSearchResults = []
                self.isLoading = false

                if trigger == .manual {
                    self.addToRecentSearches(trimmedQuery)
                    if results.count > 1 {
                        self.showingDisambiguationSheet = true
                    }
                } else {
                    self.showingDisambiguationSheet = false
                }
            }
        } catch is CancellationError {
            await MainActor.run {
                self.isLoading = false
            }
        } catch {
            if Task.isCancelled { return }
            await MainActor.run {
                guard self.selectedTab == tab else { return }
                if trigger == .manual {
                    self.errorMessage = "Search failed: \(error.localizedDescription)"
                }
                self.searchResults = []
                self.actorSearchResults = []
                self.directorSearchResults = []
                self.isLoading = false
            }
        }
    }

    func performManualSearch() {
        // Explicit search trigger when the user submits the query
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResults = []
            actorSearchResults = []
            directorSearchResults = []
            showingDisambiguationSheet = false
            return
        }

        searchTask?.cancel()
        searchTask = Task { [weak self] in
            guard let self = self else { return }
            await self.performSearch(with: trimmed, trigger: .manual)
        }
    }

    func selectSearchResult(_ result: TMDBSearchResult) {
        showingDisambiguationSheet = false
        Task {
            let (knownActors, movieDetails, tvDetails) = await getKnownActors(for: result)
            await MainActor.run {
                self.currentView = .movieDetail(result)
            }
        }
    }

    func openActorDetail(_ actor: ActorProfile, origin: ActorDetailOrigin) {
        showingDisambiguationSheet = false
        currentView = .actorDetail(actor, origin)
    }

    func openDirectorDetail(_ director: DirectorSummary) {
        showingDisambiguationSheet = false
        currentView = .directorDetail(director)
    }

    func navigateBackFromActorDetail(origin: ActorDetailOrigin) {
        switch origin {
        case .search:
            currentView = .start
        case .movie(let media), .show(let media):
            currentView = .movieDetail(media)
        }
    }

    func openMovieDetail(from movie: Movie) {
        presentMediaDetail(makeSearchResult(from: movie))
    }

    func openTVShowDetail(from show: TVShow) {
        presentMediaDetail(makeSearchResult(from: show))
    }

    func openExploreItem(_ item: ExploreItem) {
        presentMediaDetail(item.toSearchResult())
    }
    
    func getKnownActors(for tmdbResult: TMDBSearchResult) async -> ([ActorProfile], TMDBMovieDetails?, TMDBTVDetails?) {
        let isTV: Bool
        if let mediaType = tmdbResult.mediaType?.lowercased() {
            isTV = mediaType == "tv"
        } else {
            isTV = tmdbResult.isLikelyShow
        }

        do {
            if isTV {
                let tvDetails = try await tmdbService.getTVDetails(id: tmdbResult.id)
                let currentImdbId = tvDetails.externalIds.imdbId
                let knownActors = actorRepository.findKnownActors(
                    from: tvDetails.aggregateCredits.cast.map { ($0.id, $0.name) },
                    showCameos: showCameos,
                    excludeContent: excludeCurrentContent ? currentImdbId : nil
                )
                return (knownActors, nil, tvDetails)
            } else {
                let movieDetails = try await tmdbService.getMovieDetails(id: tmdbResult.id)
                let currentImdbId = movieDetails.externalIds.imdbId
                let knownActors = actorRepository.findKnownActors(
                    from: movieDetails.credits.cast.map { ($0.id, $0.name) },
                    showCameos: showCameos,
                    excludeContent: excludeCurrentContent ? currentImdbId : nil
                )
                return (knownActors, movieDetails, nil)
            }
        } catch {
            print("Error getting details: \(error)")
            return ([], nil, nil)
        }
    }
    
    func getActorMovies(for actor: ActorProfile) -> [Movie] {
        actorRepository.getMovies(for: actor)
            .sorted { lhs, rhs in
                if lhs.voteAverage == rhs.voteAverage {
                    if lhs.voteCount == rhs.voteCount {
                        return lhs.popularity > rhs.popularity
                    }
                    return lhs.voteCount > rhs.voteCount
                }
                return lhs.voteAverage > rhs.voteAverage
            }
    }
    
    func getActorTVShows(for actor: ActorProfile) -> [TVShow] {
        actorRepository.getTVShows(for: actor, showCameos: showCameos)
            .sorted { lhs, rhs in
                if lhs.voteAverage == rhs.voteAverage {
                    if lhs.voteCount == rhs.voteCount {
                        return lhs.popularity > rhs.popularity
                    }
                    return lhs.voteCount > rhs.voteCount
                }
                return lhs.voteAverage > rhs.voteAverage
            }
    }

    func getMoviesDirected(by director: DirectorSummary) -> [Movie] {
        actorRepository.getMoviesDirected(by: director.name)
    }

    func fetchDirectorDetails(id: Int) async throws -> TMDBPersonDetails {
        if let cached = directorDetailsCache[id] {
            return cached
        }

        let details = try await tmdbService.getPersonDetails(id: id)
        directorDetailsCache[id] = details
        return details
    }

    func fetchExploreContent(for actor: ActorProfile) async throws -> ExploreContent {
        if let cached = exploreCache[actor.tmdbId] {
            return cached
        }

        let credits = try await tmdbService.getPersonCombinedCredits(id: actor.tmdbId)
        let knownMovieIds = Set(actorRepository.getMovies(for: actor).map { $0.tmdbId })
        let knownShowIds = Set(actorRepository.getTVShows(for: actor, showCameos: true).map { $0.tmdbId })

        var movieMap: [Int: ExploreItem] = [:]
        var showMap: [Int: ExploreItem] = [:]

        for credit in credits.cast {
            guard let item = makeExploreItem(from: credit) else { continue }

            switch item.mediaKind {
            case .movie:
                guard !knownMovieIds.contains(item.id) else { continue }
                updateExploreMap(&movieMap, with: item)
            case .tv:
                guard !knownShowIds.contains(item.id) else { continue }
                if !showCameos, (item.episodeCount ?? 0) <= 1 { continue }
                updateExploreMap(&showMap, with: item)
            }
        }

        let movies = sortExploreItems(Array(movieMap.values))
        let shows = sortExploreItems(Array(showMap.values))

        let content = ExploreContent(movies: movies, shows: shows)
        exploreCache[actor.tmdbId] = content
        return content
    }
    
    func getTotalContent(for actor: ActorProfile) -> Int {
        let actorData = actorRepository.getActorData(for: actor.name)
        let movieCount = actorData?.movies.count ?? 0
        var tvCount = actorData?.tv.count ?? 0

        if !showCameos {
            tvCount = actorData?.tv.filter { $0.episodes > 1 }.count ?? 0
        }

        return movieCount + tvCount
    }

    private func makeExploreItem(from credit: TMDBCombinedCastCredit) -> ExploreItem? {
        guard let kind = ExploreItem.MediaKind(rawValue: credit.mediaType) else { return nil }
        let title = credit.title ?? credit.name ?? "Untitled"

        return ExploreItem(
            id: credit.id,
            title: title,
            overview: credit.overview ?? "",
            posterPath: credit.posterPath,
            backdropPath: credit.backdropPath,
            voteAverage: credit.voteAverage,
            popularity: credit.popularity,
            releaseDate: credit.releaseDate,
            firstAirDate: credit.firstAirDate,
            mediaKind: kind,
            character: credit.character,
            voteCount: credit.voteCount,
            episodeCount: credit.episodeCount
        )
    }

    private func updateExploreMap(_ map: inout [Int: ExploreItem], with item: ExploreItem) {
        if let existing = map[item.id] {
            if item.voteAverage > existing.voteAverage {
                map[item.id] = item
            } else if item.voteAverage == existing.voteAverage,
                      item.voteCount > existing.voteCount {
                map[item.id] = item
            }
        } else {
            map[item.id] = item
        }
    }

    private func sortExploreItems(_ items: [ExploreItem]) -> [ExploreItem] {
        items.sorted { lhs, rhs in
            if lhs.voteAverage == rhs.voteAverage {
                if lhs.voteCount == rhs.voteCount {
                    return lhs.popularity > rhs.popularity
                }
                return lhs.voteCount > rhs.voteCount
            }
            return lhs.voteAverage > rhs.voteAverage
        }
    }
    
    private func addToRecentSearches(_ search: String) {
        let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            var current = recentSearches
            current.removeAll { $0 == trimmed } // Remove if exists
            current.insert(trimmed, at: 0) // Add to front
            recentSearches = current
        }
    }

    private func presentMediaDetail(_ result: TMDBSearchResult) {
        currentView = .movieDetail(result)
    }

    private func makeSearchResult(from movie: Movie) -> TMDBSearchResult {
        TMDBSearchResult(
            id: movie.tmdbId,
            title: movie.title,
            name: nil,
            releaseDate: movie.releaseDate,
            firstAirDate: nil,
            overview: movie.overview,
            posterPath: movie.posterPath,
            backdropPath: movie.backdropPath,
            voteAverage: movie.voteAverage,
            popularity: movie.popularity,
            mediaType: "movie"
        )
    }

    private func makeSearchResult(from show: TVShow) -> TMDBSearchResult {
        TMDBSearchResult(
            id: show.tmdbId,
            title: nil,
            name: show.title,
            releaseDate: nil,
            firstAirDate: show.firstAirDate,
            overview: show.overview,
            posterPath: show.posterPath,
            backdropPath: show.backdropPath,
            voteAverage: show.voteAverage,
            popularity: show.popularity,
            mediaType: "tv"
        )
    }
    
    private func checkAPIKey() {
        if UserDefaults.standard.string(forKey: "TMDB_API_KEY") == nil {
            showingAPIKeyAlert = true
        }
    }
    
    func saveAPIKey() {
        UserDefaults.standard.set(apiKeyInput, forKey: "TMDB_API_KEY")
        tmdbService.updateAPIKey(apiKeyInput)
        apiKeyInput = ""
    }
    
    func syncWatchedContent(csvURL: URL) {
        Task {
            await MainActor.run {
                self.isSyncing = true
                self.syncProgress = "Starting sync..."
                self.newActorsCount = 0
            }
            
            let oldActorCount = actorRepository.actorMap.count
            
            do {
                let dataManager = DataManager()
                try await dataManager.runPythonScript(csvURL: csvURL) { progress in
                    await MainActor.run {
                        self.syncProgress = progress
                    }
                }
                
                await actorRepository.reload()
                
                let newActorCount = actorRepository.actorMap.count
                let newActors = newActorCount - oldActorCount
                
                await MainActor.run {
                    self.newActorsCount = max(0, newActors)
                    self.isSyncing = false
                    self.syncProgress = "Sync completed successfully!"
                }
                
                // Clear the success message after 3 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    self.syncProgress = ""
                }
                
            } catch {
                await MainActor.run {
                    self.errorMessage = "Sync failed: \(error.localizedDescription)"
                    self.isSyncing = false
                    self.syncProgress = ""
                }
            }
        }
    }
    
    func clearNewActorsBadge() {
        newActorsCount = 0
    }
    
    func openSettings() {
        showingSettings = true
    }
}
