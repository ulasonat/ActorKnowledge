//
//  Extensions.swift
//  ActorKnowledge
//

import SwiftUI
import UniformTypeIdentifiers

extension View {
    func pointerHover() -> some View {
        self.onHover { isHovering in
            if isHovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

extension Color {
    static let backgroundColor = Color(.controlBackgroundColor)
    static let cardBackground = Color(.controlBackgroundColor)
}

struct LoadingView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text(message)
                .font(.headline)
                .foregroundStyle(Color.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.backgroundColor)
    }
}

// Animation helpers
extension View {
    func animatedScale(when condition: Bool) -> some View {
        self.scaleEffect(condition ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: condition)
    }
}
