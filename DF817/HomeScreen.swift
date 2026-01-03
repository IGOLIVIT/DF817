//
//  HomeScreen.swift
//  DF817
//

import SwiftUI

struct HomeScreen: View {
    @ObservedObject private var gameState = GameStateManager.shared
    @State private var showLevels = false
    @State private var showRewards = false
    @State private var showSettings = false
    @State private var selectedLevel: GameLevel?
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Animated background
                AnimatedBackground()
                
                VStack(spacing: 24) {
                    Spacer()
                    
                    // Logo area with animated road icon
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color("AccentGreen"))
                                .frame(width: 120, height: 120)
                                .shadow(color: Color("DarkElement").opacity(0.3), radius: 20, x: 0, y: 10)
                            
                            Image(systemName: "road.lanes")
                                .font(.system(size: 50, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.bottom, 40)
                    
                    Spacer()
                    
                    // Menu buttons
                    VStack(spacing: 16) {
                        MenuButton(title: "Start Game", icon: "play.fill") {
                            if let firstUnlockedLevel = gameState.levels.first(where: { $0.isUnlocked && !$0.isCompleted }) ?? gameState.levels.first(where: { $0.isUnlocked }) {
                                selectedLevel = firstUnlockedLevel
                            }
                        }
                        
                        MenuButton(title: "Levels", icon: "square.grid.3x3.fill") {
                            showLevels = true
                        }
                        
                        MenuButton(title: "Rewards", icon: "trophy.fill") {
                            showRewards = true
                        }
                        
                        MenuButton(title: "Settings", icon: "gearshape.fill") {
                            showSettings = true
                        }
                    }
                    .padding(.horizontal, 40)
                    
                    Spacer()
                    Spacer()
                }
            }
            .navigationDestination(isPresented: $showLevels) {
                LevelsScreen(selectedLevel: $selectedLevel)
            }
            .navigationDestination(isPresented: $showRewards) {
                RewardsScreen()
            }
            .navigationDestination(isPresented: $showSettings) {
                SettingsScreen()
            }
            .fullScreenCover(item: $selectedLevel) { level in
                GameScreen(level: level)
            }
        }
    }
}

// MARK: - Animated Background
struct AnimatedBackground: View {
    @State private var animateShapes = false
    
    var body: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    Color("BackgroundMain"),
                    Color("BackgroundMain").opacity(0.8)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Floating shapes
            GeometryReader { geometry in
                ForEach(0..<8, id: \.self) { index in
                    FloatingShape(
                        index: index,
                        size: geometry.size,
                        animating: animateShapes
                    )
                }
            }
        }
        .onAppear {
            animateShapes = true
        }
    }
}

struct FloatingShape: View {
    let index: Int
    let size: CGSize
    let animating: Bool
    
    @State private var position: CGPoint = .zero
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 1.0
    
    private let shapes = ["circle", "square", "triangle", "diamond"]
    
    var shapeView: some View {
        Group {
            switch index % 4 {
            case 0:
                Circle()
                    .fill(Color("AccentGreen").opacity(0.15))
            case 1:
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color("DarkElement").opacity(0.08))
            case 2:
                Circle()
                    .stroke(Color("AccentGreen").opacity(0.2), lineWidth: 2)
            default:
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color("DarkElement").opacity(0.1), lineWidth: 2)
            }
        }
    }
    
    var shapeSize: CGFloat {
        CGFloat(30 + (index * 10) % 40)
    }
    
    var body: some View {
        shapeView
            .frame(width: shapeSize, height: shapeSize)
            .rotationEffect(.degrees(rotation))
            .scaleEffect(scale)
            .position(position)
            .onAppear {
                // Initial random position
                position = CGPoint(
                    x: CGFloat.random(in: 0...size.width),
                    y: CGFloat.random(in: 0...size.height)
                )
                
                startAnimation()
            }
    }
    
    private func startAnimation() {
        let duration = Double.random(in: 15...25)
        
        withAnimation(
            .easeInOut(duration: duration)
            .repeatForever(autoreverses: true)
        ) {
            position = CGPoint(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: 0...size.height)
            )
            rotation = Double.random(in: 0...360)
            scale = CGFloat.random(in: 0.8...1.2)
        }
    }
}

// MARK: - Menu Button
struct MenuButton: View {
    let title: String
    let icon: String
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            GameStateManager.shared.triggerImpact(.light)
            action()
        }) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 24)
                
                Text(title)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .opacity(0.6)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color("AccentGreen"))
                    .shadow(color: Color("DarkElement").opacity(0.25), radius: 8, x: 0, y: 4)
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    HomeScreen()
}

