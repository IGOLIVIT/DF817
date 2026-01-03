//
//  RewardsScreen.swift
//  DF817
//

import SwiftUI

struct RewardsScreen: View {
    @ObservedObject private var gameState = GameStateManager.shared
    @Environment(\.dismiss) private var dismiss
    
    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var unlockedCount: Int {
        gameState.badges.filter { $0.isUnlocked }.count
    }
    
    var body: some View {
        ZStack {
            // Background
            Color("BackgroundMain")
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header stats
                VStack(spacing: 8) {
                    Text("\(unlockedCount) / \(gameState.badges.count)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(Color("DarkElement"))
                    
                    Text("Badges Collected")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color("DarkElement").opacity(0.7))
                }
                .padding(.top, 16)
                .padding(.bottom, 24)
                
                // Badges grid
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(gameState.badges) { badge in
                            BadgeCard(badge: badge)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle("Rewards")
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

// MARK: - Badge Card
struct BadgeCard: View {
    let badge: Badge
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 12) {
            // Badge icon
            ZStack {
                Circle()
                    .fill(badge.isUnlocked ? Color("AccentGreen") : Color.gray.opacity(0.3))
                    .frame(width: 70, height: 70)
                    .shadow(
                        color: badge.isUnlocked ? Color("AccentGreen").opacity(0.4) : Color.clear,
                        radius: badge.isUnlocked ? 10 : 0,
                        x: 0,
                        y: 4
                    )
                
                Image(systemName: badge.iconName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(badge.isUnlocked ? .white : .white.opacity(0.5))
                
                if !badge.isUnlocked {
                    // Lock overlay
                    Circle()
                        .fill(Color.black.opacity(0.2))
                        .frame(width: 70, height: 70)
                    
                    Image(systemName: "lock.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .scaleEffect(isAnimating && badge.isUnlocked ? 1.05 : 1.0)
            
            // Badge info
            VStack(spacing: 4) {
                Text(badge.name)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(Color("DarkElement"))
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                
                Text(badge.description)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(Color("DarkElement").opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(color: Color("DarkElement").opacity(0.08), radius: 8, x: 0, y: 2)
        )
        .opacity(badge.isUnlocked ? 1.0 : 0.7)
        .onAppear {
            if badge.isUnlocked {
                withAnimation(
                    .easeInOut(duration: 1.5)
                    .repeatForever(autoreverses: true)
                ) {
                    isAnimating = true
                }
            }
        }
    }
}

#Preview {
    if #available(iOS 16.0, *) {
        NavigationStack {
            RewardsScreen()
        }
    }
}

