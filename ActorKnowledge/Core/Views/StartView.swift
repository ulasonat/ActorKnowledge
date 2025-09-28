//
//  StartView.swift
//  ActorKnowledge
//

import SwiftUI
import UniformTypeIdentifiers

struct StartView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var selectedResult: TMDBSearchResult?
    @State private var showingAllActors = false
    
    var body: some View {
        VStack(spacing: 30) {
            // Header
            VStack(spacing: 16) {
                Image(systemName: "tv.and.hifispeaker.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.accentColor)
                    .symbolEffect(.pulse.byLayer, options: .repeating)
                
                Text("Actor Knowledge")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.primary)
                
                Text("Discover familiar actors in movies and TV shows you're considering to watch")
                    .font(.title2)
                    .foregroundStyle(Color.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 40)
            
            // Search Section
            VStack(spacing: 20) {
                // Tab Selection
                HStack(spacing: 12) {
                    Text("Content Type")
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    
                    Picker("Content Type", selection: $appViewModel.selectedTab) {
                        Text("Movies").tag(0)
                        Text("TV Series").tag(1)
                        Text("Actors").tag(2)
                        Text("Directors").tag(3)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: 480)
                }
                .frame(maxWidth: 600)
                
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.secondary)
                    
                    TextField(searchPlaceholder, text: $appViewModel.searchText)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                        .onSubmit {
                            appViewModel.performManualSearch()
                        }
                    
                    if appViewModel.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
                .frame(maxWidth: 600)
                
                // Recent Searches Carousel
                if !appViewModel.recentSearches.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Recent Searches")
                            .font(.headline)
                            .foregroundStyle(Color.secondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(appViewModel.recentSearches, id: \.self) { search in
                                    Button(search) {
                                        appViewModel.searchText = search
                                        appViewModel.performManualSearch()
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(Color.accentColor.opacity(0.1))
                                            .overlay(
                                                Capsule()
                                                    .stroke(Color.accentColor.opacity(0.3), lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(Color.accentColor)
                                    .font(.subheadline)
                                }
                            }
                            .padding(.horizontal, 1)
                        }
                    }
                    .frame(maxWidth: 600)
                }
                
                // Browse Actors Button
                Button("Browse All Actors") {
                    showingAllActors = true
                }
                .buttonStyle(.bordered)
                
                if let errorMessage = appViewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(Color.red)
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            
            // Search Results
            if appViewModel.selectedTab == 2 {
                if !appViewModel.actorSearchResults.isEmpty {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 200), spacing: 16)
                        ], spacing: 16) {
                            ForEach(appViewModel.actorSearchResults) { actor in
                                ActorSearchResultCard(actor: actor) {
                                    appViewModel.openActorDetail(actor, origin: .search)
                                }
                            }
                        }
                        .padding()
                    }
                } else if !appViewModel.searchText.isEmpty && !appViewModel.isLoading {
                    Text("No actors found")
                        .font(.title2)
                        .foregroundStyle(Color.secondary)
                        .padding()
                }
            } else if appViewModel.selectedTab == 3 {
                if !appViewModel.directorSearchResults.isEmpty {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 200), spacing: 16)
                        ], spacing: 16) {
                            ForEach(appViewModel.directorSearchResults) { director in
                                DirectorSearchResultCard(director: director) {
                                    appViewModel.openDirectorDetail(director)
                                }
                            }
                        }
                        .padding()
                    }
                } else if !appViewModel.searchText.isEmpty && !appViewModel.isLoading {
                    Text("No directors found")
                        .font(.title2)
                        .foregroundStyle(Color.secondary)
                        .padding()
                }
            } else if !appViewModel.searchResults.isEmpty && !appViewModel.showingDisambiguationSheet {
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 200), spacing: 16)
                    ], spacing: 16) {
                        ForEach(appViewModel.searchResults) { result in
                            SearchResultCard(result: result) {
                                selectedResult = result
                                Task {
                                    let (knownActors, movieDetails, tvDetails) = await appViewModel.getKnownActors(for: result)
                                    await MainActor.run {
                                        appViewModel.currentView = .movieDetail(result)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            } else if !appViewModel.searchText.isEmpty && !appViewModel.isLoading && appViewModel.searchResults.isEmpty {
                Text("No results found")
                    .font(.title2)
                    .foregroundStyle(Color.secondary)
                    .padding()
            }
            
            Spacer()
        }
        .padding()
        .sheet(isPresented: $showingAllActors) {
            ActorBrowserView()
        }
    }
}

struct ActorSearchResultCard: View {
    @EnvironmentObject var appViewModel: AppViewModel
    let actor: ActorProfile
    let onTap: () -> Void

    private var totalContent: Int {
        appViewModel.getTotalContent(for: actor)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                AsyncImage(
                    url: URL(string: actor.profileUrl ?? ""),
                    transaction: Transaction(animation: .easeInOut)
                ) { phase in
                    switch phase {
                    case .empty:
                        placeholder
                            .redacted(reason: .placeholder)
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
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(actor.name)
                        .font(.headline)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Color.primary)

                    Text(actor.knownForDepartment)
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)

                    HStack {
                        Label("\(totalContent) titles", systemImage: "person.3.fill")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)

                        Spacer()

                        Text(String(format: "%.1f", actor.popularity))
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
        .pointerHover()
    }

    private var placeholder: some View {
        Rectangle()
            .fill(Color(.tertiaryLabelColor))
            .overlay(
                Image(systemName: "person.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
            .aspectRatio(2/3, contentMode: .fit)
    }
}

private extension StartView {
    var searchPlaceholder: String {
        switch appViewModel.selectedTab {
        case 2:
            return "Search for an actor..."
        case 3:
            return "Search for a director..."
        default:
            return "Search for a movie or TV show..."
        }
    }
}

struct DirectorSearchResultCard: View {
    let director: DirectorSummary
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                AsyncImage(
                    url: director.profileURL,
                    transaction: Transaction(animation: .easeInOut)
                ) { phase in
                    switch phase {
                    case .empty:
                        placeholder
                            .redacted(reason: .placeholder)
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
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(director.name)
                        .font(.headline)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Color.primary)

                    if let department = director.knownForDepartment {
                        Text(department)
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }

                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color.yellow)
                            .font(.caption)
                        Text(String(format: "%.1f", director.popularity))
                            .font(.caption)
                            .foregroundStyle(Color.secondary)

                        Spacer()

                        Text("TMDB")
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
        .pointerHover()
    }

    private var placeholder: some View {
        Rectangle()
            .fill(Color(.tertiaryLabelColor))
            .overlay(
                Image(systemName: "person.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
            .aspectRatio(2/3, contentMode: .fit)
    }
}

struct SearchResultCard: View {
    let result: TMDBSearchResult
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                AsyncImage(
                    url: URL(string: "https://image.tmdb.org/t/p/w300\(result.posterPath ?? "")"),
                    transaction: Transaction(animation: .easeInOut)
                ) { phase in
                    switch phase {
                    case .empty:
                        placeholder
                            .redacted(reason: .placeholder)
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
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.displayTitle)
                        .font(.headline)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Color.primary)
                    
                    if let year = result.year {
                        Text("\(year)")
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color.yellow)
                            .font(.caption)
                        Text(String(format: "%.1f", result.voteAverage))
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                        
                        Spacer()
                        
                        Text(String(format: "%.0f", result.popularity))
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
        .pointerHover()
        .scaleEffect(1.0)
        .animation(.easeInOut(duration: 0.2), value: result.id)
    }
    
    private var placeholder: some View {
        Rectangle()
            .fill(Color(.tertiaryLabelColor))
            .overlay(
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
            .aspectRatio(2/3, contentMode: .fit)
    }
}

struct SyncWatchedContentView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var selectedFileURL: URL?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Sync Watched Content")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(Color.primary)
            
            Text("Select your IMDb watched list CSV file to update your actor knowledge database.")
                .font(.body)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
            
            if let url = selectedFileURL {
                HStack {
                    Image(systemName: "doc.fill")
                        .foregroundStyle(Color.accentColor)
                    Text(url.lastPathComponent)
                        .lineLimit(1)
                        .foregroundStyle(Color.primary)
                }
                .padding()
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(8)
            }
            
            if appViewModel.isSyncing {
                VStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(1.2)
                    
                    Text(appViewModel.syncProgress)
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color(.controlBackgroundColor))
                .cornerRadius(8)
            } else {
                Button("Select CSV File") {
                    selectCSVFile()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Button("Sync") {
                    syncData()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedFileURL == nil || appViewModel.isSyncing)
            }
            
            if !appViewModel.syncProgress.isEmpty && !appViewModel.isSyncing {
                Text(appViewModel.syncProgress)
                    .font(.subheadline)
                    .foregroundStyle(appViewModel.syncProgress.contains("successfully") ? Color.green : Color.red)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(40)
        .frame(width: 500, height: 400)
    }
    
    private func selectCSVFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Select your IMDb watched list CSV file"
        
        if panel.runModal() == .OK {
            selectedFileURL = panel.url
        }
    }
    
    private func syncData() {
        guard let url = selectedFileURL else { return }
        appViewModel.syncWatchedContent(csvURL: url)
    }
}
