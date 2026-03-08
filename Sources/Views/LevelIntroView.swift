import SwiftUI

struct LevelIntroView: View {
    @EnvironmentObject var gm: GameManager
    @State private var appeared = false

    private var config: LevelConfig { LevelConfig.make(level: gm.currentLevel) }

    var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    Spacer().frame(height: 48)

                    // Level badge
                    VStack(spacing: 10) {
                        Text(gm.currentLevel == 1 ? "🗺" : "🏆")
                            .font(.system(size: 60))
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : -20)
                            .animation(.spring(response: 0.5, dampingFraction: 0.75).delay(0.05), value: appeared)

                        Text(gm.currentLevel == 1 ? "Welcome, Explorer!" : "Level \(gm.currentLevel)")
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 10)
                            .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.12), value: appeared)

                        Text(gm.currentLevel == 1
                             ? "Dig under rocks to uncover hidden treasure"
                             : "The world gets harder — dig smarter, move faster")
                            .font(.system(size: 14))
                            .foregroundColor(MOTTheme.textSub)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .opacity(appeared ? 1 : 0)
                            .animation(.easeOut(duration: 0.4).delay(0.2), value: appeared)
                    }

                    // Goals card
                    VStack(spacing: 0) {
                        HStack {
                            Image(systemName: "flag.fill")
                                .foregroundColor(MOTTheme.gold)
                            Text("Level \(gm.currentLevel) Goals")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)

                        Divider().background(Color.white.opacity(0.08))

                        goalRow(emoji: "🥇", label: "Gold",   goal: config.goldGoal)
                        if config.silverGoal > 0 {
                            Divider().background(Color.white.opacity(0.06)).padding(.leading, 60)
                            goalRow(emoji: "🥈", label: "Silver", goal: config.silverGoal)
                        }
                        if config.bronzeGoal > 0 {
                            Divider().background(Color.white.opacity(0.06)).padding(.leading, 60)
                            goalRow(emoji: "🥉", label: "Bronze", goal: config.bronzeGoal)
                        }
                    }
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(MOTTheme.radius)
                    .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius)
                        .stroke(MOTTheme.gold.opacity(0.25), lineWidth: 1))
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.25), value: appeared)

                    // Difficulty info chips
                    HStack(spacing: 12) {
                        diffChip(icon: "person.fill.xmark", label: "\(config.predatorCount) Predators", color: MOTTheme.heartRed)
                        diffChip(icon: "square.fill",       label: "\(config.chestsPerLevel) Chests",   color: MOTTheme.gold)
                        diffChip(icon: "bolt.fill",         label: "Spd \(Int(config.predatorSpeed))",  color: Color(hex: "F97316"))
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.32), value: appeared)

                    // Tip
                    HStack(spacing: 10) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(MOTTheme.gold)
                            .font(.system(size: 14))
                        Text("Walk into 📦 treasure chests to collect Bronze, Silver, and Gold. Avoid rocks — they'll block your path!")
                            .font(.system(size: 13))
                            .foregroundColor(MOTTheme.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .background(MOTTheme.gold.opacity(0.08))
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(MOTTheme.gold.opacity(0.2), lineWidth: 1))
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.38), value: appeared)

                    // Start button
                    Button(action: { gm.startLevel() }) {
                        Text("Start Level \(gm.currentLevel)")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(MOTTheme.gold)
                            .cornerRadius(MOTTheme.radius)
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.44), value: appeared)

                    Spacer().frame(height: 40)
                }
        }
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "060010"), Color(hex: "0D0025"), Color(hex: "100010")],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                Circle()
                    .fill(MOTTheme.gold.opacity(0.06))
                    .frame(width: 500, height: 500)
                    .offset(y: -200)
                    .blur(radius: 80)
            }
            .ignoresSafeArea()
        )
        .onAppear { withAnimation { appeared = true } }
    }

    private func goalRow(emoji: String, label: String, goal: Int) -> some View {
        HStack(spacing: 16) {
            Text(emoji)
                .font(.system(size: 28))
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text("Accumulate this level")
                    .font(.system(size: 11))
                    .foregroundColor(MOTTheme.textSub)
            }
            Spacer()
            Text(formatGoal(goal))
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(MOTTheme.gold)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func diffChip(icon: String, label: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(color.opacity(0.12))
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(color.opacity(0.3), lineWidth: 1))
    }

    private func formatGoal(_ n: Int) -> String {
        if n >= 1_000_000 { return "\(n / 1_000_000)M" }
        if n >= 1_000     { return "\(n / 1_000)K" }
        return "\(n)"
    }
}
