//
//  LevelsScreen.swift
//  DF817
//

import SwiftUI

struct LevelsScreen: View {
    @ObservedObject private var gameState = GameStateManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDifficulty: Difficulty = .easy
    @Binding var selectedLevel: GameLevel?
    
    var body: some View {
        ZStack {
            // Background
            Color("BackgroundMain")
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Difficulty selector
                DifficultySelector(selectedDifficulty: $selectedDifficulty)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 20)
                
                // Levels list
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(gameState.getLevels(for: selectedDifficulty)) { level in
                            LevelCard(level: level) {
                                selectedLevel = level
                                dismiss()
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle("Levels")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { dismiss() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Back")
                    }
                    .foregroundColor(Color("DarkElement"))
                }
            }
        }
    }
}

// MARK: - Difficulty Selector
struct DifficultySelector: View {
    @Binding var selectedDifficulty: Difficulty
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(Difficulty.allCases, id: \.self) { difficulty in
                DifficultyTab(
                    difficulty: difficulty,
                    isSelected: selectedDifficulty == difficulty
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedDifficulty = difficulty
                    }
                    GameStateManager.shared.triggerImpact(.light)
                }
            }
        }
    }
}

struct DifficultyTab: View {
    let difficulty: Difficulty
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(difficulty.rawValue)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(isSelected ? .white : Color("DarkElement"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isSelected ? Color("AccentGreen") : Color.white.opacity(0.5))
                )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Level Card
struct LevelCard: View {
    let level: GameLevel
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            // Level number badge
            ZStack {
                Circle()
                    .fill(level.isCompleted ? Color("AccentGreen") : 
                          level.isUnlocked ? Color("DarkElement") : Color.gray.opacity(0.3))
                    .frame(width: 50, height: 50)
                
                if level.isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                } else if level.isUnlocked {
                    Text("\(level.levelNumber)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            
            // Level info
            VStack(alignment: .leading, spacing: 4) {
                Text(level.displayName)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundColor(Color("DarkElement"))
                
                Text(level.description)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(Color("DarkElement").opacity(0.7))
                    .lineLimit(1)
            }
            
            Spacer()
            
            // Play button
            if level.isUnlocked {
                Button(action: {
                    GameStateManager.shared.triggerImpact(.medium)
                    action()
                }) {
                    Text("Play")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color("AccentGreen"))
                        )
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(color: Color("DarkElement").opacity(0.08), radius: 8, x: 0, y: 2)
        )
        .opacity(level.isUnlocked ? 1.0 : 0.6)
    }
}

#Preview {
    if #available(iOS 16.0, *) {
        NavigationStack {
            LevelsScreen(selectedLevel: .constant(nil))
        }
    }
}

