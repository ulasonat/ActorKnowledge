//
//  DisambiguationSheet.swift
//  ActorKnowledge
//

import SwiftUI

struct DisambiguationSheet: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Multiple Results Found")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("We found multiple \(appViewModel.selectedTab == 0 ? "movies" : "TV shows") matching your search. Please select the one you're interested in:")
                .font(.body)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
            
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 200), spacing: 16)
                ], spacing: 16) {
                    ForEach(appViewModel.searchResults) { result in
                        DisambiguationCard(result: result) {
                            appViewModel.selectSearchResult(result)
                        }
                    }
                }
                .padding()
            }
            
            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding(40)
        .frame(width: 800, height: 600)
    }
}

struct DisambiguationCard: View {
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
                .frame(height: 200)
                .cornerRadius(8)
                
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
                    
                    Text(result.overview)
                        .font(.caption)
                        .lineLimit(3)
                        .foregroundStyle(Color.secondary)
                    
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color.yellow)
                            .font(.caption)
                        Text(String(format: "%.1f", result.voteAverage))
                            .font(.caption)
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
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
    }
}
