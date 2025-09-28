//
//  ActorDetailView.swift
//  ActorKnowledge
//

import SwiftUI

struct ActorDetailView: View {
    let actor: ActorProfile
    let origin: ActorDetailOrigin
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var showingFullBiography = false
    @State private var exploreMovies: [ExploreItem] = []
    @State private var exploreShows: [ExploreItem] = []
    @State private var exploreError: String?
    @State private var isLoadingExplore = true
    
    var movies: [Movie] {
        appViewModel.getActorMovies(for: actor)
    }
    
    var tvShows: [TVShow] {
        appViewModel.getActorTVShows(for: actor)
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Navigation
                HStack {
                    Button(action: {
                        appViewModel.navigateBackFromActorDetail(origin: origin)
                    }) {
                        Label(origin.backButtonTitle, systemImage: "chevron.left")
                    }
                    .buttonStyle(.bordered)
                    
                    Spacer()
                }
                .padding(.horizontal)
                
                // Actor Header
                HStack(alignment: .top, spacing: 20) {
                    AsyncImage(url: URL(string: actor.profileUrl ?? "")) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .overlay(
                                Image(systemName: "person.fill")
                                    .font(.largeTitle)
                                    .foregroundColor(.gray)
                            )
                    }
                    .frame(width: 300, height: 400)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 8)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        Text(actor.name)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        if let age = actor.age {
                            Text("Age: \(age)")
                                .font(.title2)
                                .foregroundColor(.secondary)
                        }
                        
                        if let birthday = actor.birthday {
                            Text("Born: \(formatDate(birthday))")
                                .font(.title3)
                                .foregroundColor(.secondary)
                        }
                        
                        if let birthplace = actor.placeOfBirth {
                            Text("Birthplace: \(birthplace)")
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        Text("Known for: \(actor.knownForDepartment)")
                            .font(.body)
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 20) {
                            VStack {
                                Text("\(movies.count)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                Text("Movies")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            VStack {
                                Text("\(tvShows.count)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                Text("TV Shows")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        // IMDb Link
                        if let imdbId = actor.imdbId {
                            Link("View on IMDb", destination: URL(string: "https://www.imdb.com/name/\(imdbId)/")!)
                                .font(.headline)
                                .foregroundColor(.accentColor)
                        }
                        
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal)
                
                // Biography
                if !actor.biography.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Biography")
                            .font(.title2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        Group {
                            if showingFullBiography {
                                Text(actor.biography)
                            } else {
                                Text(String(actor.biography.prefix(300)) + (actor.biography.count > 300 ? "..." : ""))
                            }
                        }
                        .font(.body)
                        .padding(.horizontal)
                        
                        if actor.biography.count > 300 {
                            Button(showingFullBiography ? "Show Less" : "Show More") {
                                showingFullBiography.toggle()
                            }
                            .font(.headline)
                            .foregroundColor(.accentColor)
                            .padding(.horizontal)
                        }
                    }
                    
                    Divider()
                }
                
                // You Know Them From Section
                VStack(alignment: .leading, spacing: 20) {
                    Text("You Know Them From")
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.horizontal)
                    
                    if !movies.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Movies (\(movies.count))")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .padding(.horizontal)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 16) {
                                    ForEach(movies) { movie in
                                        MovieCard(movie: movie, character: movie.character) {
                                            appViewModel.openMovieDetail(from: movie)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                    
                    if !tvShows.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("TV Shows (\(tvShows.count))")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .padding(.horizontal)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 16) {
                                    ForEach(tvShows) { show in
                                        TVShowCard(show: show, character: show.character, episodes: show.episodes) {
                                            appViewModel.openTVShowDetail(from: show)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                    
                    if movies.isEmpty && tvShows.isEmpty {
                        Text("No known content found")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }

                if appViewModel.showExploreSection {
                    Divider()

                    // Explore Section
                    VStack(alignment: .leading, spacing: 20) {
                        Text("You May Explore")
                            .font(.title)
                            .fontWeight(.bold)
                            .padding(.horizontal)

                        if isLoadingExplore {
                            ProgressView("Fetching more titles...")
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else if let exploreError {
                            Text(exploreError)
                                .font(.body)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        } else if exploreMovies.isEmpty && exploreShows.isEmpty {
                            Text("No additional movies or TV shows found.")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        } else {
                            if !exploreMovies.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Movies (\(exploreMovies.count))")
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .padding(.horizontal)

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        LazyHStack(spacing: 16) {
                                            ForEach(exploreMovies) { item in
                                                SearchResultCard(result: item.toSearchResult()) {
                                                    appViewModel.openExploreItem(item)
                                                }
                                                .frame(width: 200)
                                            }
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }

                            if !exploreShows.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("TV Shows (\(exploreShows.count))")
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .padding(.horizontal)

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        LazyHStack(spacing: 16) {
                                            ForEach(exploreShows) { item in
                                                SearchResultCard(result: item.toSearchResult()) {
                                                    appViewModel.openExploreItem(item)
                                                }
                                                .frame(width: 200)
                                            }
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .task(id: actor.id) {
            await loadExploreContentIfNeeded()
        }
    }
    
    private func formatDate(_ dateString: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        guard let date = formatter.date(from: dateString) else {
            return dateString
        }
        
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }

    private func loadExploreContentIfNeeded() async {
        guard appViewModel.showExploreSection else {
            await MainActor.run {
                self.isLoadingExplore = false
                self.exploreMovies = []
                self.exploreShows = []
                self.exploreError = nil
            }
            return
        }

        await MainActor.run {
            isLoadingExplore = true
            exploreError = nil
        }

        do {
            let content = try await appViewModel.fetchExploreContent(for: actor)
            await MainActor.run {
                self.exploreMovies = content.movies
                self.exploreShows = content.shows
                self.isLoadingExplore = false
            }
        } catch {
            await MainActor.run {
                self.exploreError = "Couldn't load additional titles (\(error.localizedDescription))."
                self.isLoadingExplore = false
            }
        }
    }
}
