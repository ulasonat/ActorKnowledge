//
//  ActorCard.swift
//  ActorKnowledge
//

import SwiftUI

struct ActorCard: View {
    let actor: ActorProfile
    let onTap: () -> Void
    @EnvironmentObject var appViewModel: AppViewModel
    
    var totalContent: Int {
        appViewModel.getTotalContent(for: actor)
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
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
                .frame(width: 120, height: 160)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                VStack(spacing: 4) {
                    Text(actor.name)
                        .font(.headline)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.primary)
                    
                    Text("\(totalContent) titles")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                    
                    if let age = actor.age {
                        Text("Age \(age)")
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                    }
                }
            }
            .frame(width: 140)
            .padding()
            .background(Color(.controlBackgroundColor))
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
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
    }
}
