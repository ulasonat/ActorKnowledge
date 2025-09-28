//
//  ActorKnowledgeApp.swift
//  ActorKnowledge
//

import SwiftUI

@main
struct ActorKnowledgeApp: App {
    @StateObject private var appViewModel = AppViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appViewModel)
                .frame(minWidth: 1000, minHeight: 700)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            AppCommands()
        }
        
        Settings {
            SettingsView()
                .environmentObject(appViewModel)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    
    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            MainContentView()
        }
        .navigationSplitViewStyle(.balanced)
        .onAppear {
            Task {
                await appViewModel.loadActorData()
            }
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Actor Knowledge")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(Color.primary)
            
            Button(action: {
                appViewModel.currentView = .start
            }) {
                Label("Home", systemImage: "house.fill")
                    .foregroundStyle(appViewModel.currentView == .start ? Color.white : Color.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(appViewModel.currentView == .start ? Color.accentColor : Color.clear)
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
            
            Divider()
            
            if !appViewModel.recentSearches.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recent Searches")
                        .font(.headline)
                        .foregroundStyle(Color.secondary)
                    
                    ForEach(appViewModel.recentSearches, id: \.self) { search in
                        Button(action: {
                            appViewModel.searchText = search
                            appViewModel.performManualSearch()
                        }) {
                            Text(search)
                                .foregroundStyle(Color.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            
            Spacer()
            
            // New actors badge
            if appViewModel.newActorsCount > 0 && appViewModel.showBadges {
                Button(action: {
                    appViewModel.clearNewActorsBadge()
                }) {
                    Label("New Actors Discovered", systemImage: "person.3.fill")
                        .badge(appViewModel.newActorsCount)
                }
                .buttonStyle(.bordered)
                .foregroundStyle(Color.accentColor)
            }
            
            Button("Sync Watched Content") {
                appViewModel.showingSyncSheet = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            
            Button("Settings") {
                appViewModel.openSettings()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(minWidth: 250)
        .background(Color(.controlBackgroundColor))
    }
}

struct MainContentView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    
    var body: some View {
        Group {
            switch appViewModel.currentView {
            case .start:
                StartView()
            case .movieDetail(let movie):
                MovieDetailView(movie: movie)
            case .actorDetail(let actor, let origin):
                ActorDetailView(actor: actor, origin: origin)
            case .directorDetail(let director):
                DirectorDetailView(director: director)
            }
        }
        .sheet(isPresented: $appViewModel.showingSyncSheet) {
            SyncWatchedContentView()
        }
        .sheet(isPresented: $appViewModel.showingDisambiguationSheet) {
            DisambiguationSheet()
        }
        .sheet(isPresented: $appViewModel.showingSettings) {
            SettingsView()
        }
        .alert("API Key Required", isPresented: $appViewModel.showingAPIKeyAlert) {
            TextField("TMDB API Key", text: $appViewModel.apiKeyInput)
            Button("Save") {
                appViewModel.saveAPIKey()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enter your TMDB API key to search for movies and TV shows.")
        }
    }
}

struct AppCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About Actor Knowledge") {
                // Handle about
            }
        }
        
        CommandMenu("View") {
            Button("Settings") {
                // Open settings
            }
            .keyboardShortcut(",", modifiers: .command)
        }
    }
}
