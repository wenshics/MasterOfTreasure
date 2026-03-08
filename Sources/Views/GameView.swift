import SwiftUI
import SceneKit

// MARK: - Game View

struct GameView: View {
    @EnvironmentObject var gm:       GameManager
    @EnvironmentObject var skm:      StoreKitManager
    @EnvironmentObject var supabase: SupabaseManager
    @State private var previousDate  = Date()
    @State private var showShop      = false
    @State private var showStore     = false
    @State private var showAvatar    = false
    @State private var showFeeding   = false
    @State private var showHowToPlay = false
    @State private var showProfile   = false
    @State private var showMenu      = false

    @AppStorage("mot.loggedInUser") private var loggedInUser: String = ""

    var body: some View {
        ZStack {
            if gm.isGameOver || gm.isLocked {
                GameOverView()

            } else if gm.showLevelIntro {
                LevelIntroView()

            } else {
                // ── Running game ──
                TimelineView(.animation) { timeline in
                    Group {
                        if gm.cameraMode == .firstPerson {
                            SceneKitView()
                        } else {
                            TopDownGameView()
                        }
                    }
                    .ignoresSafeArea()
                    .onChange(of: timeline.date) { date in
                        let dt = date.timeIntervalSince(previousDate)
                        previousDate = date
                        gm.update(dt: min(dt, 0.05))
                    }
                }

                VStack {
                    HUDView(showStore: $showStore)
                    Spacer()
                    toastStack
                    HStack {
                        JoystickView(mode: .movement)
                        Spacer()
                        menuButton
                        Spacer()
                        if gm.cameraMode == .firstPerson {
                            JoystickView(mode: .turning)
                        } else {
                            // Third-person uses world-relative movement — no turn joystick needed
                            Color.clear.frame(width: 120, height: 120)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                }

                if gm.cameraMode == .firstPerson { predatorRadar }

                if gm.levelComplete { levelCompleteOverlay }

                if showMenu {
                    menuOverlay
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: showMenu)
        .sheet(isPresented: $showShop)      { ShopView().environmentObject(gm) }
        .sheet(isPresented: $showStore)     { StoreView().environmentObject(gm) }
        .sheet(isPresented: $showAvatar)    { AvatarCreatorView().environmentObject(gm) }
        .sheet(isPresented: $showFeeding)   { FeedingView().environmentObject(gm) }
        .sheet(isPresented: $showHowToPlay) { HowToPlayView() }
        .sheet(isPresented: $showProfile)   { ProfileView().environmentObject(gm).environmentObject(skm) }
    }

    // MARK: - Level Complete Overlay

    private var levelCompleteOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()

            VStack(spacing: 24) {
                Text("🏆")
                    .font(.system(size: 64))
                Text("Level \(gm.currentLevel) Complete!")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                // Collected summary
                let config = LevelConfig.make(level: gm.currentLevel)
                VStack(spacing: 12) {
                    Text("You collected this level:")
                        .font(.system(size: 13))
                        .foregroundColor(MOTTheme.textSub)

                    HStack(spacing: 20) {
                        completeStat(emoji: "🥇", label: "Gold",
                                     earned: gm.levelGoldEarned, goal: config.goldGoal)
                        if config.silverGoal > 0 {
                            completeStat(emoji: "🥈", label: "Silver",
                                         earned: gm.levelSilverEarned, goal: config.silverGoal)
                        }
                        if config.bronzeGoal > 0 {
                            completeStat(emoji: "🥉", label: "Bronze",
                                         earned: gm.levelBronzeEarned, goal: config.bronzeGoal)
                        }
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.07))
                .cornerRadius(16)
                .padding(.horizontal, 32)

                Button(action: {
                    gm.advanceToNextLevel()
                    // Sync to cloud after level advance
                    Task {
                        guard let userId = await supabase.fetchUserId() else { return }
                        let record = await MainActor.run { gm.toCloudRecord(userId: userId) }
                        await supabase.saveGameState(record)
                    }
                }) {
                    HStack(spacing: 10) {
                        Text("Next Level")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(MOTTheme.gold)
                    .cornerRadius(MOTTheme.radius)
                }
                .padding(.horizontal, 48)
            }
            .padding(32)
            .background(Color(hex: "1A1A2E"))
            .cornerRadius(28)
            .padding(.horizontal, 24)
            .shadow(color: .black.opacity(0.5), radius: 30)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: gm.levelComplete)
    }

    private func completeStat(emoji: String, label: String, earned: Int, goal: Int) -> some View {
        VStack(spacing: 4) {
            Text(emoji).font(.system(size: 26))
            Text(formatNum(earned))
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.textSub)
        }
    }

    private func formatNum(_ n: Int) -> String {
        if n >= 1_000_000 { return "\(n / 1_000_000)M" }
        if n >= 1_000     { return "\(n / 1_000)K" }
        return "\(n)"
    }

    // MARK: - Paused Badge (non-blocking, shown inside HUD)
    // No full-screen overlay — menu button stays accessible while paused.

    // MARK: - Menu Button

    private var menuButton: some View {
        Button(action: {
            gm.isPaused = true
            showMenu    = true
        }) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 22, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 54, height: 54)
                .background(MOTTheme.hudBg)
                .clipShape(Circle())
        }
    }

    // MARK: - Menu Overlay

    private var menuOverlay: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture {
                    showMenu    = false
                    gm.isPaused = false
                }

            VStack {
                Spacer()

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.white.opacity(0.25))
                        .frame(width: 36, height: 4)
                        .padding(.top, 12)

                    Text("Menu")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.vertical, 10)

                    Divider().background(Color.white.opacity(0.1)).padding(.horizontal, 16)

                    menuRow(icon: "play.fill",     label: "Resume",     color: MOTTheme.gold) {
                        showMenu = false; gm.isPaused = false
                    }
                    menuRow(icon: "pause.fill",    label: "Pause Game", color: Color(hex: "94A3B8")) {
                        showMenu = false
                        // game stays paused — pause overlay will appear
                    }
                    menuRow(icon: "cart.fill",     label: "Shop",       color: MOTTheme.gold) {
                        showMenu = false; gm.isPaused = false; showShop = true
                    }
                    menuRow(icon: "fork.knife",    label: "Feeding",    color: Color(hex: "34D399")) {
                        showMenu = false; gm.isPaused = false; showFeeding = true
                    }
                    menuRow(icon: "person.fill",   label: "Avatar",     color: Color(hex: "8B5CF6")) {
                        showMenu = false; gm.isPaused = false; showAvatar = true
                    }
                    menuRow(icon: "dollarsign.circle.fill", label: "Gold Store", color: Color(hex: "F59E0B")) {
                        showMenu = false; gm.isPaused = false; showStore = true
                    }
                    menuRow(icon: "questionmark.circle.fill", label: "How to Play", color: Color(hex: "60A5FA")) {
                        showMenu = false; gm.isPaused = false; showHowToPlay = true
                    }
                    menuRow(icon: "person.crop.circle", label: "Profile", color: Color(hex: "60A5FA")) {
                        showMenu = false; showProfile = true
                    }

                    Divider().background(Color.white.opacity(0.1)).padding(.horizontal, 16)

                    menuRow(icon: "rectangle.portrait.and.arrow.right",
                            label: "Log Out", color: Color(hex: "F87171")) {
                        showMenu = false
                        Task {
                            // Sync game state before signing out
                            if let userId = await supabase.fetchUserId() {
                                let record = await MainActor.run { gm.toCloudRecord(userId: userId) }
                                await supabase.saveGameState(record)
                            }
                            try? await supabase.signOut()
                            await MainActor.run { loggedInUser = "" }
                        }
                    }

                    Spacer().frame(height: 34)
                }
                .frame(maxWidth: .infinity)
                .background(Color(hex: "1A1A2E"))
                .cornerRadius(24)
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private func menuRow(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(color)
                    .frame(width: 28)
                Text(label)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.3))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Predator Radar
    private var predatorRadar: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radarR: CGFloat = 130
            let angle = gm.playerAngle

            ForEach(gm.predators) { predator in
                let dx = Double(predator.position.x - gm.player.position.x)
                let dy = Double(predator.position.y - gm.player.position.y)
                let dist = sqrt(dx * dx + dy * dy)

                let dotRight   =  dx * cos(angle) - dy * sin(angle)
                let dotForward = -dx * sin(angle) - dy * cos(angle)

                let len = sqrt(dotRight * dotRight + dotForward * dotForward)
                let nx = len > 0 ? dotRight   / len : 0
                let ny = len > 0 ? dotForward / len : 0

                let arrowX = center.x + CGFloat(nx) * radarR
                let arrowY = center.y - CGFloat(ny) * radarR

                let color: Color = dist < 200 ? .red : dist < 350 ? .orange : .yellow
                let opacity = dist < 350 ? 1.0 : 0.55
                let screenDeg = atan2(dotRight, dotForward) * 180 / .pi

                Image(systemName: "arrowtriangle.up.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(color)
                    .opacity(opacity)
                    .rotationEffect(.degrees(screenDeg))
                    .position(x: arrowX, y: arrowY)
                    .shadow(color: color.opacity(0.8), radius: 4)
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }

    // MARK: - Toasts
    private var toastStack: some View {
        VStack(spacing: 6) {
            ForEach(gm.toasts) { toast in
                Text(toast.text)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(toast.isPositive ? MOTTheme.gold.opacity(0.9) : MOTTheme.crimson.opacity(0.9))
                    .cornerRadius(20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4), value: gm.toasts.count)
        .padding(.bottom, 8)
    }
}

// MARK: - Top-Down 2D View

struct TopDownGameView: View {
    @EnvironmentObject var gm: GameManager

    var body: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let origin = gm.player.position

            ZStack {
                Color(hex: "2A6B18").ignoresSafeArea()

                Canvas { ctx, size in
                    let grid: CGFloat = 100
                    let ox = (origin.x).truncatingRemainder(dividingBy: grid)
                    let oy = (origin.y).truncatingRemainder(dividingBy: grid)
                    var x = center.x - ox
                    while x < size.width + grid { defer { x += grid }
                        var p = Path(); p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height))
                        ctx.stroke(p, with: .color(.white.opacity(0.06)), lineWidth: 1)
                    }
                    var y = center.y - oy
                    while y < size.height + grid { defer { y += grid }
                        var p = Path(); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(p, with: .color(.white.opacity(0.06)), lineWidth: 1)
                    }
                }
                .ignoresSafeArea()

                // Map border
                let tl = sp(CGPoint(x: 0, y: 0), origin: origin, center: center)
                Rectangle()
                    .stroke(Color.white.opacity(0.25), lineWidth: 4)
                    .frame(width: gm.mapSize.width, height: gm.mapSize.height)
                    .position(x: tl.x + gm.mapSize.width / 2, y: tl.y + gm.mapSize.height / 2)

                // Obstacles — gray rocks
                ForEach(gm.obstacles) { obs in
                    ZStack {
                        Circle()
                            .fill(Color(hex: "6B7280").opacity(0.95))
                            .frame(width: obs.size, height: obs.size)
                        Circle()
                            .fill(Color(hex: "9CA3AF").opacity(0.35))
                            .frame(width: obs.size * 0.5, height: obs.size * 0.5)
                            .offset(x: -obs.size * 0.1, y: -obs.size * 0.12)
                    }
                    .position(sp(obs.position, origin: origin, center: center))
                }

                // Treasure chests
                ForEach(gm.chests) { chest in
                    ZStack {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(hex: "92400E"))
                            .frame(width: chest.size, height: chest.size * 0.75)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: "FCD34D").opacity(0.6))
                            .frame(width: chest.size * 0.6, height: 3)
                        Text("📦")
                            .font(.system(size: chest.size * 0.55))
                    }
                    .position(sp(chest.position, origin: origin, center: center))
                }

                // Food
                ForEach(gm.foodItems) { food in
                    Text(food.type.emoji)
                        .font(.system(size: 24))
                        .position(sp(food.position, origin: origin, center: center))
                }

                // Bombs
                ForEach(gm.bombs) { bomb in
                    Text("💣")
                        .font(.system(size: 22))
                        .position(sp(bomb.position, origin: origin, center: center))
                }

                // Predators
                ForEach(gm.predators) { predator in
                    ZStack {
                        Circle()
                            .fill(MOTTheme.predatorRed)
                            .frame(width: 32, height: 32)
                        Text("👹").font(.system(size: 16))
                    }
                    .position(sp(predator.position, origin: origin, center: center))
                }

                // Player — avatar visual (always centered)
                ZStack {
                    // Body (shirt/torso color)
                    Circle()
                        .fill(Color(hex: gm.player.avatar.bodyColor))
                        .frame(width: 34, height: 34)
                        .shadow(color: .black.opacity(0.35), radius: 3, x: 1, y: 2)

                    // Head (skin tone)
                    Circle()
                        .fill(Color(hex: gm.player.avatar.skinTone))
                        .frame(width: 17, height: 17)

                    // Hair (shown as a cap arc above the head)
                    if gm.player.avatar.hairStyle != .bald {
                        Capsule()
                            .fill(Color(hex: gm.player.avatar.hairColor))
                            .frame(width: 15, height: 9)
                            .offset(y: -5)
                    }

                    // Accessory emoji
                    if gm.player.avatar.accessory != .none {
                        Text(gm.player.avatar.accessory.emoji)
                            .font(.system(size: 11))
                            .offset(y: -3)
                    }

                    // Forward direction indicator
                    Image(systemName: "arrowtriangle.up.fill")
                        .font(.system(size: 8, weight: .black))
                        .foregroundColor(.white.opacity(0.85))
                        .offset(y: -21)
                }
                .rotationEffect(.degrees(-gm.playerAngle * 180 / .pi))
                .position(center)
            }
        }
    }

    private func sp(_ world: CGPoint, origin: CGPoint, center: CGPoint) -> CGPoint {
        CGPoint(x: center.x + world.x - origin.x,
                y: center.y + world.y - origin.y)
    }
}

// MARK: - SceneKit UIViewRepresentable

struct SceneKitView: UIViewRepresentable {
    @EnvironmentObject var gm: GameManager

    func makeCoordinator() -> SceneCoordinator { SceneCoordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene                  = context.coordinator.scene
        view.pointOfView            = context.coordinator.cameraNode
        view.backgroundColor        = UIColor(red: 0.48, green: 0.75, blue: 0.95, alpha: 1)
        view.allowsCameraControl    = false
        view.rendersContinuously    = true
        view.antialiasingMode       = .multisampling4X
        // Allow joystick overlays to receive touches — SCNView renders on its own thread
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.syncScene(gm: gm)
    }
}

// MARK: - Scene Coordinator

class SceneCoordinator: NSObject {

    let scene      = SCNScene()
    let cameraNode = SCNNode()
    let playerNode = SCNNode()

    private var foodNodes:     [String: SCNNode] = [:]
    private var bombNodes:     [String: SCNNode] = [:]
    private var predatorNodes: [String: SCNNode] = [:]
    private var obstacleNodes: [String: SCNNode] = [:]
    private var chestNodes:    [String: SCNNode] = [:]
    private var emojiCache:    [String: UIImage]  = [:]

    private let scale: Float = 1.0 / 100.0

    override init() {
        super.init()
        buildStaticScene()
    }

    // MARK: - Static Scene

    private func buildStaticScene() {
        setupCamera()
        setupLighting()
        setupFloor()
        setupSky()
        setupTrees()
        setupPlayerNode()
    }

    private func setupCamera() {
        let cam = SCNCamera()
        cam.fieldOfView = 75
        cam.zNear = 0.1
        cam.zFar  = 280
        cameraNode.camera   = cam
        cameraNode.position = SCNVector3(12, 1.8, 12)
        scene.rootNode.addChildNode(cameraNode)
    }

    private func setupLighting() {
        let ambNode = SCNNode()
        let amb     = SCNLight()
        amb.type    = .ambient
        amb.color   = UIColor(white: 0.45, alpha: 1)
        ambNode.light = amb
        scene.rootNode.addChildNode(ambNode)

        let sunNode      = SCNNode()
        let sun          = SCNLight()
        sun.type         = .directional
        sun.color        = UIColor(red: 1, green: 0.95, blue: 0.85, alpha: 1)
        sun.intensity    = 1000
        sunNode.light       = sun
        sunNode.eulerAngles = SCNVector3(-Float.pi / 3, Float.pi / 6, 0)
        scene.rootNode.addChildNode(sunNode)
    }

    private func setupFloor() {
        let geo = SCNFloor()
        geo.reflectivity = 0
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 0.20, green: 0.48, blue: 0.14, alpha: 1)
        geo.materials = [mat]
        scene.rootNode.addChildNode(SCNNode(geometry: geo))
    }

    private func setupSky() {
        scene.background.contents = UIColor(red: 0.48, green: 0.75, blue: 0.95, alpha: 1)
    }

    private func setupTrees() {
        for i in 0..<60 {
            let wx = Float((i * 463 + 80) % 2400)
            let wz = Float((i * 379 + 60) % 2400)
            let tree = makeTree(seed: i)
            tree.position = SCNVector3(wx * scale, 0, wz * scale)
            scene.rootNode.addChildNode(tree)
        }
    }

    private func makeTree(seed i: Int) -> SCNNode {
        let root     = SCNNode()
        let trunkH   = Float(1.0 + Float(i % 5) * 0.25)
        let foliageR = CGFloat(0.70 + CGFloat(i % 4) * 0.15)

        let trunkGeo = SCNCylinder(radius: 0.10 + CGFloat(i % 3) * 0.02, height: CGFloat(trunkH))
        let trunkMat = SCNMaterial()
        trunkMat.diffuse.contents = UIColor(red: 0.40, green: 0.27, blue: 0.12, alpha: 1)
        trunkGeo.materials = [trunkMat]
        let trunk = SCNNode(geometry: trunkGeo)
        trunk.position = SCNVector3(0, trunkH / 2, 0)

        let foliageGeo = SCNSphere(radius: foliageR)
        let foliageMat = SCNMaterial()
        let greens: [UIColor] = [
            UIColor(red: 0.11, green: 0.38, blue: 0.07, alpha: 1),
            UIColor(red: 0.16, green: 0.46, blue: 0.09, alpha: 1),
            UIColor(red: 0.08, green: 0.30, blue: 0.06, alpha: 1)
        ]
        foliageMat.diffuse.contents = greens[i % 3]
        foliageGeo.materials = [foliageMat]
        let foliage = SCNNode(geometry: foliageGeo)
        foliage.position = SCNVector3(0, trunkH + Float(foliageR) * 0.65, 0)

        root.addChildNode(trunk)
        root.addChildNode(foliage)
        return root
    }

    // MARK: - Per-Frame Sync

    func syncScene(gm: GameManager) {
        syncCamera(gm: gm)
        syncEntities(nodes: &foodNodes,     entities: gm.foodItems,  make: makeFoodNode)
        syncEntities(nodes: &bombNodes,     entities: gm.bombs,      make: makeBombNode)
        syncEntities(nodes: &predatorNodes, entities: gm.predators,  make: makePredatorNode)
        syncEntities(nodes: &obstacleNodes, entities: gm.obstacles,  make: makeObstacleNode)
        syncEntities(nodes: &chestNodes,    entities: gm.chests,     make: makeChestNode)
    }

    private func syncCamera(gm: GameManager) {
        let px = Float(gm.player.position.x) * scale
        let pz = Float(gm.player.position.y) * scale
        let a  = Float(gm.playerAngle)

        switch gm.cameraMode {
        case .firstPerson:
            cameraNode.position    = SCNVector3(px, 1.8, pz)
            cameraNode.eulerAngles = SCNVector3(0, a, 0)
            playerNode.isHidden    = true

        case .thirdPerson:
            let dist: Float = 4.0
            let height: Float = 3.2
            cameraNode.position    = SCNVector3(px + sin(a) * dist, height, pz + cos(a) * dist)
            cameraNode.eulerAngles = SCNVector3(-0.52, a, 0)
            playerNode.isHidden    = false
            playerNode.position    = SCNVector3(px, 0, pz)
            playerNode.eulerAngles = SCNVector3(0, a + .pi, 0)
        }
    }

    private func syncEntities<E: SceneEntity>(
        nodes: inout [String: SCNNode],
        entities: [E],
        make: (E) -> SCNNode
    ) {
        let currentIDs = Set(entities.map { $0.id.uuidString })

        for key in nodes.keys.filter({ !currentIDs.contains($0) }) {
            nodes[key]?.removeFromParentNode()
            nodes.removeValue(forKey: key)
        }

        for entity in entities {
            let key = entity.id.uuidString
            let sx  = Float(entity.position.x) * scale
            let sz  = Float(entity.position.y) * scale
            if let node = nodes[key] {
                node.position = SCNVector3(sx, 0, sz)
            } else {
                let node = make(entity)
                node.position = SCNVector3(sx, 0, sz)
                scene.rootNode.addChildNode(node)
                nodes[key] = node
            }
        }
    }

    // MARK: - Player Node

    private func setupPlayerNode() {
        let bodyGeo = SCNCapsule(capRadius: 0.20, height: 0.70)
        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents = UIColor(red: 0.31, green: 0.27, blue: 0.90, alpha: 1)
        bodyGeo.materials = [bodyMat]
        let body = SCNNode(geometry: bodyGeo)
        body.position = SCNVector3(0, 0.55, 0)

        let headGeo = SCNSphere(radius: 0.23)
        let headMat = SCNMaterial()
        headMat.diffuse.contents = UIColor(red: 0.96, green: 0.78, blue: 0.26, alpha: 1)
        headGeo.materials = [headMat]
        let head = SCNNode(geometry: headGeo)
        head.position = SCNVector3(0, 1.13, 0)

        for side: Float in [-0.10, 0.10] {
            let eyeGeo = SCNSphere(radius: 0.05)
            let eyeMat = SCNMaterial()
            eyeMat.diffuse.contents = UIColor(white: 0.1, alpha: 1)
            eyeMat.lightingModel    = .constant
            eyeGeo.materials = [eyeMat]
            let eye = SCNNode(geometry: eyeGeo)
            eye.position = SCNVector3(side, 1.17, -0.18)
            playerNode.addChildNode(eye)
        }

        playerNode.addChildNode(body)
        playerNode.addChildNode(head)
        playerNode.isHidden = true
        scene.rootNode.addChildNode(playerNode)
    }

    // MARK: - Node Factories

    private func makeFoodNode(_ food: FoodItem) -> SCNNode {
        let parent = SCNNode()
        let geo = SCNPlane(width: 0.65, height: 0.65)
        let mat = SCNMaterial()
        mat.diffuse.contents = cachedEmojiImage(food.type.emoji)
        mat.isDoubleSided    = true
        mat.lightingModel    = .constant
        geo.materials = [mat]
        let plane = SCNNode(geometry: geo)
        plane.position    = SCNVector3(0, 0.55, 0)
        plane.constraints = [SCNBillboardConstraint()]
        let floatUp   = SCNAction.moveBy(x: 0, y: 0.18, z: 0, duration: 1.2)
        let floatDown = SCNAction.moveBy(x: 0, y: -0.18, z: 0, duration: 1.2)
        floatUp.timingMode   = .easeInEaseOut
        floatDown.timingMode = .easeInEaseOut
        plane.runAction(SCNAction.repeatForever(SCNAction.sequence([floatUp, floatDown])))
        parent.addChildNode(plane)
        return parent
    }

    private func makeBombNode(_ bomb: Bomb) -> SCNNode {
        let parent = SCNNode()
        let visual = SCNNode()
        let sphereGeo = SCNSphere(radius: 0.18)
        let sphereMat = SCNMaterial()
        sphereMat.diffuse.contents  = UIColor(white: 0.12, alpha: 1)
        sphereMat.specular.contents = UIColor(white: 0.6, alpha: 1)
        sphereMat.shininess = 80
        sphereGeo.materials = [sphereMat]
        let sphere = SCNNode(geometry: sphereGeo)
        sphere.position = SCNVector3(0, 0.20, 0)
        let fuseGeo = SCNCylinder(radius: 0.02, height: 0.15)
        let fuseMat = SCNMaterial()
        fuseMat.diffuse.contents = UIColor(red: 1, green: 0.85, blue: 0.0, alpha: 1)
        fuseMat.lightingModel    = .constant
        fuseGeo.materials = [fuseMat]
        let fuse = SCNNode(geometry: fuseGeo)
        fuse.position    = SCNVector3(0.06, 0.38, 0)
        fuse.eulerAngles = SCNVector3(0, 0, 0.4)
        visual.addChildNode(sphere)
        visual.addChildNode(fuse)
        let pulseOut = SCNAction.scale(to: 1.18, duration: 0.60)
        let pulseIn  = SCNAction.scale(to: 0.85, duration: 0.60)
        pulseOut.timingMode = .easeInEaseOut
        pulseIn.timingMode  = .easeInEaseOut
        visual.runAction(SCNAction.repeatForever(SCNAction.sequence([pulseOut, pulseIn])))
        parent.addChildNode(visual)
        return parent
    }

    private func makePredatorNode(_ predator: Predator) -> SCNNode {
        let parent = SCNNode()
        let bodyGeo = SCNCapsule(capRadius: 0.20, height: 0.70)
        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents = UIColor(red: 0.72, green: 0.09, blue: 0.09, alpha: 1)
        bodyGeo.materials = [bodyMat]
        let body = SCNNode(geometry: bodyGeo)
        body.position = SCNVector3(0, 0.55, 0)
        let headGeo = SCNSphere(radius: 0.23)
        let headMat = SCNMaterial()
        headMat.diffuse.contents = UIColor(red: 0.88, green: 0.14, blue: 0.14, alpha: 1)
        headGeo.materials = [headMat]
        let head = SCNNode(geometry: headGeo)
        head.position = SCNVector3(0, 1.13, 0)
        for side: Float in [-0.10, 0.10] {
            let eyeGeo = SCNSphere(radius: 0.056)
            let eyeMat = SCNMaterial()
            eyeMat.diffuse.contents = UIColor(red: 1, green: 0.85, blue: 0.0, alpha: 1)
            eyeMat.lightingModel    = .constant
            eyeGeo.materials = [eyeMat]
            let eye = SCNNode(geometry: eyeGeo)
            eye.position = SCNVector3(side, 1.17, 0.18)
            parent.addChildNode(eye)
        }
        parent.addChildNode(body)
        parent.addChildNode(head)
        return parent
    }

    private func makeObstacleNode(_ obs: Obstacle) -> SCNNode {
        let parent = SCNNode()
        let s = Float(obs.size) * scale

        // Main rock
        let geo = SCNBox(width: CGFloat(s * 2.0), height: CGFloat(s * 1.4),
                         length: CGFloat(s * 1.8), chamferRadius: CGFloat(s * 0.35))
        let mat = SCNMaterial()
        mat.diffuse.contents  = UIColor(red: 0.46, green: 0.43, blue: 0.39, alpha: 1)
        mat.specular.contents = UIColor(white: 0.15, alpha: 1)
        mat.shininess = 10
        geo.materials = [mat]
        let box = SCNNode(geometry: geo)
        box.position = SCNVector3(0, s * 0.7, 0)
        parent.addChildNode(box)

        // Accent boulder
        let geo2 = SCNSphere(radius: CGFloat(s * 0.55))
        let mat2 = SCNMaterial()
        mat2.diffuse.contents = UIColor(red: 0.54, green: 0.50, blue: 0.46, alpha: 1)
        geo2.materials = [mat2]
        let sphere = SCNNode(geometry: geo2)
        sphere.position = SCNVector3(s * 0.25, s * 1.35, s * 0.1)
        parent.addChildNode(sphere)

        return parent
    }

    private func makeChestNode(_ chest: TreasureChest) -> SCNNode {
        let parent = SCNNode()
        let s = Float(chest.size) * scale

        // Chest body
        let bodyGeo = SCNBox(width: CGFloat(s * 1.8), height: CGFloat(s * 1.2),
                             length: CGFloat(s * 1.4), chamferRadius: CGFloat(s * 0.1))
        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents  = UIColor(red: 0.57, green: 0.25, blue: 0.05, alpha: 1)
        bodyMat.specular.contents = UIColor(white: 0.2, alpha: 1)
        bodyGeo.materials = [bodyMat]
        let body = SCNNode(geometry: bodyGeo)
        body.position = SCNVector3(0, s * 0.6, 0)
        parent.addChildNode(body)

        // Gold latch
        let latchGeo = SCNBox(width: CGFloat(s * 0.35), height: CGFloat(s * 0.25),
                              length: CGFloat(s * 0.12), chamferRadius: 0)
        let latchMat = SCNMaterial()
        latchMat.diffuse.contents  = UIColor(red: 1.0, green: 0.75, blue: 0.0, alpha: 1)
        latchMat.lightingModel     = .constant
        latchGeo.materials = [latchMat]
        let latch = SCNNode(geometry: latchGeo)
        latch.position = SCNVector3(0, s * 0.6, -(s * 0.72))
        parent.addChildNode(latch)

        // Glow
        let glowGeo = SCNSphere(radius: CGFloat(s * 0.22))
        let glowMat = SCNMaterial()
        glowMat.diffuse.contents  = UIColor(red: 1.0, green: 0.85, blue: 0.0, alpha: 1.0)
        glowMat.emission.contents = UIColor(red: 1.0, green: 0.65, blue: 0.0, alpha: 0.9)
        glowMat.lightingModel     = .constant
        glowGeo.materials = [glowMat]
        let glow = SCNNode(geometry: glowGeo)
        glow.position = SCNVector3(0, s * 1.5, 0)
        let up   = SCNAction.scale(to: 1.4, duration: 0.65)
        let down = SCNAction.scale(to: 0.6, duration: 0.65)
        up.timingMode   = .easeInEaseOut
        down.timingMode = .easeInEaseOut
        glow.runAction(SCNAction.repeatForever(SCNAction.sequence([up, down])))
        parent.addChildNode(glow)

        return parent
    }

    // MARK: - Emoji Image Cache

    private func cachedEmojiImage(_ emoji: String) -> UIImage {
        if let img = emojiCache[emoji] { return img }
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128))
        let img = renderer.image { _ in
            let font  = UIFont.systemFont(ofSize: 88)
            let attrs: [NSAttributedString.Key: Any] = [.font: font]
            let str   = emoji as NSString
            let sz    = str.size(withAttributes: attrs)
            str.draw(at: CGPoint(x: (128 - sz.width) / 2, y: (128 - sz.height) / 2),
                     withAttributes: attrs)
        }
        emojiCache[emoji] = img
        return img
    }
}
