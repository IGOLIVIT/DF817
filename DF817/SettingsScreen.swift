//
//  SettingsScreen.swift
//  DF817
//

import SwiftUI

struct SettingsScreen: View {
    @ObservedObject private var gameState = GameStateManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showResetAlert = false
    
    var body: some View {
        ZStack {
            // Background
            Color("BackgroundMain")
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Statistics section
                    SettingsSection(title: "Statistics") {
                        VStack(spacing: 0) {
                            StatRow(
                                icon: "checkmark.circle.fill",
                                title: "Levels Completed",
                                value: "\(gameState.statistics.levelsCompleted)"
                            )
                            
                            Divider()
                                .padding(.horizontal, 16)
                            
                            StatRow(
                                icon: "arrow.clockwise",
                                title: "Total Attempts",
                                value: "\(gameState.statistics.totalAttempts)"
                            )
                            
                            Divider()
                                .padding(.horizontal, 16)
                            
                            StatRow(
                                icon: "flame.fill",
                                title: "Best Streak",
                                value: "\(gameState.statistics.bestStreak)"
                            )
                            
                            Divider()
                                .padding(.horizontal, 16)
                            
                            StatRow(
                                icon: "star.fill",
                                title: "Perfect Runs",
                                value: "\(gameState.statistics.perfectRuns)"
                            )
                        }
                    }
                    
                    // Progress by difficulty
                    SettingsSection(title: "Progress") {
                        VStack(spacing: 0) {
                            ProgressRow(
                                difficulty: "Easy",
                                completed: gameState.statistics.easyCompleted,
                                total: Difficulty.easy.levelCount,
                                color: Color.green
                            )
                            
                            Divider()
                                .padding(.horizontal, 16)
                            
                            ProgressRow(
                                difficulty: "Normal",
                                completed: gameState.statistics.normalCompleted,
                                total: Difficulty.normal.levelCount,
                                color: Color.orange
                            )
                            
                            Divider()
                                .padding(.horizontal, 16)
                            
                            ProgressRow(
                                difficulty: "Hard",
                                completed: gameState.statistics.hardCompleted,
                                total: Difficulty.hard.levelCount,
                                color: Color.red
                            )
                        }
                    }
                    
                    // Preferences section
                    SettingsSection(title: "Preferences") {
                        VStack(spacing: 0) {
                            ToggleRow(
                                icon: "speaker.wave.2.fill",
                                title: "Sound Effects",
                                isOn: $gameState.soundEnabled
                            )
                            
                            Divider()
                                .padding(.horizontal, 16)
                            
                            ToggleRow(
                                icon: "iphone.radiowaves.left.and.right",
                                title: "Haptic Feedback",
                                isOn: $gameState.hapticEnabled
                            )
                        }
                    }
                    
                    // Reset section
                    SettingsSection(title: "Data") {
                        Button(action: {
                            showResetAlert = true
                        }) {
                            HStack {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.red)
                                    .frame(width: 28)
                                
                                Text("Reset Progress")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.red)
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.red.opacity(0.5))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                        }
                    }
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .navigationTitle("Settings")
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
        .alert("Reset Progress", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                gameState.resetProgress()
                dismiss()
            }
        } message: {
            Text("This will delete all your progress, statistics, and unlocked badges. This action cannot be undone.")
        }
    }
}

// MARK: - Settings Section
struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color("DarkElement").opacity(0.6))
                .padding(.horizontal, 4)
            
            VStack(spacing: 0) {
                content
            }
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white)
                    .shadow(color: Color("DarkElement").opacity(0.06), radius: 6, x: 0, y: 2)
            )
        }
    }
}

// MARK: - Stat Row
struct StatRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Color("AccentGreen"))
                .frame(width: 28)
            
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Color("DarkElement"))
            
            Spacer()
            
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(Color("DarkElement"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// MARK: - Progress Row
struct ProgressRow: View {
    let difficulty: String
    let completed: Int
    let total: Int
    let color: Color
    
    var progress: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(difficulty)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Color("DarkElement"))
                
                Spacer()
                
                Text("\(completed) / \(total)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(Color("DarkElement").opacity(0.7))
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color.opacity(0.2))
                        .frame(height: 6)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geometry.size.width * progress, height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// MARK: - Toggle Row
struct ToggleRow: View {
    let icon: String
    let title: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Color("AccentGreen"))
                .frame(width: 28)
            
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Color("DarkElement"))
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .tint(Color("AccentGreen"))
                .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

#Preview {
    if #available(iOS 16.0, *) {
        NavigationStack {
            SettingsScreen()
        }
    }
}

