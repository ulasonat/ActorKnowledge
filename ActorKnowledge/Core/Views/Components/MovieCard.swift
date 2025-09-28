//
//  MovieCard.swift
//  ActorKnowledge
//

import SwiftUI

struct MovieCard: View {
    let movie: Movie
    let character: String
    var onTap: (() -> Void)? = nil
    
    var body: some View {
        Group {
            if let onTap {
                Button(action: onTap) {
                    cardContent
                }
                .buttonStyle(.plain)
            } else {
                cardContent
            }
        }
    }
    
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: URL(string: movie.posterURL ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .overlay(
                        Image(systemName: "photo")
                            .font(.title)
                            .foregroundColor(.gray)
                    )
            }
            .frame(width: 150, height: 225)
            .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .lineLimit(2)
                    .frame(width: 150, alignment: .leading)
                
                if let year = movie.year {
                    Text("\(year)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if !character.isEmpty {
                    Text("as \(character)")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                        .lineLimit(1)
                }
                
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.caption)
                    Text(String(format: "%.1f", movie.voteAverage))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(width: 150)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

struct TVShowCard: View {
    let show: TVShow
    let character: String
    let episodes: Int
    var onTap: (() -> Void)? = nil
    
    var body: some View {
        Group {
            if let onTap {
                Button(action: onTap) {
                    cardContent
                }
                .buttonStyle(.plain)
            } else {
                cardContent
            }
        }
    }
    
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: URL(string: show.posterURL ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .overlay(
                        Image(systemName: "tv")
                            .font(.title)
                            .foregroundColor(.gray)
                    )
            }
            .frame(width: 150, height: 225)
            .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(show.title)
                    .font(.headline)
                    .lineLimit(2)
                    .frame(width: 150, alignment: .leading)
                
                if let year = show.year {
                    Text("\(year)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if !character.isEmpty {
                    Text("as \(character)")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                        .lineLimit(1)
                }
                
                Text("\(episodes) episodes")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.caption)
                    Text(String(format: "%.1f", show.voteAverage))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(width: 150)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}
