//
//  OnboardingScreen.swift
//  DF817
//

import SwiftUI

struct OnboardingScreen: View {
    @ObservedObject private var gameState = GameStateManager.shared
    @State private var currentPage = 0
    @State private var isAnimating = false
    
    let pages = [
        OnboardingPage(
            title: "Learn How to Move",
            description: "Swipe left or right to change lanes and navigate through the road",
            icon: "arrow.left.and.right",
            animationType: .movement
        ),
        OnboardingPage(
            title: "Avoid Obstacles",
            description: "Stay alert and dodge the barriers that appear on your path",
            icon: "exclamationmark.triangle",
            animationType: .obstacles
        ),
        OnboardingPage(
            title: "Complete Levels and Collect Badges",
            description: "Progress through challenges and earn rewards for your achievements",
            icon: "trophy",
            animationType: .rewards
        )
    ]
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color("BackgroundMain"),
                    Color("BackgroundMain").opacity(0.9)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    
                    if currentPage < pages.count - 1 {
                        Button(action: skipOnboarding) {
                            Text("Skip")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(Color("DarkElement").opacity(0.6))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                    }
                }
                .padding(.top, 16)
                .padding(.horizontal, 20)
                .frame(height: 44)
                
                // Page content
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(
                            page: pages[index],
                            isActive: currentPage == index
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                
                // Page indicators
                HStack(spacing: 10) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Circle()
                            .fill(currentPage == index ? Color("AccentGreen") : Color("DarkElement").opacity(0.3))
                            .frame(width: currentPage == index ? 10 : 8, height: currentPage == index ? 10 : 8)
                            .animation(.easeInOut(duration: 0.2), value: currentPage)
                    }
                }
                .padding(.bottom, 32)
                
                // Next / Get Started button
                Button(action: nextPage) {
                    Text(currentPage == pages.count - 1 ? "Get Started" : "Next")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color("AccentGreen"))
                                .shadow(color: Color("DarkElement").opacity(0.2), radius: 8, x: 0, y: 4)
                        )
                }
                .buttonStyle(ScaleButtonStyle())
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
    }
    
    private func nextPage() {
        GameStateManager.shared.triggerImpact(.light)
        
        if currentPage < pages.count - 1 {
            withAnimation(.easeInOut(duration: 0.3)) {
                currentPage += 1
            }
        } else {
            completeOnboarding()
        }
    }
    
    private func skipOnboarding() {
        GameStateManager.shared.triggerImpact(.light)
        completeOnboarding()
    }
    
    private func completeOnboarding() {
        withAnimation(.easeInOut(duration: 0.3)) {
            gameState.hasCompletedOnboarding = true
        }
    }
}

// MARK: - Onboarding Page Model
struct OnboardingPage {
    let title: String
    let description: String
    let icon: String
    let animationType: OnboardingAnimationType
}

enum OnboardingAnimationType {
    case movement
    case obstacles
    case rewards
}

// MARK: - Onboarding Page View
struct OnboardingPageView: View {
    let page: OnboardingPage
    let isActive: Bool
    
    @State private var animationPhase = 0
    @State private var showContent = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Animated illustration
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 200, height: 200)
                
                AnimatedIllustration(type: page.animationType, isActive: isActive)
                    .frame(width: 180, height: 180)
            }
            .scaleEffect(showContent ? 1.0 : 0.8)
            .opacity(showContent ? 1.0 : 0.0)
            
            Spacer()
            
            // Text content
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(Color("DarkElement"))
                    .multilineTextAlignment(.center)
                
                Text(page.description)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(Color("DarkElement").opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 20)
            }
            .offset(y: showContent ? 0 : 20)
            .opacity(showContent ? 1.0 : 0.0)
            
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 30)
        .onChange(of: isActive) { active in
            if active {
                showContent = false
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) {
                    showContent = true
                }
            }
        }
        .onAppear {
            if isActive {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.3)) {
                    showContent = true
                }
            }
        }
    }
}

// MARK: - Animated Illustration
struct AnimatedIllustration: View {
    let type: OnboardingAnimationType
    let isActive: Bool
    
    var body: some View {
        switch type {
        case .movement:
            MovementAnimation(isActive: isActive)
        case .obstacles:
            ObstaclesAnimation(isActive: isActive)
        case .rewards:
            RewardsAnimation(isActive: isActive)
        }
    }
}

// MARK: - Movement Animation
struct MovementAnimation: View {
    let isActive: Bool
    @State private var playerPosition: CGFloat = 0
    @State private var showLeftArrow: Bool = true
    
    var body: some View {
        ZStack {
            // Road lines
            VStack(spacing: 20) {
                ForEach(0..<5, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color("DarkElement").opacity(0.2))
                        .frame(width: 4, height: 20)
                }
            }
            
            // Player
            Circle()
                .fill(Color("AccentGreen"))
                .frame(width: 40, height: 40)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                )
                .shadow(color: Color("AccentGreen").opacity(0.5), radius: 8, x: 0, y: 0)
                .offset(x: playerPosition)
            
            // Arrows
            HStack(spacing: 80) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color("DarkElement").opacity(showLeftArrow ? 0.8 : 0.3))
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color("DarkElement").opacity(!showLeftArrow ? 0.8 : 0.3))
            }
            .offset(y: 70)
        }
        .onAppear {
            if isActive {
                startAnimation()
            }
        }
        .onChange(of: isActive) { active in
            if active {
                startAnimation()
            }
        }
    }
    
    private func startAnimation() {
        // Простая анимация без таймеров
        withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
            playerPosition = 40
        }
        
        // Анимация стрелок
        withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true).delay(0.4)) {
            showLeftArrow.toggle()
        }
    }
}

// MARK: - Obstacles Animation
struct ObstaclesAnimation: View {
    let isActive: Bool
    @State private var obstacleOffset: CGFloat = -80
    @State private var playerDodge: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Player
            Circle()
                .fill(Color("AccentGreen"))
                .frame(width: 40, height: 40)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                )
                .shadow(color: Color("AccentGreen").opacity(0.5), radius: 8, x: 0, y: 0)
                .offset(x: playerDodge, y: 40)
            
            // Obstacle
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.red)
                .frame(width: 50, height: 30)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.5), lineWidth: 2)
                )
                .offset(y: obstacleOffset)
            
            // Warning icon
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Color.orange)
                .offset(y: -60)
                .opacity(obstacleOffset < 0 ? 1.0 : 0.0)
        }
        .onAppear {
            if isActive {
                startAnimation()
            }
        }
        .onChange(of: isActive) { active in
            if active {
                obstacleOffset = -80
                playerDodge = 0
                startAnimation()
            }
        }
    }
    
    private func startAnimation() {
        // Анимация препятствия без таймеров
        withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
            obstacleOffset = 120
        }
        
        // Анимация уклонения игрока
        withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true).delay(0.3)) {
            playerDodge = 40
        }
    }
}

// MARK: - Rewards Animation
struct RewardsAnimation: View {
    let isActive: Bool
    @State private var badgeScales: [CGFloat] = [0.8, 0.8, 0.8]
    @State private var badgeRotations: [Double] = [0, 0, 0]
    @State private var showSparkles = false
    
    var body: some View {
        ZStack {
            // Badges
            HStack(spacing: 16) {
                ForEach(0..<3, id: \.self) { index in
                    ZStack {
                        Circle()
                            .fill(Color("AccentGreen"))
                            .frame(width: 50, height: 50)
                            .scaleEffect(badgeScales[index])
                            .rotationEffect(.degrees(badgeRotations[index]))
                            .shadow(color: Color("AccentGreen").opacity(0.4), radius: 6, x: 0, y: 2)
                        
                        Image(systemName: badgeIcons[index])
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .scaleEffect(badgeScales[index])
                    }
                }
            }
            
            // Sparkles
            if showSparkles {
                ForEach(0..<8, id: \.self) { index in
                    Image(systemName: "sparkle")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color("BackgroundMain"))
                        .offset(
                            x: CGFloat.random(in: -60...60),
                            y: CGFloat.random(in: -60...60)
                        )
                        .opacity(Double.random(in: 0.5...1.0))
                }
            }
        }
        .onAppear {
            startAnimation()
        }
        .onChange(of: isActive) { active in
            if active {
                startAnimation()
            }
        }
    }
    
    private var badgeIcons: [String] {
        ["star.fill", "shield.fill", "crown.fill"]
    }
    
    private func startAnimation() {
        guard isActive else { return }
        
        // Animate badges sequentially
        for index in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.2) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                    badgeScales[index] = 1.0
                    badgeRotations[index] = 360
                }
            }
        }
        
        // Show sparkles
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(.easeInOut(duration: 0.3)) {
                showSparkles = true
            }
        }
        
        // Pulse animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                for index in 0..<3 {
                    badgeScales[index] = 1.1
                }
            }
        }
    }
}

#Preview {
    OnboardingScreen()
}

