//
//  SettingsView.swift
//  ActorKnowledge
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var apiKey = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            Divider()
            
            // Settings content
            Form {
                Section("API Configuration") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("TMDB API Key")
                            .font(.headline)
                        
                        SecureField("Enter your TMDB API key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                        
                        Text("Get your free API key from themoviedb.org")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                        
                        Button("Save API Key") {
                            UserDefaults.standard.set(apiKey, forKey: "TMDB_API_KEY")
                            appViewModel.tmdbService.updateAPIKey(apiKey)
                        }
                        .buttonStyle(.bordered)
                        .disabled(apiKey.isEmpty)
                    }
                }
                
                Section("Display Options") {
                    Toggle("Show cameo roles (TV shows with 1 episode)", isOn: $appViewModel.showCameos)
                    
                    Toggle("Show new actor badges", isOn: $appViewModel.showBadges)
                    
                    Toggle("Exclude current content by default", isOn: $appViewModel.excludeCurrentContent)

                    Toggle("Show 'You May Explore' section on actor pages", isOn: $appViewModel.showExploreSection)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Content filtering helps focus on substantial roles")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                        Text("'Exclude current content' hides actors you only know from the current movie/show")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                }
                
                Section("Data Management") {
                    VStack(alignment: .leading, spacing: 12) {
                        Button("Clear Recent Searches") {
                            appViewModel.recentSearches = []
                        }
                        .buttonStyle(.bordered)
                        
                        Button("Reset New Actor Badge") {
                            appViewModel.clearNewActorsBadge()
                        }
                        .buttonStyle(.bordered)
                        .disabled(appViewModel.newActorsCount == 0)
                        
                        Text("Data is stored in ~/Library/Application Support/ActorKnowledge/")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                }
                
                Section("Statistics") {
                    let actorRepo = ActorRepository.shared
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Total Actors:")
                            Spacer()
                            Text("\(actorRepo.actorMap.count)")
                                .fontWeight(.semibold)
                        }
                        
                        let totalMovies = actorRepo.actorMap.values.reduce(0) { $0 + $1.movies.count }
                        HStack {
                            Text("Total Movie Credits:")
                            Spacer()
                            Text("\(totalMovies)")
                                .fontWeight(.semibold)
                        }
                        
                        let totalTV = actorRepo.actorMap.values.reduce(0) { $0 + $1.tv.count }
                        HStack {
                            Text("Total TV Credits:")
                            Spacer()
                            Text("\(totalTV)")
                                .fontWeight(.semibold)
                        }
                    }
                    .font(.subheadline)
                }
            }
            .formStyle(.grouped)
            .padding()
        }
        .frame(width: 500, height: 700)
        .onAppear {
            apiKey = UserDefaults.standard.string(forKey: "TMDB_API_KEY") ?? ""
        }
    }
}
