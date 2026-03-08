import SwiftUI

struct GameOverView: View {
    @EnvironmentObject var gm:  GameManager
    @EnvironmentObject var skm: StoreKitManager

    @State private var timeRemaining: String = ""
    @State private var timer: Timer? = nil
    @State private var showStore = false
    @State private var pulse = false
    @State private var purchasing: String? = nil

    private var lockInfo: (icon: String, title: String, subtitle: String, color: Color) {
        switch gm.lockReason {
        case .starvation:
            return ("fork.knife.circle.fill",
                    "Starvation",
                    "Your avatar starved after 200 days without food. Come back tomorrow.",
                    .orange)
        case .weekause:
            return ("exclamationmark.triangle.fill",
                    "Weekause!",
                    "You've died 10 times — locked out for 1 week.",
                    Color(hex: "F97316"))
        case .monthBan:
            return ("xmark.octagon.fill",
                    "Month Ban",
                    "30 Weekauses accumulated — locked out for 1 month.",
                    MOTTheme.crimson)
        case .health:
            return ("heart.slash.fill",
                    "Game Over",
                    "Your health reached zero.",
                    MOTTheme.heartRed)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "0D0010"), Color(hex: "1A0030"), Color(hex: "300010")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            Circle()
                .fill(MOTTheme.crimson.opacity(0.08))
                .frame(width: 400, height: 400)
                .scaleEffect(pulse ? 1.1 : 0.9)
                .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: pulse)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    Spacer().frame(height: 20)

                    // Icon
                    ZStack {
                        Circle()
                            .fill(lockInfo.color.opacity(0.15))
                            .frame(width: 110, height: 110)
                        Image(systemName: lockInfo.icon)
                            .font(.system(size: 52))
                            .foregroundColor(lockInfo.color)
                    }

                    // Title + subtitle
                    VStack(spacing: 8) {
                        Text(lockInfo.title)
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text(lockInfo.subtitle)
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    // Penalty tracker
                    if gm.lockReason == .weekause || gm.lockReason == .health {
                        HStack(spacing: 24) {
                            penaltyChip(label: "Deaths",    value: "\(gm.deathCount)/10",    color: MOTTheme.heartRed)
                            penaltyChip(label: "Weekauses", value: "\(gm.weekauseCount)/30", color: Color(hex: "F97316"))
                        }
                    }

                    // Countdown
                    VStack(spacing: 12) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 28))
                            .foregroundColor(MOTTheme.gold)
                        if !timeRemaining.isEmpty {
                            VStack(spacing: 4) {
                                Text("Unlocks in").font(.system(size: 12)).foregroundColor(.gray)
                                Text(timeRemaining)
                                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                                    .foregroundColor(MOTTheme.gold)
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 24)
                            .background(Color.white.opacity(0.07))
                            .cornerRadius(14)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(Color(hex: "1A0030").opacity(0.8))
                    .cornerRadius(20)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(MOTTheme.gold.opacity(0.3), lineWidth: 1))
                    .padding(.horizontal, 24)

                    // Stats
                    HStack(spacing: 0) {
                        miniStat(icon: "🥇", value: gm.formatNum(gm.gold),   label: "Gold")
                        Divider().background(.white.opacity(0.2)).frame(height: 40)
                        miniStat(icon: "📦", value: "\(gm.chestCount)",       label: "Chests")
                        Divider().background(.white.opacity(0.2)).frame(height: 40)
                        miniStat(icon: "🔧", value: "\(gm.ownedTools.count)", label: "Tools")
                    }
                    .padding(.vertical, 14)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(16)
                    .padding(.horizontal, 24)

                    // ── Buy Lives ──
                    livesSection

                    // TESTING: instant restart
                    Button(action: { gm.restartGame() }) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.clockwise")
                            Text("Restart (Test)")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red.opacity(0.7))
                        .cornerRadius(MOTTheme.radius)
                    }
                    .padding(.horizontal, 24)

                    Button(action: { showStore = true }) {
                        HStack(spacing: 8) {
                            Text("🥇")
                            Text("Gold Store")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(MOTTheme.radius)
                    }
                    .padding(.horizontal, 24)

                    Spacer().frame(height: 40)
                }
            }
        }
        .onAppear {
            pulse = true
            updateCountdown()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                updateCountdown()
                gm.checkLock()
            }
        }
        .onDisappear { timer?.invalidate() }
        .sheet(isPresented: $showStore) { StoreView().environmentObject(gm) }
    }

    // MARK: - Lives Section

    private var livesSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .foregroundColor(MOTTheme.heartRed)
                Text("Restore Lives — Skip the Wait")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
            }
            Text("Buy hearts to restore your health and clear the lockout immediately.")
                .font(.system(size: 12))
                .foregroundColor(MOTTheme.textSub)
                .multilineTextAlignment(.center)

            HStack(spacing: 10) {
                ForEach(allLifePacks) { pack in
                    Button(action: { buyLife(pack) }) {
                        VStack(spacing: 6) {
                            if purchasing == pack.id {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                                    .scaleEffect(0.8)
                                    .frame(height: 24)
                            } else {
                                Text(lifeEmoji(pack.lives))
                                    .font(.system(size: 22))
                            }
                            Text(pack.label)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                            Text(pack.displayPrice)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(purchasing == pack.id ? .gray : .black)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(purchasing == pack.id ? Color.gray.opacity(0.3) : MOTTheme.heartRed)
                        .cornerRadius(12)
                    }
                    .disabled(purchasing != nil)
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(MOTTheme.heartRed.opacity(0.3), lineWidth: 1))
        .padding(.horizontal, 24)
    }

    // MARK: - Actions

    private func buyLife(_ pack: LifePack) {
        purchasing = pack.id
        guard let product = skm.products.first(where: { $0.id == pack.productID }) else {
            purchasing = nil
            #if DEBUG
            gm.purchaseLifePack(pack)
            #endif
            return
        }
        Task {
            let ok = (try? await skm.purchase(product)) ?? false
            await MainActor.run {
                purchasing = nil
                if ok { gm.purchaseLifePack(pack) }
            }
        }
    }

    private func updateCountdown() { timeRemaining = gm.lockTimeRemaining }

    private func lifeEmoji(_ lives: Int) -> String {
        if lives >= 20 { return "💖" }
        if lives >= 5  { return "❤️‍🔥" }
        return "❤️"
    }

    private func miniStat(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(icon).font(.system(size: 18))
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label).font(.system(size: 11)).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }

    private func penaltyChip(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(label).font(.system(size: 12)).foregroundColor(.gray)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(color.opacity(0.12))
        .cornerRadius(12)
    }
}
