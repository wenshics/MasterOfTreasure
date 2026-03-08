import SwiftUI
import Foundation

// MARK: - Avatar
struct Avatar: Codable {
    var skinTone: String  = "F5C842"
    var bodyColor: String = "4F46E5"
    var hairColor: String = "1E293B"
    var hairStyle: HairStyle       = .short
    var accessory: AvatarAccessory = .none
    var name: String = "Explorer"

    enum HairStyle: String, CaseIterable, Codable {
        case short, long, curly, bald
        var label: String { rawValue.capitalized }
    }
    enum AvatarAccessory: String, CaseIterable, Codable {
        case none, hat, glasses, crown
        var label: String { rawValue.capitalized }
        var emoji: String {
            switch self { case .none: return "—"; case .hat: return "🎩"
                         case .glasses: return "🕶"; case .crown: return "👑" }
        }
    }
}

// MARK: - Player
struct Player {
    var position: CGPoint = CGPoint(x: 1000, y: 1000)
    var speed: CGFloat    = 130
    var size:  CGFloat    = 32
    var avatar: Avatar    = Avatar()
}

// MARK: - Predator
class Predator: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
    let size:  CGFloat = 28
    let speed: CGFloat
    /// While Date() < fleeUntil the predator runs away from the player instead of chasing.
    var fleeUntil: Date = Date()

    init(position: CGPoint, speed: CGFloat = 75) {
        self.position = position
        self.speed    = speed
        let angle = Double.random(in: 0 ..< 2 * .pi)
        self.velocity = CGVector(dx: cos(angle), dy: sin(angle))
    }

    func update(dt: Double, playerPos: CGPoint, mapSize: CGSize) {
        let dx   = playerPos.x - position.x
        let dy   = playerPos.y - position.y
        let dist = sqrt(dx * dx + dy * dy)

        let fleeing = Date() < fleeUntil

        if fleeing && dist > 0 {
            velocity = CGVector(dx: velocity.dx * 0.80 + (-dx / dist) * 0.20,
                                dy: velocity.dy * 0.80 + (-dy / dist) * 0.20)
        } else if !fleeing && dist < 350 && dist > 0 {
            velocity = CGVector(dx: velocity.dx * 0.85 + (dx / dist) * 0.15,
                                dy: velocity.dy * 0.85 + (dy / dist) * 0.15)
        } else {
            velocity = CGVector(dx: velocity.dx + CGFloat.random(in: -0.08...0.08),
                                dy: velocity.dy + CGFloat.random(in: -0.08...0.08))
        }

        let mag = sqrt(velocity.dx * velocity.dx + velocity.dy * velocity.dy)
        if mag > 0 { velocity = CGVector(dx: velocity.dx / mag, dy: velocity.dy / mag) }

        position.x += velocity.dx * speed * CGFloat(dt)
        position.y += velocity.dy * speed * CGFloat(dt)
        position.x = max(size / 2, min(mapSize.width  - size / 2, position.x))
        position.y = max(size / 2, min(mapSize.height - size / 2, position.y))
    }
}

// MARK: - Obstacle (navigation blocker only — no loot)
struct Obstacle: Identifiable {
    let id       = UUID()
    var position: CGPoint
    let size:    CGFloat = 52
}

// MARK: - Treasure Chest
struct TreasureChest: Identifiable {
    let id       = UUID()
    var position: CGPoint
    let size:    CGFloat = 34
    var isOpen:  Bool    = false

    let bronze: Int
    let silver: Int
    let gold:   Int

    init(position: CGPoint, level: Int = 1) {
        self.position = position
        let mult      = max(1, level)
        self.bronze   = Int.random(in: 0...(400  * mult))
        self.silver   = Int.random(in: 0...(160  * mult))
        self.gold     = Int.random(in: (10 * mult)...(110 * mult))
    }
}

// MARK: - Level Config
struct LevelConfig {
    let level:          Int
    let goldGoal:       Int
    let silverGoal:     Int
    let bronzeGoal:     Int
    let predatorCount:  Int
    let predatorSpeed:  CGFloat
    let chestsPerLevel: Int   // how many obstacles hold hidden chests
    let bombCount:      Int

    static func make(level: Int) -> LevelConfig {
        LevelConfig(
            level:          level,
            goldGoal:       level * 360,
            silverGoal:     max(0, (level - 1) * 500),
            bronzeGoal:     max(0, (level - 2) * 1_200),
            predatorCount:  min(4 + level, 14),
            predatorSpeed:  min(75 + CGFloat(level - 1) * 8, 140),
            chestsPerLevel: max(4, 12 - level / 2),
            bombCount:      min(6 + level / 2, 14)
        )
    }
}

// MARK: - Food
enum FoodType: String, CaseIterable {
    case broccoli, tomato, fries, chicken, rice, orange, apple, carrotSoup

    var emoji: String {
        switch self {
        case .broccoli:   return "🥦"
        case .tomato:     return "🍅"
        case .fries:      return "🍟"
        case .chicken:    return "🍗"
        case .rice:       return "🍚"
        case .orange:     return "🍊"
        case .apple:      return "🍎"
        case .carrotSoup: return "🥕"
        }
    }

    /// Orange and Carrot Soup count as drinks; all others are eatables
    var isDrink: Bool { self == .orange || self == .carrotSoup }

    /// Fruits and vegetables restore +1 heart when collected
    var isHealthy: Bool {
        switch self {
        case .broccoli, .tomato, .orange, .apple, .carrotSoup: return true
        case .fries, .chicken, .rice:                          return false
        }
    }

    var label: String {
        self == .carrotSoup ? "Carrot Soup" : rawValue.capitalized
    }
}

struct FoodItem: Identifiable {
    let id       = UUID()
    var position: CGPoint
    let type:    FoodType
    let size:    CGFloat = 30
}

// MARK: - Bomb
struct Bomb: Identifiable {
    let id       = UUID()
    var position: CGPoint
    let size:    CGFloat = 26
}

// MARK: - Tool
enum ToolType: String, CaseIterable, Identifiable, Codable {
    case metalDetector   = "Metal Detector"
    case telescope       = "Telescope"
    case magnifyingGlass = "Magnifying Glass"
    case vanisher        = "Vanisher"
    case magnet          = "Magnet"
    case xray            = "X-Ray"

    var id: String { rawValue }
    static let cost: Int = 500   // Gold

    var icon: String {
        switch self {
        case .metalDetector:   return "antenna.radiowaves.left.and.right"
        case .telescope:       return "binoculars.fill"
        case .magnifyingGlass: return "magnifyingglass"
        case .vanisher:        return "eye.slash.fill"
        case .magnet:          return "scope"
        case .xray:            return "waveform.path.ecg"
        }
    }
    var description: String {
        switch self {
        case .metalDetector:   return "Detects hidden chests nearby"
        case .telescope:       return "See chests from far away"
        case .magnifyingGlass: return "Preview chest before opening"
        case .vanisher:        return "Become invisible to predators"
        case .magnet:          return "Auto-attract nearby loot"
        case .xray:            return "See chest contents before opening"
        }
    }
}

// MARK: - Gold Packs (IAP)
struct CoinPack: Identifiable {
    let id:           String
    let productID:    String
    let gold:         Int
    let price:        Double
    let displayPrice: String
    let isBestValue:  Bool

    var formattedGold: String {
        if gold >= 1_000_000 { return "\(gold / 1_000_000)M" }
        if gold >= 1_000     { return "\(gold / 1_000)K" }
        return "\(gold)"
    }
}

let allCoinPacks: [CoinPack] = [
    CoinPack(id: "g1", productID: "com.mot.gold.1k",   gold: 1_000,  price: 0.99,  displayPrice: "$0.99",  isBestValue: false),
    CoinPack(id: "g2", productID: "com.mot.gold.5k",   gold: 5_000,  price: 2.99,  displayPrice: "$2.99",  isBestValue: false),
    CoinPack(id: "g3", productID: "com.mot.gold.20k",  gold: 20_000, price: 9.99,  displayPrice: "$9.99",  isBestValue: false),
    CoinPack(id: "g4", productID: "com.mot.gold.50k",  gold: 50_000, price: 19.99, displayPrice: "$19.99", isBestValue: false),
    CoinPack(id: "g5", productID: "com.mot.gold.150k", gold: 150_000,price: 49.99, displayPrice: "$49.99", isBestValue: true),
]

// MARK: - Life Packs (IAP — skip lockout)
struct LifePack: Identifiable {
    let id:           String
    let productID:    String
    let lives:        Int
    let price:        Double
    let displayPrice: String

    var label: String { lives == 1 ? "1 Life" : "\(lives) Lives" }
}

let allLifePacks: [LifePack] = [
    LifePack(id: "lp1", productID: "com.mot.lives.1",  lives: 1,  price: 0.99, displayPrice: "$0.99"),
    LifePack(id: "lp2", productID: "com.mot.lives.5",  lives: 5,  price: 2.99, displayPrice: "$2.99"),
    LifePack(id: "lp3", productID: "com.mot.lives.20", lives: 20, price: 9.99, displayPrice: "$9.99"),
]

// MARK: - Toast Message
struct ToastMessage: Identifiable {
    let id   = UUID()
    let text: String
    let isPositive: Bool
}

// MARK: - Lock Reason
enum LockReason: String, Codable {
    case health     = "health"
    case starvation = "starvation"
    case weekause   = "weekause"
    case monthBan   = "monthBan"
}

// MARK: - Subscription Tiers
struct SubscriptionTier: Identifiable {
    let id:           String
    let productID:    String
    let period:       String
    let displayPrice: String
    let perDayPrice:  String
    let isBestValue:  Bool
}

let allSubscriptionTiers: [SubscriptionTier] = [
    SubscriptionTier(id: "monthly", productID: "com.mot.sub.monthly",
                     period: "Monthly", displayPrice: "$6.99",  perDayPrice: "$0.23 / day", isBestValue: false),
    SubscriptionTier(id: "annual",  productID: "com.mot.sub.annual",
                     period: "Annual",  displayPrice: "$39.99", perDayPrice: "$0.11 / day", isBestValue: true),
]

// MARK: - Camera Mode
enum CameraMode: String, Codable {
    case firstPerson = "firstPerson"
    case thirdPerson = "thirdPerson"
}

// MARK: - SceneEntity Protocol (3D renderer sync)
protocol SceneEntity: Identifiable where ID == UUID {
    var position: CGPoint { get }
}
extension FoodItem:     SceneEntity {}
extension Bomb:         SceneEntity {}
extension Predator:     SceneEntity {}
extension Obstacle:     SceneEntity {}
extension TreasureChest: SceneEntity {}
