//
//  ActorBrowserView.swift
//  ActorKnowledge
//

import SwiftUI

struct ActorBrowserView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var sortOption = SortOption.name
    
    enum SortOption: String, CaseIterable {
        case name = "Name"
        case popularity = "Popularity"
        case content = "Content Count"
    }
    
    private var filteredActors: [ActorProfile] {
        let allActors = ActorRepository.shared.getAllActors()
        let filtered = searchText.isEmpty ? allActors : allActors.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
        
        switch sortOption {
        case .name:
            return filtered.sorted { $0.name < $1.name }
        case .popularity:
            return filtered.sorted { $0.popularity > $1.popularity }
        case .content:
            return filtered.sorted { actor1, actor2 in
                let count1 = appViewModel.getTotalContent(for: actor1)
                let count2 = appViewModel.getTotalContent(for: actor2)
                return count1 > count2
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text("Actor Browser")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("\(ActorRepository.shared.actorMap.count) actors in your library")
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                
                Spacer()
                
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            Divider()
            
            // Search and Sort
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.secondary)
                    
                    TextField("Search actors...", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                }
                
                Picker("Sort by", selection: $sortOption) {
                    ForEach(SortOption.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 150)
            }
            .padding()
            
            // Actor Grid
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 160), spacing: 16)
                ], spacing: 16) {
                    ForEach(filteredActors) { actor in
                        ActorBrowserCard(actor: actor) {
                            appViewModel.openActorDetail(actor, origin: .search)
                            dismiss()
                        }
                    }
                }
                .padding()
            }
        }
        .frame(width: 800, height: 700)
    }
}

struct ActorBrowserCard: View {
    let actor: ActorProfile
    let onTap: () -> Void
    @EnvironmentObject var appViewModel: AppViewModel
    
    var totalContent: Int {
        appViewModel.getTotalContent(for: actor)
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                AsyncImage(
                    url: URL(string: actor.profileUrl ?? ""),
                    transaction: Transaction(animation: .easeInOut)
                ) { phase in
                    switch phase {
                    case .empty:
                        placeholder
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .transition(.opacity)
                    case .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
                .frame(width: 100, height: 140)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                VStack(spacing: 2) {
                    Text(actor.name)
                        .font(.caption)
                        .fontWeight(.medium)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.primary)
                    
                    Text("\(totalContent) titles")
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(width: 120)
            .padding(8)
        }
        .buttonStyle(.plain)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
        .pointerHover()
    }
    
    private var placeholder: some View {
        Rectangle()
            .fill(Color(.tertiaryLabelColor))
            .overlay(
                Image(systemName: "person.fill")
                    .font(.title2)
                    .foregroundStyle(Color(.secondaryLabelColor))
            )
    }
}
