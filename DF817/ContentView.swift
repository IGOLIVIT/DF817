//
//  ContentView.swift
//  DF817
//
//  Created by IGOR on 30/12/2025.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject private var gameState = GameStateManager.shared
    
    var body: some View {
        Group {
            if gameState.hasCompletedOnboarding {
                HomeScreen()
            } else {
                OnboardingScreen()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: gameState.hasCompletedOnboarding)
    }
}

#Preview {
    ContentView()
}
