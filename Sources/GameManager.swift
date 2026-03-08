import Foundation
import SwiftUI
import Combine

// MARK: - Cloud sync record (mirrors game_states table)

struct GameStateRecord: Codable {
    var userId:            String
    var bronze:            Int
    var silver:            Int
    var gold:              Int
    var health:            Int
    var starvationDays:    Int
    var todayDrinks:       Int
    var todayEatables:     Int
    var deathCount:        Int
    var weekauseCount:     Int
    var currentLevel:      Int
    var levelGoldEarned:   Int
    var levelSilverEarned: Int
    var levelBronzeEarned: Int
    var ownedTools:        [String]
    var lockUntil:         Date?
    var lockReason:        String?
    var vanisherUntil:     Date?
    var feedingCheckDate:  Date
    var cameraMode:        String
    var updatedAt:         Date

    enum CodingKeys: String, CodingKey {
        case userId            = "user_id"
        case bronze, silver, gold, health
        case starvationDays    = "starvation_days"
        case todayDrinks       = "today_drinks"
        case todayEatables     = "today_eatables"
        case deathCount        = "death_count"
        case weekauseCount     = "weekause_count"
        case currentLevel      = "current_level"
        case levelGoldEarned   = "level_gold_earned"
        case levelSilverEarned = "level_silver_earned"
        case levelBronzeEarned = "level_bronze_earned"
        case ownedTools        = "owned_tools"
        case lockUntil         = "lock_until"
        case lockReason        = "lock_reason"
        case vanisherUntil     = "vanisher_until"
        case feedingCheckDate  = "feeding_check_date"
        case cameraMode        = "camera_mode"
        case updatedAt         = "updated_at"
    }
}

// MARK: - GameManager

class GameManager: ObservableObject {

    // MARK: - Published State
    @Published var player:     Player        = Player()
    @Published var predators:  [Predator]    = []
    @Published var obstacles:  [Obstacle]    = []
    @Published var chests:     [TreasureChest] = []
    @Published var foodItems:  [FoodItem]    = []
    @Published var bombs:      [Bomb]        = []

    // Currency (Bronze / Silver / Gold)
    @Published var bronze: Int = 0
    @Published var silver: Int = 0
    @Published var gold:   Int = 0

    // Health & state
    @Published var health:      Int  = 10
    @Published var ownedTools:  Set<String> = []
    @Published var isGameOver:  Bool = false
    @Published var isLocked:    Bool = false
    @Published var isPaused:    Bool = false
    @Published var lockUntil:   Date? = nil
    @Published var lockReason:  LockReason = .health
    @Published var toasts:      [ToastMessage] = []

    // Feeding
    @Published var todayDrinks:    Int = 0
    @Published var todayEatables:  Int = 0
    @Published var starvationDays: Int = 0

    // Progressive penalty
    @Published var deathCount:    Int = 0
    @Published var weekauseCount: Int = 0

    // Tools — all time-limited (5 min per purchase)
    @Published var toolExpiryDates: [String: Date] = [:]
    // Vanisher legacy alias (kept for predator-check compatibility)
    var vanisherActiveUntil: Date {
        get { toolExpiryDates[ToolType.vanisher.id] ?? .distantPast }
        set { toolExpiryDates[ToolType.vanisher.id] = newValue }
    }

    // Level system
    @Published var currentLevel:      Int  = 1
    @Published var maxLevel:          Int  = 1   // highest level ever reached
    @Published var levelGoldEarned:   Int  = 0
    @Published var levelSilverEarned: Int  = 0
    @Published var levelBronzeEarned: Int  = 0
    @Published var showLevelIntro:    Bool = true
    @Published var levelComplete:     Bool = false

    // Tool UI
    @Published var showTelescopeMap: Bool = false

    // MARK: - Input
    var joystickVector: CGVector = .zero

    // MARK: - Directional State
    @Published var playerAngle: Double = 0.0

    // MARK: - Constants
    let mapSize   = CGSize(width: 2400, height: 2400)
    let maxHealth = 10
    let chestCost = 1000   // Gold cost to buy an extra chest-obstacle
    let foodCount = 16

    // MARK: - Internals
    private var predatorCooldowns: [UUID: Date] = [:]
    private var bombCooldowns:     [UUID: Date] = [:]
    private let hitCooldown: TimeInterval = 1.5
    private var feedingCheckDate: Date = Date()

    // MARK: - Persistence Keys
    private enum Key {
        static let bronze            = "mot.bronze"
        static let silver            = "mot.silver"
        static let gold              = "mot.gold"
        static let health            = "mot.health"
        static let lock              = "mot.lockUntil"
        static let lockReason        = "mot.lockReason"
        static let tools             = "mot.tools"
        static let avatar            = "mot.avatar"
        static let starvation        = "mot.starvationDays"
        static let feedDate          = "mot.feedingCheckDate"
        static let todayDrinks       = "mot.todayDrinks"
        static let todayEatables     = "mot.todayEatables"
        static let deathCount        = "mot.deathCount"
        static let weekauseCount     = "mot.weekauseCount"
        static let currentLevel      = "mot.currentLevel"
        static let maxLevel          = "mot.maxLevel"
        static let levelGoldEarned   = "mot.levelGoldEarned"
        static let levelSilverEarned = "mot.levelSilverEarned"
        static let levelBronzeEarned = "mot.levelBronzeEarned"
        static let vanisherUntil     = "mot.vanisherUntil"
    }

    // MARK: - Init
    init() {
        loadState()
        checkLock()
        if !isLocked { spawnInitialContent() }
    }

    // MARK: - Game Loop
    func update(dt: Double) {
        guard !isLocked, !isGameOver, !isPaused, !showLevelIntro, !levelComplete,
              dt > 0, dt < 0.1 else { return }
        checkFeedingDay()
        movePlayer(dt: dt)
        updatePredators(dt: dt)
        applyMagnet(dt: dt)
        checkChestCollisions()
        checkPredatorCollisions()
        checkFoodCollisions()
        checkBombCollisions()
    }

    private func movePlayer(dt: Double) {
        let speedMult = isToolActive(.speedBoost) ? 2.0 : 1.0
        let speed = Double(player.speed) * speedMult
        let dx: Double
        let dy: Double

        // World-relative movement — joystick directly maps to map axes.
        // Avatar auto-faces the direction of movement.
        let jdx = Double(joystickVector.dx)
        let jdy = Double(joystickVector.dy)
        if abs(jdx) > 0.05 || abs(jdy) > 0.05 {
            playerAngle = atan2(-jdx, -jdy)
        }
        dx = jdx * speed * dt
        dy = jdy * speed * dt

        var newX = max(player.size / 2, min(mapSize.width  - player.size / 2, player.position.x + CGFloat(dx)))
        var newY = max(player.size / 2, min(mapSize.height - player.size / 2, player.position.y + CGFloat(dy)))

        // Obstacle collision: slide along surfaces
        let pr = player.size / 2
        for obs in obstacles {
            let cr = pr + obs.size / 2
            if dist(CGPoint(x: newX, y: newY), obs.position) < cr {
                if dist(CGPoint(x: newX, y: player.position.y), obs.position) >= cr {
                    newY = player.position.y
                } else if dist(CGPoint(x: player.position.x, y: newY), obs.position) >= cr {
                    newX = player.position.x
                } else {
                    newX = player.position.x
                    newY = player.position.y
                }
            }
        }

        player.position.x = newX
        player.position.y = newY
    }

    private func updatePredators(dt: Double) {
        objectWillChange.send()
        predators.forEach { $0.update(dt: dt, playerPos: player.position, mapSize: mapSize) }
    }

    // MARK: - Magnet
    private func applyMagnet(dt: Double) {
        guard isToolActive(.magnet) else { return }
        let range: CGFloat   = 220
        let speed: CGFloat   = 180
        let hasMetal = isToolActive(.metalDetector)

        for i in foodItems.indices {
            let d = dist(player.position, foodItems[i].position)
            guard d > 1 && d < range else { continue }
            let dx = player.position.x - foodItems[i].position.x
            let dy = player.position.y - foodItems[i].position.y
            foodItems[i].position.x += CGFloat(dt) * speed * dx / d
            foodItems[i].position.y += CGFloat(dt) * speed * dy / d
        }

        for i in chests.indices {
            if chests[i].isHidden && !hasMetal { continue }
            let d = dist(player.position, chests[i].position)
            guard d > 1 && d < range else { continue }
            let dx = player.position.x - chests[i].position.x
            let dy = player.position.y - chests[i].position.y
            chests[i].position.x += CGFloat(dt) * speed * dx / d
            chests[i].position.y += CGFloat(dt) * speed * dy / d
        }
    }

    // MARK: - Chest Collisions
    private func checkChestCollisions() {
        let hasMetal = isToolActive(.metalDetector)
        for i in chests.indices {
            guard !chests[i].isOpen else { continue }
            if chests[i].isHidden && !hasMetal { continue }
            if dist(player.position, chests[i].position) < player.size / 2 + chests[i].size / 2 {
                openChest(at: i)
                return
            }
        }
    }

    private func openChest(at index: Int) {
        let chest = chests[index]

        let risky = chest.bronze > bronze || chest.silver > silver || chest.gold > gold
        if risky { takeDamage(1, msg: "⚠️ Risky chest — balance exceeded! –1 ❤️") }

        bronze += chest.bronze
        silver += chest.silver
        gold   += chest.gold

        levelBronzeEarned += chest.bronze
        levelSilverEarned += chest.silver
        levelGoldEarned   += chest.gold

        var parts: [String] = []
        if chest.bronze > 0 { parts.append("+\(formatNum(chest.bronze))B") }
        if chest.silver > 0 { parts.append("+\(formatNum(chest.silver))S") }
        if chest.gold   > 0 { parts.append("+\(formatNum(chest.gold))G") }
        toast((parts.isEmpty ? "Empty chest!" : parts.joined(separator: " ")) + " 📦", positive: !risky)

        chests.remove(at: index)
        saveState()
        checkLevelCompletion()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.spawnChest()
        }
    }

    // MARK: - Food Collisions
    private func checkFoodCollisions() {
        for i in foodItems.indices {
            if dist(player.position, foodItems[i].position) < (player.size / 2 + foodItems[i].size / 2) {
                collectFood(at: i)
                return
            }
        }
    }

    private func collectFood(at index: Int) {
        let food = foodItems[index]
        if food.type.isDrink {
            todayDrinks += 1
            let healed = food.type.isHealthy && health < maxHealth
            if healed { health = min(maxHealth, health + 1) }
            let healStr = healed ? " +1 ❤️" : ""
            toast("🥤 Drank \(food.type.label)!\(healStr) (\(min(todayDrinks, 2))/2 drinks today)", positive: true)
        } else {
            todayEatables += 1
            let healed = food.type.isHealthy && health < maxHealth
            if healed { health = min(maxHealth, health + 1) }
            let healStr = healed ? " +1 ❤️" : ""
            toast("🍽 Ate \(food.type.label)!\(healStr) (\(min(todayEatables, 20))/20 eatables today)", positive: true)
        }
        foodItems.remove(at: index)
        saveState()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.spawnFood() }
    }

    // MARK: - Bomb Collisions
    private func checkBombCollisions() {
        let now = Date()
        for i in bombs.indices {
            if dist(player.position, bombs[i].position) < (player.size / 2 + bombs[i].size / 2) {
                let bid = bombs[i].id
                if let cd = bombCooldowns[bid], now < cd { continue }
                bombCooldowns[bid] = now.addingTimeInterval(2.0)
                triggerBomb(at: i)
                return
            }
        }
    }

    private func triggerBomb(at index: Int) {
        takeDamage(5, msg: "💥 Bomb! –5 ❤️")
        let bombID = bombs[index].id
        bombs.remove(at: index)
        bombCooldowns.removeValue(forKey: bombID)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self.spawnBomb() }
    }

    // MARK: - Predator Collisions
    private func checkPredatorCollisions() {
        guard !isVanished else { return }
        let now = Date()
        for predator in predators {
            if dist(player.position, predator.position) < (player.size / 2 + predator.size / 2) {
                if let cd = predatorCooldowns[predator.id], now < cd { continue }
                predatorCooldowns[predator.id] = now.addingTimeInterval(hitCooldown)
                takeDamage(1, msg: "-1 ❤️  Predator hit!")

                predator.fleeUntil = now.addingTimeInterval(4.0)

                let d = dist(player.position, predator.position)
                if d > 0 {
                    let nx = (predator.position.x - player.position.x) / d
                    let ny = (predator.position.y - player.position.y) / d
                    predator.position.x = player.position.x + nx * 300
                    predator.position.y = player.position.y + ny * 300
                }
            }
        }
    }

    // MARK: - Health
    private func takeDamage(_ amount: Int, msg: String) {
        health = max(0, health - amount)
        toast(msg, positive: false)
        saveState()
        if health <= 0 { triggerGameOver(reason: .health) }
    }

    func triggerGameOver(reason: LockReason) {
        isGameOver  = true
        deathCount += 1

        var lockedReason = reason
        var lockDuration: TimeInterval

        if deathCount >= 10 {
            weekauseCount += 1
            deathCount     = 0
            lockedReason   = .weekause

            if weekauseCount >= 30 {
                weekauseCount = 0
                lockedReason  = .monthBan
                lockDuration  = 30 * 24 * 3600
            } else {
                lockDuration  = 7 * 24 * 3600
            }
        } else {
            let tomorrow = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
            lockDuration = tomorrow.timeIntervalSinceNow
        }

        lockReason = lockedReason
        isLocked   = true
        lockUntil  = Date().addingTimeInterval(lockDuration)
        UserDefaults.standard.set(lockUntil,           forKey: Key.lock)
        UserDefaults.standard.set(lockReason.rawValue, forKey: Key.lockReason)
        saveState()
    }

    // MARK: - Level System

    private func checkLevelCompletion() {
        let config = LevelConfig.make(level: currentLevel)
        if levelGoldEarned   >= config.goldGoal   &&
           levelSilverEarned >= config.silverGoal &&
           levelBronzeEarned >= config.bronzeGoal {
            levelComplete = true
            isPaused      = true
            saveState()
        }
    }

    func startLevel() {
        showLevelIntro = false
        isPaused       = false
    }

    func advanceToNextLevel() {
        currentLevel      += 1
        maxLevel           = max(maxLevel, currentLevel)
        levelGoldEarned    = 0
        levelSilverEarned  = 0
        levelBronzeEarned  = 0
        levelComplete      = false
        showLevelIntro     = true
        isPaused           = false
        saveState()
        respawnForLevel()
    }

    func startFromLevel(_ level: Int) {
        currentLevel      = max(1, min(level, maxLevel))
        levelGoldEarned   = 0
        levelSilverEarned = 0
        levelBronzeEarned = 0
        levelComplete     = false
        showLevelIntro    = true
        isPaused          = false
        saveState()
        respawnForLevel()
    }

    private func respawnForLevel() {
        predators.removeAll()
        obstacles.removeAll()
        chests.removeAll()
        foodItems.removeAll()
        bombs.removeAll()

        let config = LevelConfig.make(level: currentLevel)
        player.position = CGPoint(x: mapSize.width / 2, y: mapSize.height / 2)

        for _ in 0..<config.predatorCount {
            predators.append(Predator(position: randomPos(avoid: player.position, minDist: 350),
                                      speed: config.predatorSpeed))
        }
        for _ in 0..<foodCount { spawnFood() }
        for _ in 0..<config.bombCount { spawnBomb() }
        spawnObstacleSet(config: config)
    }

    // MARK: - Feeding Day Check
    private func checkFeedingDay() {
        guard !Calendar.current.isDateInToday(feedingCheckDate) else { return }
        let metDrink    = todayDrinks   >= 2
        let metEatables = todayEatables >= 20
        if metDrink && metEatables {
            starvationDays = 0
        } else {
            starvationDays += 1
            toast("⚠️ Avatar not fed yesterday! (\(starvationDays)/200 days)", positive: false)
            if starvationDays >= 200 { triggerGameOver(reason: .starvation) }
        }
        todayDrinks      = 0
        todayEatables    = 0
        feedingCheckDate = Date()
        saveState()
    }

    // MARK: - Shop
    func buyTool(_ tool: ToolType) -> Bool {
        guard gold >= ToolType.cost else { return false }
        gold -= ToolType.cost
        // Extend existing time if still active, otherwise start fresh
        let base = (toolExpiryDates[tool.id] ?? .distantPast) > Date()
                    ? toolExpiryDates[tool.id]! : Date()
        toolExpiryDates[tool.id] = base.addingTimeInterval(5 * 60)
        ownedTools.insert(tool.id)
        toast("\(tool.rawValue) active for 5 min! 🔧", positive: true)
        saveState()
        return true
    }

    func isToolActive(_ tool: ToolType) -> Bool {
        Date() < (toolExpiryDates[tool.id] ?? .distantPast)
    }

    func toolTimeRemaining(_ tool: ToolType) -> String? {
        guard let expiry = toolExpiryDates[tool.id], expiry > Date() else { return nil }
        let secs = Int(expiry.timeIntervalSinceNow)
        return String(format: "%d:%02d", secs / 60, secs % 60)
    }

    func buyChest() -> Bool {
        guard gold >= chestCost else { return false }
        gold -= chestCost
        spawnChest()
        toast("New treasure chest on the map! 📦", positive: true)
        saveState()
        return true
    }

    func purchaseCoinPack(_ pack: CoinPack) {
        gold += pack.gold
        toast("+\(pack.formattedGold) Gold added! 🪙", positive: true)
        saveState()
    }

    // TESTING ONLY — instant restart
    func restartGame() {
        health             = maxHealth
        deathCount         = 0
        weekauseCount      = 0
        currentLevel       = 1
        levelGoldEarned    = 0
        levelSilverEarned  = 0
        levelBronzeEarned  = 0
        showLevelIntro     = true
        levelComplete      = false
        isLocked           = false
        isGameOver         = false
        isPaused           = false
        lockUntil          = nil
        UserDefaults.standard.removeObject(forKey: Key.lock)
        UserDefaults.standard.removeObject(forKey: Key.lockReason)
        UserDefaults.standard.set(0, forKey: Key.deathCount)
        UserDefaults.standard.set(0, forKey: Key.weekauseCount)
        predators.removeAll()
        obstacles.removeAll()
        chests.removeAll()
        foodItems.removeAll()
        bombs.removeAll()
        spawnInitialContent()
        toast("Restarted!", positive: true)
        saveState()
    }

    func purchaseLifePack(_ pack: LifePack) {
        health = health + pack.lives
        isLocked   = false
        isGameOver = false
        lockUntil  = nil
        UserDefaults.standard.removeObject(forKey: Key.lock)
        UserDefaults.standard.removeObject(forKey: Key.lockReason)
        if predators.isEmpty {
            predators.removeAll()
            obstacles.removeAll()
            chests.removeAll()
            foodItems.removeAll()
            bombs.removeAll()
            spawnInitialContent()
        }
        toast("+\(pack.lives) ❤️ added — lock cleared!", positive: true)
        saveState()
    }

    // MARK: - Spawning

    private func spawnInitialContent() {
        let config = LevelConfig.make(level: currentLevel)
        player.position = CGPoint(x: mapSize.width / 2, y: mapSize.height / 2)

        for _ in 0..<config.predatorCount {
            predators.append(Predator(position: randomPos(avoid: player.position, minDist: 350),
                                      speed: config.predatorSpeed))
        }
        for _ in 0..<foodCount        { spawnFood() }
        for _ in 0..<config.bombCount { spawnBomb() }
        spawnObstacleSet(config: config)
    }

    private func spawnObstacleSet(config: LevelConfig) {
        for _ in 0..<20 { spawnObstacle() }
        for _ in 0..<config.chestsPerLevel { spawnChest(level: currentLevel) }
    }

    func spawnObstacle() {
        obstacles.append(Obstacle(position: randomPos(avoid: player.position, minDist: 200)))
    }

    func spawnChest(level: Int? = nil, forceHidden: Bool? = nil) {
        let hidden = forceHidden ?? (Int.random(in: 0..<3) == 0)  // ~33% hidden
        chests.append(TreasureChest(position: randomPos(avoid: player.position, minDist: 150),
                                    level: level ?? currentLevel,
                                    isHidden: hidden))
    }

    func spawnFood() {
        let type = FoodType.allCases.randomElement() ?? .apple
        foodItems.append(FoodItem(position: randomPos(avoid: player.position, minDist: 120), type: type))
    }

    func spawnBomb() {
        bombs.append(Bomb(position: randomPos(avoid: player.position, minDist: 200)))
    }

    // MARK: - Lock
    func checkLock() {
        if let d = UserDefaults.standard.object(forKey: Key.lock) as? Date {
            if Date() < d {
                isLocked   = true
                isGameOver = true
                lockUntil  = d
                if let raw = UserDefaults.standard.string(forKey: Key.lockReason),
                   let lr  = LockReason(rawValue: raw) { lockReason = lr }
            } else {
                isLocked   = false
                isGameOver = false
                health     = maxHealth
                UserDefaults.standard.removeObject(forKey: Key.lock)
                UserDefaults.standard.removeObject(forKey: Key.lockReason)
                saveState()
            }
        }
    }

    var lockTimeRemaining: String {
        guard let u = lockUntil else { return "" }
        let s   = max(0, Int(u.timeIntervalSinceNow))
        let d   = s / 86_400
        let h   = (s % 86_400) / 3600
        let m   = (s % 3600) / 60
        let sec = s % 60
        if d > 0 { return String(format: "%dd %02d:%02d:%02d", d, h, m, sec) }
        return String(format: "%02d:%02d:%02d", h, m, sec)
    }

    // MARK: - Computed
    var chestCount: Int { chests.filter { !$0.isOpen }.count }
    var isVanished: Bool { Date() < vanisherActiveUntil }
    var playerTotalInBronze: Int { bronze + silver * 100 + gold * 10_000 }
    var dailyFeedingMet: Bool { todayDrinks >= 2 && todayEatables >= 20 }

    func formatNum(_ n: Int) -> String {
        if n >= 1_000_000_000 { return "\(n / 1_000_000_000)B" }
        if n >= 1_000_000     { return "\(n / 1_000_000)M" }
        if n >= 1_000         { return "\(n / 1_000)K" }
        return "\(n)"
    }

    // MARK: - Toast
    func toast(_ text: String, positive: Bool) {
        let t = ToastMessage(text: text, isPositive: positive)
        toasts.append(t)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            self.toasts.removeAll { $0.id == t.id }
        }
    }

    // MARK: - Persistence
    private func saveState() {
        UserDefaults.standard.set(bronze,           forKey: Key.bronze)
        UserDefaults.standard.set(silver,           forKey: Key.silver)
        UserDefaults.standard.set(gold,             forKey: Key.gold)
        UserDefaults.standard.set(health,           forKey: Key.health)
        UserDefaults.standard.set(starvationDays,   forKey: Key.starvation)
        UserDefaults.standard.set(todayDrinks,      forKey: Key.todayDrinks)
        UserDefaults.standard.set(todayEatables,    forKey: Key.todayEatables)
        UserDefaults.standard.set(feedingCheckDate, forKey: Key.feedDate)
        UserDefaults.standard.set(deathCount,       forKey: Key.deathCount)
        UserDefaults.standard.set(weekauseCount,    forKey: Key.weekauseCount)
        UserDefaults.standard.set(currentLevel,     forKey: Key.currentLevel)
        UserDefaults.standard.set(maxLevel,         forKey: Key.maxLevel)
        UserDefaults.standard.set(levelGoldEarned,  forKey: Key.levelGoldEarned)
        UserDefaults.standard.set(levelSilverEarned,forKey: Key.levelSilverEarned)
        UserDefaults.standard.set(levelBronzeEarned,forKey: Key.levelBronzeEarned)
        UserDefaults.standard.set(lockReason.rawValue,  forKey: Key.lockReason)
        UserDefaults.standard.set(Array(ownedTools),    forKey: Key.tools)
        UserDefaults.standard.set(vanisherActiveUntil,  forKey: Key.vanisherUntil)
        if let d = try? JSONEncoder().encode(player.avatar) { UserDefaults.standard.set(d, forKey: Key.avatar) }
        if let lu = lockUntil { UserDefaults.standard.set(lu, forKey: Key.lock) }
    }

    private func loadState() {
        let b = UserDefaults.standard.integer(forKey: Key.bronze)
        let s = UserDefaults.standard.integer(forKey: Key.silver)
        let g = UserDefaults.standard.integer(forKey: Key.gold)

        let isFirst = UserDefaults.standard.object(forKey: Key.health) == nil &&
                      b == 0 && s == 0 && g == 0
        if isFirst {
            bronze = 1_000; silver = 1_000; gold = 1_000
        } else {
            bronze = b; silver = s; gold = g
        }

        let h  = UserDefaults.standard.integer(forKey: Key.health)
        health = h > 0 ? h : maxHealth

        starvationDays = UserDefaults.standard.integer(forKey: Key.starvation)
        todayDrinks    = UserDefaults.standard.integer(forKey: Key.todayDrinks)
        todayEatables  = UserDefaults.standard.integer(forKey: Key.todayEatables)
        deathCount     = UserDefaults.standard.integer(forKey: Key.deathCount)
        weekauseCount  = UserDefaults.standard.integer(forKey: Key.weekauseCount)

        let savedLevel = UserDefaults.standard.integer(forKey: Key.currentLevel)
        currentLevel   = savedLevel > 0 ? savedLevel : 1

        let savedMax = UserDefaults.standard.integer(forKey: Key.maxLevel)
        maxLevel     = max(savedMax > 0 ? savedMax : 1, currentLevel)

        levelGoldEarned   = UserDefaults.standard.integer(forKey: Key.levelGoldEarned)
        levelSilverEarned = UserDefaults.standard.integer(forKey: Key.levelSilverEarned)
        levelBronzeEarned = UserDefaults.standard.integer(forKey: Key.levelBronzeEarned)

        if let d = UserDefaults.standard.object(forKey: Key.feedDate) as? Date {
            feedingCheckDate = d
        }
        if let arr = UserDefaults.standard.array(forKey: Key.tools) as? [String] {
            ownedTools = Set(arr)
        }
        if let d = UserDefaults.standard.object(forKey: Key.vanisherUntil) as? Date {
            vanisherActiveUntil = d
        }
        if let d = UserDefaults.standard.data(forKey: Key.avatar),
           let a = try? JSONDecoder().decode(Avatar.self, from: d) {
            player.avatar = a
        }
        if let raw = UserDefaults.standard.string(forKey: Key.lockReason),
           let lr  = LockReason(rawValue: raw) {
            lockReason = lr
        }
    }

    // MARK: - Cloud Sync

    func toCloudRecord(userId: String) -> GameStateRecord {
        GameStateRecord(
            userId:            userId,
            bronze:            bronze,
            silver:            silver,
            gold:              gold,
            health:            health,
            starvationDays:    starvationDays,
            todayDrinks:       todayDrinks,
            todayEatables:     todayEatables,
            deathCount:        deathCount,
            weekauseCount:     weekauseCount,
            currentLevel:      currentLevel,
            levelGoldEarned:   levelGoldEarned,
            levelSilverEarned: levelSilverEarned,
            levelBronzeEarned: levelBronzeEarned,
            ownedTools:        Array(ownedTools),
            lockUntil:         lockUntil,
            lockReason:        lockUntil != nil ? lockReason.rawValue : nil,
            vanisherUntil:     vanisherActiveUntil > .distantPast ? vanisherActiveUntil : nil,
            feedingCheckDate:  feedingCheckDate,
            cameraMode:        CameraMode.thirdPerson.rawValue,
            updatedAt:         Date()
        )
    }

    func apply(cloudRecord r: GameStateRecord) {
        bronze            = r.bronze
        silver            = r.silver
        gold              = r.gold
        health            = max(1, r.health)
        starvationDays    = r.starvationDays
        todayDrinks       = r.todayDrinks
        todayEatables     = r.todayEatables
        deathCount        = r.deathCount
        weekauseCount     = r.weekauseCount
        currentLevel      = max(1, r.currentLevel)
        maxLevel          = max(maxLevel, currentLevel)
        levelGoldEarned   = r.levelGoldEarned
        levelSilverEarned = r.levelSilverEarned
        levelBronzeEarned = r.levelBronzeEarned
        ownedTools        = Set(r.ownedTools)
        lockUntil         = r.lockUntil
        if let raw = r.lockReason, let lr = LockReason(rawValue: raw) { lockReason = lr }
        vanisherActiveUntil = r.vanisherUntil ?? .distantPast
        feedingCheckDate    = r.feedingCheckDate
        saveState()
        checkLock()
    }

    // MARK: - Helpers
    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2))
    }

    private func randomPos(avoid center: CGPoint, minDist: CGFloat) -> CGPoint {
        var p: CGPoint
        repeat {
            p = CGPoint(x: CGFloat.random(in: 100...(mapSize.width  - 100)),
                        y: CGFloat.random(in: 100...(mapSize.height - 100)))
        } while dist(p, center) < minDist
        return p
    }
}
