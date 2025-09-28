//
//  MovieDetailView.swift
//  ActorKnowledge
//

import SwiftUI

struct MovieDetailView: View {
    let movie: TMDBSearchResult
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var knownActors: [ActorProfile] = []
    @State private var movieDetails: TMDBMovieDetails?
    @State private var tvDetails: TMDBTVDetails?
    @State private var isLoading = true
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Navigation with Exclude Toggle
                HStack {
                    Button(action: {
                        appViewModel.currentView = .start
                    }) {
                        Label("Back to Search", systemImage: "chevron.left")
                    }
                    .buttonStyle(.bordered)
                    
                    Spacer()
                    
                    // Exclude Current Content Toggle
                    Toggle("Exclude Current Content", isOn: $appViewModel.excludeCurrentContent)
                        .toggleStyle(.switch)
                        .onChange(of: appViewModel.excludeCurrentContent) { _ in
                            loadData() // Reload when toggle changes
                        }
                }
                .padding(.horizontal)
                
                // Movie/TV Header
                HStack(alignment: .top, spacing: 20) {
                    AsyncImage(
                        url: URL(string: "https://image.tmdb.org/t/p/w500\(movie.posterPath ?? "")"),
                        transaction: Transaction(animation: .easeInOut)
                    ) { phase in
                        switch phase {
                        case .empty:
                            placeholder
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .transition(.opacity)
                        case .failure:
                            placeholder
                        @unknown default:
                            placeholder
                        }
                    }
                    .frame(width: 300, height: 450)
                    .cornerRadius(12)
                    .shadow(radius: 8)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        Text(movie.displayTitle)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.primary)
                        
                        if let year = movie.year {
                            Text("\(year)")
                                .font(.title2)
                                .foregroundStyle(Color.secondary)
                        }
                        
                        HStack {
                            Image(systemName: "star.fill")
                                .foregroundStyle(Color.yellow)
                            Text(String(format: "%.1f", movie.voteAverage))
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.primary)
                        }
                        
                        Text(movie.overview)
                            .font(.body)
                            .foregroundStyle(Color.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        if let movieDetails = movieDetails {
                            VStack(alignment: .leading, spacing: 8) {
                                if let runtime = movieDetails.runtime {
                                    Text("Runtime: \(runtime) minutes")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.secondary)
                                }
                                
                                if !movieDetails.genres.isEmpty {
                                    Text("Genres: \(movieDetails.genres.map { $0.name }.joined(separator: ", "))")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.secondary)
                                }
                                
                                if movieDetails.budget > 0 {
                                    Text("Budget: \(formatCurrency(movieDetails.budget))")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.secondary)
                                }
                                
                                if movieDetails.revenue > 0 {
                                    Text("Revenue: \(formatCurrency(movieDetails.revenue))")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.secondary)
                                }
                            }
                        }
                        
                        if let tvDetails = tvDetails {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Seasons: \(tvDetails.numberOfSeasons)")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.secondary)
                                
                                Text("Episodes: \(tvDetails.numberOfEpisodes)")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.secondary)
                                
                                if !tvDetails.genres.isEmpty {
                                    Text("Genres: \(tvDetails.genres.map { $0.name }.joined(separator: ", "))")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.secondary)
                                }
                                
                                Text("Type: \(tvDetails.type)")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        
                        // IMDb Link
                        if let imdbId = movieDetails?.externalIds.imdbId ?? tvDetails?.externalIds.imdbId {
                            Link("View on IMDb", destination: URL(string: "https://www.imdb.com/title/\(imdbId)/")!)
                                .font(.headline)
                                .foregroundStyle(Color.accentColor)
                        }
                        
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal)
                
                Divider()
                
                // Known Actors Section
                VStack(alignment: .leading, spacing: 16) {
                    if isLoading {
                        ProgressView("Loading known actors...")
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else if knownActors.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "person.2.slash")
                                .font(.system(size: 50))
                                .foregroundStyle(Color.secondary)
                            
                            Text("No Known Actors")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.primary)
                            
                            Text(appViewModel.excludeCurrentContent ?
                                 "You haven't seen any actors from this \(appViewModel.selectedTab == 0 ? "movie" : "TV show") in other content." :
                                 "You haven't seen any actors from this \(appViewModel.selectedTab == 0 ? "movie" : "TV show") before.")
                                .font(.body)
                                .foregroundStyle(Color.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(40)
                    } else {
                        HStack {
                            Text("Actors You Already Know (\(knownActors.count))")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundStyle(Color.primary)
                            
                            if appViewModel.excludeCurrentContent {
                                Text("(from other content)")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        .padding(.horizontal)
                        
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 250), spacing: 16)
                        ], spacing: 16) {
                            ForEach(knownActors) { actor in
                                ActorCard(actor: actor) {
                                    let origin: ActorDetailOrigin = movie.isLikelyShow ? .show(movie) : .movie(movie)
                                    appViewModel.openActorDetail(actor, origin: origin)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
        .onAppear {
            loadData()
        }
    }
    
    private var placeholder: some View {
        Rectangle()
            .fill(Color(.tertiaryLabelColor))
            .overlay(
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
    }
    
    private func loadData() {
        Task {
            let (actors, movieDet, tvDet) = await appViewModel.getKnownActors(for: movie)
            await MainActor.run {
                self.knownActors = actors
                self.movieDetails = movieDet
                self.tvDetails = tvDet
                self.isLoading = false
            }
        }
    }
    
    private func formatCurrency(_ amount: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "en_US")
        
        if amount >= 1_000_000 {
            let millions = Double(amount) / 1_000_000
            return String(format: "$%.0fM", millions)
        } else if amount >= 1_000 {
            let thousands = Double(amount) / 1_000
            return String(format: "$%.0fK", thousands)
        } else {
            return formatter.string(from: NSNumber(value: amount)) ?? "$\(amount)"
        }
    }
}
