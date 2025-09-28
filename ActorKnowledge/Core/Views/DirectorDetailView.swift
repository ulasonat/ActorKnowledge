//
//  DirectorDetailView.swift
//  ActorKnowledge
//

import SwiftUI

struct DirectorDetailView: View {
    let director: DirectorSummary
    @EnvironmentObject var appViewModel: AppViewModel

    @State private var details: TMDBPersonDetails?
    @State private var isLoadingDetails = true
    @State private var detailsError: String?

    private var directedMovies: [Movie] {
        appViewModel.getMoviesDirected(by: director)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                Divider()
                moviesSection
            }
        }
        .task(id: director.id) {
            await loadDetailsIfNeeded()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button(action: { appViewModel.currentView = .start }) {
                    Label("Back to Search", systemImage: "chevron.left")
                }
                .buttonStyle(.bordered)

                Spacer()
            }
            .padding(.horizontal)

            HStack(alignment: .top, spacing: 20) {
                AsyncImage(url: details?.profilePathURL ?? director.profileURL) { phase in
                    switch phase {
                    case .empty:
                        placeholder
                            .redacted(reason: .placeholder)
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
                .frame(width: 280, height: 380)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(radius: 8)

                VStack(alignment: .leading, spacing: 12) {
                    Text(details?.name ?? director.name)
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    if let department = details?.knownForDepartment ?? director.knownForDepartment {
                        Text(department)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    if let birthday = details?.birthday, !birthday.isEmpty {
                        Text("Born: \(formatDate(birthday))")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    if let birthplace = details?.placeOfBirth, !birthplace.isEmpty {
                        Text("Birthplace: \(birthplace)")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    if let homepage = details?.homepage, let url = URL(string: homepage) {
                        Link("Official Website", destination: url)
                            .font(.headline)
                            .foregroundStyle(Color.accentColor)
                    }

                    if let biography = details?.biography, !biography.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(biography)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .lineLimit(8)
                            .padding(.top, 8)
                    } else if isLoadingDetails {
                        ProgressView()
                            .padding(.top, 8)
                    } else if let detailsError {
                        Text(detailsError)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    } else {
                        Text("Biography not available.")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private var moviesSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Movies You've Seen")
                .font(.title)
                .fontWeight(.bold)
                .padding(.horizontal)

            if directedMovies.isEmpty {
                Text("No directed movies found in your watched list.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 16) {
                        ForEach(directedMovies) { movie in
                            MovieCard(movie: movie, character: "") {
                                appViewModel.openMovieDetail(from: movie)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    private func loadDetailsIfNeeded() async {
        guard details == nil else {
            await MainActor.run { self.isLoadingDetails = false }
            return
        }
        do {
            let response = try await appViewModel.fetchDirectorDetails(id: director.id)
            await MainActor.run {
                self.details = response
                self.isLoadingDetails = false
                self.detailsError = nil
            }
        } catch {
            await MainActor.run {
                self.detailsError = "Unable to load director details (\(error.localizedDescription))."
                self.isLoadingDetails = false
            }
        }
    }

    private var placeholder: some View {
        Rectangle()
            .fill(Color(.tertiaryLabelColor))
            .overlay(
                Image(systemName: "person.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
    }

    private func formatDate(_ dateString: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: dateString) else { return dateString }
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
}

private extension TMDBPersonDetails {
    var profilePathURL: URL? {
        guard let profilePath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(profilePath)")
    }
}
