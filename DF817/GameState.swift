//
//  GameState.swift
//  DF817
//

import SwiftUI
import Combine

// MARK: - Difficulty Enum
enum Difficulty: String, CaseIterable, Codable {
    case easy = "Easy"
    case normal = "Normal"
    case hard = "Hard"
    
    var speedMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .normal: return 1.5
        case .hard: return 2.0
        }
    }
    
    var obstacleCount: Int {
        switch self {
        case .easy: return 2
        case .normal: return 3
        case .hard: return 4
        }
    }
    
    var levelCount: Int {
        return 10
    }
}

// MARK: - Level Model
struct GameLevel: Identifiable, Codable, Hashable {
    let id: Int
    let difficulty: Difficulty
    let levelNumber: Int // Номер уровня внутри сложности (1-10)
    var isUnlocked: Bool
    var isCompleted: Bool
    
    var displayName: String {
        return "Level \(levelNumber)"
    }
    
    var description: String {
        switch difficulty {
        case .easy:
            return "Navigate through gentle curves"
        case .normal:
            return "Watch for faster obstacles"
        case .hard:
            return "Master the chaotic roads"
        }
    }
    
    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: GameLevel, rhs: GameLevel) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Badge Model
struct Badge: Identifiable, Codable {
    let id: String
    let name: String
    let description: String
    let iconName: String
    var isUnlocked: Bool
    
    static let allBadges: [Badge] = [
        Badge(id: "first_step", name: "First Step", description: "Complete your first level", iconName: "star.fill", isUnlocked: false),
        Badge(id: "easy_master", name: "Easy Master", description: "Complete all Easy levels", iconName: "shield.fill", isUnlocked: false),
        Badge(id: "normal_master", name: "Normal Master", description: "Complete all Normal levels", iconName: "bolt.shield.fill", isUnlocked: false),
        Badge(id: "hard_master", name: "Hard Master", description: "Complete all Hard levels", iconName: "crown.fill", isUnlocked: false),
        Badge(id: "streak_3", name: "Triple Threat", description: "Complete 3 levels in a row", iconName: "flame.fill", isUnlocked: false),
        Badge(id: "streak_5", name: "Unstoppable", description: "Complete 5 levels in a row", iconName: "bolt.fill", isUnlocked: false),
        Badge(id: "perfect_run", name: "Perfect Run", description: "Complete a level without hitting anything", iconName: "sparkles", isUnlocked: false),
        Badge(id: "road_warrior", name: "Road Warrior", description: "Complete 15 levels total", iconName: "car.fill", isUnlocked: false),
        Badge(id: "speed_demon", name: "Speed Demon", description: "Complete 5 Hard levels", iconName: "hare.fill", isUnlocked: false),
        Badge(id: "explorer", name: "Explorer", description: "Try all difficulty modes", iconName: "map.fill", isUnlocked: false),
        Badge(id: "persistent", name: "Persistent", description: "Attempt a level 10 times", iconName: "arrow.clockwise", isUnlocked: false),
        Badge(id: "completionist", name: "Completionist", description: "Complete all 30 levels", iconName: "trophy.fill", isUnlocked: false)
    ]
}

// MARK: - Statistics Model
struct GameStatistics: Codable {
    var levelsCompleted: Int = 0
    var totalAttempts: Int = 0
    var currentStreak: Int = 0
    var bestStreak: Int = 0
    var easyCompleted: Int = 0
    var normalCompleted: Int = 0
    var hardCompleted: Int = 0
    var difficultiesPlayed: Set<String> = []
    var perfectRuns: Int = 0
    var attemptsPerLevel: [String: Int] = [:]
}

// MARK: - Game State Manager
class GameStateManager: ObservableObject {
    static let shared = GameStateManager()
    
    @Published var hasCompletedOnboarding: Bool {
        didSet { saveData() }
    }
    @Published var levels: [GameLevel] = []
    @Published var badges: [Badge] = []
    @Published var statistics: GameStatistics = GameStatistics()
    @Published var soundEnabled: Bool = true {
        didSet { saveData() }
    }
    @Published var hapticEnabled: Bool = true {
        didSet { saveData() }
    }
    
    private let userDefaultsKey = "CrosswayHorizonGameData"
    
    init() {
        self.hasCompletedOnboarding = false
        loadData()
    }
    
    private func generateLevels() -> [GameLevel] {
        var allLevels: [GameLevel] = []
        
        for difficulty in Difficulty.allCases {
            for i in 1...difficulty.levelCount {
                let isFirst = difficulty == .easy && i == 1
                allLevels.append(GameLevel(
                    id: allLevels.count + 1,
                    difficulty: difficulty,
                    levelNumber: i,
                    isUnlocked: isFirst,
                    isCompleted: false
                ))
            }
        }
        
        return allLevels
    }
    
    func getLevels(for difficulty: Difficulty) -> [GameLevel] {
        return levels.filter { $0.difficulty == difficulty }
    }
    
    func completeLevel(_ level: GameLevel, wasPerfect: Bool = false) {
        guard let index = levels.firstIndex(where: { $0.id == level.id }) else { return }
        
        let wasAlreadyCompleted = levels[index].isCompleted
        
        // Увеличиваем счетчик попыток при любом прохождении
        statistics.totalAttempts += 1
        
        // Mark as completed
        if !wasAlreadyCompleted {
            levels[index].isCompleted = true
            statistics.levelsCompleted += 1
            
            // Update difficulty-specific counters
            switch level.difficulty {
            case .easy:
                statistics.easyCompleted += 1
            case .normal:
                statistics.normalCompleted += 1
            case .hard:
                statistics.hardCompleted += 1
            }
        }
        
        // Streak увеличивается при любом успешном прохождении
        statistics.currentStreak += 1
        if statistics.currentStreak > statistics.bestStreak {
            statistics.bestStreak = statistics.currentStreak
        }
        
        if wasPerfect {
            statistics.perfectRuns += 1
        }
        
        // Unlock next level
        if index + 1 < levels.count && !levels[index + 1].isUnlocked {
            levels[index + 1].isUnlocked = true
        }
        
        // Check badges
        checkAndUnlockBadges()
        
        saveData()
        triggerHaptic(.success)
    }
    
    func failLevel(_ level: GameLevel) {
        statistics.totalAttempts += 1
        statistics.currentStreak = 0
        
        let levelKey = "\(level.difficulty.rawValue)_\(level.id)"
        statistics.attemptsPerLevel[levelKey, default: 0] += 1
        
        if statistics.attemptsPerLevel[levelKey, default: 0] >= 10 {
            unlockBadge("persistent")
        }
        
        saveData()
        triggerHaptic(.error)
    }
    
    func startLevel(_ level: GameLevel) {
        statistics.difficultiesPlayed.insert(level.difficulty.rawValue)
        
        if statistics.difficultiesPlayed.count >= 3 {
            unlockBadge("explorer")
        }
        
        saveData()
    }
    
    private func checkAndUnlockBadges() {
        // First step
        if statistics.levelsCompleted >= 1 {
            unlockBadge("first_step")
        }
        
        // Easy master
        if statistics.easyCompleted >= Difficulty.easy.levelCount {
            unlockBadge("easy_master")
        }
        
        // Normal master
        if statistics.normalCompleted >= Difficulty.normal.levelCount {
            unlockBadge("normal_master")
        }
        
        // Hard master
        if statistics.hardCompleted >= Difficulty.hard.levelCount {
            unlockBadge("hard_master")
        }
        
        // Streaks
        if statistics.bestStreak >= 3 {
            unlockBadge("streak_3")
        }
        if statistics.bestStreak >= 5 {
            unlockBadge("streak_5")
        }
        
        // Perfect run
        if statistics.perfectRuns >= 1 {
            unlockBadge("perfect_run")
        }
        
        // Road warrior
        if statistics.levelsCompleted >= 15 {
            unlockBadge("road_warrior")
        }
        
        // Speed demon
        if statistics.hardCompleted >= 5 {
            unlockBadge("speed_demon")
        }
        
        // Completionist
        let totalLevels = Difficulty.allCases.reduce(0) { $0 + $1.levelCount }
        if statistics.levelsCompleted >= totalLevels {
            unlockBadge("completionist")
        }
    }
    
    private func unlockBadge(_ id: String) {
        guard let index = badges.firstIndex(where: { $0.id == id && !$0.isUnlocked }) else { return }
        badges[index].isUnlocked = true
        saveData()
    }
    
    func resetProgress() {
        levels = generateLevels()
        badges = Badge.allBadges
        statistics = GameStatistics()
        saveData()
        triggerHaptic(.warning)
    }
    
    func triggerHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard hapticEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }
    
    func triggerImpact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        guard hapticEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    // MARK: - Persistence
    private func saveData() {
        let data = GameData(
            hasCompletedOnboarding: hasCompletedOnboarding,
            levels: levels,
            badges: badges,
            statistics: statistics,
            soundEnabled: soundEnabled,
            hapticEnabled: hapticEnabled
        )
        
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
    }
    
    private func loadData() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let decoded = try? JSONDecoder().decode(GameData.self, from: data) {
            self.hasCompletedOnboarding = decoded.hasCompletedOnboarding
            self.levels = decoded.levels
            self.badges = decoded.badges
            self.statistics = decoded.statistics
            self.soundEnabled = decoded.soundEnabled
            self.hapticEnabled = decoded.hapticEnabled
        } else {
            // First launch
            self.levels = generateLevels()
            self.badges = Badge.allBadges
            self.statistics = GameStatistics()
        }
    }
}

// MARK: - Persistence Model
private struct GameData: Codable {
    let hasCompletedOnboarding: Bool
    let levels: [GameLevel]
    let badges: [Badge]
    let statistics: GameStatistics
    let soundEnabled: Bool
    let hapticEnabled: Bool
}

