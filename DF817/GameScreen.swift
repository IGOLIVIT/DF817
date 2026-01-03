//
//  GameScreen.swift
//  DF817
//

import SwiftUI

struct GameScreen: View {
    let level: GameLevel
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var gameState = GameStateManager.shared
    
    // Game state
    @State private var playerLane: Int = 1
    @State private var obstacles: [Obstacle] = []
    @State private var progress: Double = 0
    @State private var isGameOver = false
    @State private var isLevelComplete = false
    @State private var isPaused = false
    @State private var hitCount = 0
    @State private var gameTimer: Timer?
    @State private var obstacleTimer: Timer?
    @State private var gameAreaHeight: CGFloat = 0
    
    // Animation
    @State private var roadOffset: CGFloat = 0
    @State private var playerScale: CGFloat = 1.0
    @State private var showFlash = false
    
    private let laneCount = 3
    private let baseSpeed: Double = 2.5
    private let levelDuration: Double = 30.0
    
    var currentSpeed: Double {
        baseSpeed * level.difficulty.speedMultiplier * (1 + progress * 0.5)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                Color("DarkElement")
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Top bar
                    GameTopBar(
                        progress: progress,
                        isGameActive: !isGameOver && !isLevelComplete && !isPaused,
                        onPause: pauseGame
                    )
                    
                    // Game area
                    GeometryReader { gameGeometry in
                        ZStack {
                            // Road
                            RoadView(laneCount: laneCount, offset: roadOffset)
                            
                            // Obstacles
                            ForEach(obstacles) { obstacle in
                                ObstacleView(obstacle: obstacle, gameSize: gameGeometry.size, laneCount: laneCount)
                            }
                            
                            // Player
                            PlayerView(
                                lane: playerLane,
                                laneCount: laneCount,
                                gameSize: gameGeometry.size,
                                scale: playerScale
                            )
                            
                            // Flash effect on collision
                            if showFlash {
                                Color.red.opacity(0.3)
                            }
                        }
                        .onAppear {
                            gameAreaHeight = gameGeometry.size.height
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .gesture(
                        DragGesture(minimumDistance: 20)
                            .onEnded { value in
                                handleSwipe(value)
                            }
                    )
                    
                    // Control buttons
                    ControlButtons(
                        onLeft: moveLeft,
                        onRight: moveRight
                    )
                    .padding(.bottom, 20)
                }
                
                // Overlays
                if isGameOver {
                    GameOverOverlay(
                        onRetry: restartGame,
                        onExit: exitGame
                    )
                }
                
                if isLevelComplete {
                    LevelCompleteOverlay(
                        level: level,
                        wasPerfect: hitCount == 0,
                        onContinue: continueToNext
                    )
                }
                
                if isPaused {
                    PauseOverlay(
                        onResume: resumeGame,
                        onExit: exitGame
                    )
                }
            }
        }
        .onAppear {
            startGame()
        }
        .onDisappear {
            stopGame()
        }
    }
    
    // MARK: - Game Logic
    
    private func startGame() {
        gameState.startLevel(level)
        resetGameState()
        startTimers()
    }
    
    private func resetGameState() {
        playerLane = 1
        obstacles = []
        progress = 0
        isGameOver = false
        isLevelComplete = false
        isPaused = false
        hitCount = 0
    }
    
    private func startTimers() {
        // Main game loop
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { _ in
            guard !isPaused && !isGameOver && !isLevelComplete else { return }
            updateGame()
        }
        
        // Spawn obstacles
        let spawnInterval = 1.5 / level.difficulty.speedMultiplier
        obstacleTimer = Timer.scheduledTimer(withTimeInterval: spawnInterval, repeats: true) { _ in
            guard !isPaused && !isGameOver && !isLevelComplete else { return }
            spawnObstacle()
        }
    }
    
    private func stopGame() {
        gameTimer?.invalidate()
        obstacleTimer?.invalidate()
        gameTimer = nil
        obstacleTimer = nil
    }
    
    private func updateGame() {
        // Update progress
        progress += 1.0 / (levelDuration * 60.0)
        
        if progress >= 1.0 {
            completeLevel()
            return
        }
        
        // Update road animation
        roadOffset += CGFloat(currentSpeed * 2)
        if roadOffset > 100 {
            roadOffset = 0
        }
        
        // Update obstacles
        updateObstacles()
        
        // Check collisions
        checkCollisions()
    }
    
    private func spawnObstacle() {
        let occupiedLanes = obstacles
            .filter { $0.position < 0.2 }
            .map { $0.lane }
        
        var availableLanes = Array(0..<laneCount).filter { !occupiedLanes.contains($0) }
        if availableLanes.isEmpty {
            availableLanes = Array(0..<laneCount)
        }
        
        let count = min(level.difficulty.obstacleCount, availableLanes.count)
        let selectedLanes = availableLanes.shuffled().prefix(max(1, count - 1))
        
        for lane in selectedLanes {
            let obstacle = Obstacle(
                id: UUID(),
                lane: lane,
                position: -0.1,
                type: ObstacleType.allCases.randomElement() ?? .barrier
            )
            obstacles.append(obstacle)
        }
    }
    
    private func updateObstacles() {
        let speed = currentSpeed * 0.008
        
        obstacles = obstacles.compactMap { obstacle in
            var updated = obstacle
            updated.position += speed
            
            if updated.position > 1.2 {
                return nil
            }
            return updated
        }
    }
    
    private func checkCollisions() {
        let playerPosition = 0.75
        let hitZone = 0.08
        
        for obstacle in obstacles {
            if obstacle.lane == playerLane &&
               abs(obstacle.position - playerPosition) < hitZone &&
               !obstacle.hasHit {
                handleCollision(obstacle)
                break
            }
        }
    }
    
    private func handleCollision(_ obstacle: Obstacle) {
        // Mark obstacle as hit
        if let index = obstacles.firstIndex(where: { $0.id == obstacle.id }) {
            obstacles[index].hasHit = true
        }
        
        hitCount += 1
        
        // Visual feedback
        withAnimation(.easeOut(duration: 0.1)) {
            playerScale = 0.8
            showFlash = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                playerScale = 1.0
            }
            showFlash = false
        }
        
        gameState.triggerHaptic(.error)
        
        // Game over after collision
        isGameOver = true
        stopGame()
        gameState.failLevel(level)
    }
    
    private func completeLevel() {
        isLevelComplete = true
        stopGame()
        gameState.completeLevel(level, wasPerfect: hitCount == 0)
    }
    
    private func handleSwipe(_ value: DragGesture.Value) {
        guard !isPaused && !isGameOver && !isLevelComplete else { return }
        
        let horizontal = value.translation.width
        
        if horizontal < -30 {
            moveLeft()
        } else if horizontal > 30 {
            moveRight()
        }
    }
    
    private func moveLeft() {
        guard playerLane > 0 && !isPaused && !isGameOver && !isLevelComplete else { return }
        gameState.triggerImpact(.light)
        withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
            playerLane -= 1
        }
    }
    
    private func moveRight() {
        guard playerLane < laneCount - 1 && !isPaused && !isGameOver && !isLevelComplete else { return }
        gameState.triggerImpact(.light)
        withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
            playerLane += 1
        }
    }
    
    private func pauseGame() {
        isPaused = true
        gameTimer?.invalidate()
        obstacleTimer?.invalidate()
    }
    
    private func resumeGame() {
        isPaused = false
        startTimers()
    }
    
    private func restartGame() {
        stopGame()
        resetGameState()
        startTimers()
    }
    
    private func exitGame() {
        stopGame()
        dismiss()
    }
    
    private func continueToNext() {
        exitGame()
    }
}

// MARK: - Obstacle Model
struct Obstacle: Identifiable {
    let id: UUID
    let lane: Int
    var position: Double
    let type: ObstacleType
    var hasHit: Bool = false
}

enum ObstacleType: CaseIterable {
    case barrier
    case cone
    case box
    
    var color: Color {
        switch self {
        case .barrier: return Color.red
        case .cone: return Color.orange
        case .box: return Color.purple
        }
    }
    
    var icon: String {
        switch self {
        case .barrier: return "rectangle.fill"
        case .cone: return "triangle.fill"
        case .box: return "square.fill"
        }
    }
}

// MARK: - Game Top Bar
struct GameTopBar: View {
    let progress: Double
    let isGameActive: Bool
    let onPause: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button(action: {
                    if isGameActive {
                        onPause()
                    }
                }) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(isGameActive ? 0.2 : 0.1))
                        )
                }
                .disabled(!isGameActive)
                
                Spacer()
                
                Text("\(Int(progress * 100))%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 20)
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.3))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color("AccentGreen"))
                        .frame(width: geometry.size.width * min(progress, 1.0), height: 8)
                        .animation(.linear(duration: 0.1), value: progress)
                }
            }
            .frame(height: 8)
            .padding(.horizontal, 20)
        }
        .padding(.top, 8)
        .padding(.bottom, 16)
        .background(Color("DarkElement"))
    }
}

// MARK: - Road View
struct RoadView: View {
    let laneCount: Int
    let offset: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Road background
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                
                // Lane dividers
                HStack(spacing: 0) {
                    ForEach(0..<laneCount, id: \.self) { index in
                        if index > 0 {
                            DashedLaneLine(offset: offset)
                                .frame(width: 4)
                        }
                        
                        Color.clear
                            .frame(width: geometry.size.width / CGFloat(laneCount))
                    }
                }
                
                // Road edges
                HStack {
                    Rectangle()
                        .fill(Color("BackgroundMain"))
                        .frame(width: 6)
                    
                    Spacer()
                    
                    Rectangle()
                        .fill(Color("BackgroundMain"))
                        .frame(width: 6)
                }
            }
        }
    }
}

struct DashedLaneLine: View {
    let offset: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let dashHeight: CGFloat = 40
                let gapHeight: CGFloat = 30
                let totalHeight = dashHeight + gapHeight
                let startY = -totalHeight + (offset.truncatingRemainder(dividingBy: totalHeight))
                
                var y = startY
                while y < geometry.size.height + totalHeight {
                    path.addRect(CGRect(x: 0, y: y, width: 4, height: dashHeight))
                    y += totalHeight
                }
            }
            .fill(Color.white.opacity(0.4))
        }
    }
}

// MARK: - Player View
struct PlayerView: View {
    let lane: Int
    let laneCount: Int
    let gameSize: CGSize
    let scale: CGFloat
    
    private var laneWidth: CGFloat {
        gameSize.width / CGFloat(laneCount)
    }
    
    private var xPosition: CGFloat {
        laneWidth * (CGFloat(lane) + 0.5)
    }
    
    var body: some View {
        ZStack {
            // Glow effect
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color("AccentGreen").opacity(0.6), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 40
                    )
                )
                .frame(width: 80, height: 80)
            
            // Player shape
            Circle()
                .fill(Color("AccentGreen"))
                .frame(width: 40, height: 40)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                )
                .shadow(color: Color("AccentGreen").opacity(0.8), radius: 10, x: 0, y: 0)
        }
        .scaleEffect(scale)
        .position(x: xPosition, y: gameSize.height * 0.75)
    }
}

// MARK: - Obstacle View
struct ObstacleView: View {
    let obstacle: Obstacle
    let gameSize: CGSize
    let laneCount: Int
    
    private var laneWidth: CGFloat {
        gameSize.width / CGFloat(laneCount)
    }
    
    private var xPosition: CGFloat {
        laneWidth * (CGFloat(obstacle.lane) + 0.5)
    }
    
    private var yPosition: CGFloat {
        gameSize.height * obstacle.position
    }
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(obstacle.type.color)
                .frame(width: laneWidth * 0.6, height: 50)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.3), lineWidth: 2)
                )
                .shadow(color: obstacle.type.color.opacity(0.5), radius: 5, x: 0, y: 2)
        }
        .position(x: xPosition, y: yPosition)
    }
}

// MARK: - Control Buttons
struct ControlButtons: View {
    let onLeft: () -> Void
    let onRight: () -> Void
    
    var body: some View {
        HStack(spacing: 40) {
            ControlButton(icon: "chevron.left", action: onLeft)
            ControlButton(icon: "chevron.right", action: onRight)
        }
        .padding(.horizontal, 40)
    }
}

struct ControlButton: View {
    let icon: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Color("DarkElement"))
                .frame(width: 80, height: 60)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color("BackgroundMain"))
                        .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 2)
                )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Overlays
struct GameOverOverlay: View {
    let onRetry: () -> Void
    let onExit: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(Color.red)
                
                Text("Collision!")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("You hit an obstacle")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
                
                VStack(spacing: 12) {
                    Button(action: onRetry) {
                        Text("Try Again")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color("AccentGreen"))
                            )
                    }
                    
                    Button(action: onExit) {
                        Text("Exit")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.white.opacity(0.5), lineWidth: 2)
                            )
                    }
                }
                .padding(.horizontal, 40)
            }
            .padding(32)
        }
    }
}

struct LevelCompleteOverlay: View {
    let level: GameLevel
    let wasPerfect: Bool
    let onContinue: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Image(systemName: wasPerfect ? "star.fill" : "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(Color("AccentGreen"))
                
                Text(wasPerfect ? "Perfect!" : "Level Complete!")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                if wasPerfect {
                    Text("No collisions!")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(Color("BackgroundMain"))
                }
                
                VStack(spacing: 12) {
                    Button(action: onContinue) {
                        Text("Continue")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color("AccentGreen"))
                            )
                    }
                }
                .padding(.horizontal, 40)
            }
            .padding(32)
        }
    }
}

struct PauseOverlay: View {
    let onResume: () -> Void
    let onExit: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(Color("BackgroundMain"))
                
                Text("Paused")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                VStack(spacing: 12) {
                    Button(action: onResume) {
                        Text("Resume")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color("AccentGreen"))
                            )
                    }
                    
                    Button(action: onExit) {
                        Text("Exit to Menu")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.white.opacity(0.5), lineWidth: 2)
                            )
                    }
                }
                .padding(.horizontal, 40)
            }
            .padding(32)
        }
    }
}

#Preview {
    GameScreen(level: GameLevel(id: 1, difficulty: .easy, levelNumber: 1, isUnlocked: true, isCompleted: false))
}

