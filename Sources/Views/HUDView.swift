import SwiftUI

struct HUDView: View {
    @EnvironmentObject var gm: GameManager
    @Binding var showStore: Bool

    private var config: LevelConfig { LevelConfig.make(level: gm.currentLevel) }

    var body: some View {
        VStack(spacing: 4) {
            // Row 1: Hearts  +  Level badge  +  Pause button
            HStack(spacing: 10) {
                heartBar
                Spacer()
                levelBadge
                pauseButton
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            // Row 2: All three awards side by side with level progress
            awardsRow
                .padding(.horizontal, 16)

            // Row 3: Feeding status + vanisher countdown
            HStack(spacing: 8) {
                feedingStatus
                Spacer()
                if gm.isVanished {
                    vanisherPill
                }
                if gm.isToolActive(.speedBoost) {
                    speedBoostPill
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Heart Bar
    private var heartBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 3) {
                ForEach(0..<max(gm.maxHealth, gm.health), id: \.self) { i in
                    Image(systemName: i < gm.health ? "heart.fill" : "heart")
                        .font(.system(size: 12))
                        .foregroundColor(i < gm.health ? MOTTheme.heartRed : .gray.opacity(0.5))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
        }
        .frame(maxWidth: 180)
        .background(MOTTheme.hudBg)
        .cornerRadius(MOTTheme.pill)
    }

    // MARK: - Pause Button
    private var pauseButton: some View {
        Button(action: { gm.isPaused.toggle() }) {
            HStack(spacing: 5) {
                Image(systemName: gm.isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 11))
                if gm.isPaused {
                    Text("PAUSED")
                        .font(.system(size: 10, weight: .black))
                }
            }
            .foregroundColor(gm.isPaused ? MOTTheme.gold : .white)
            .hudPill()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Level Badge
    private var levelBadge: some View {
        HStack(spacing: 5) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.gold)
            Text("Lv \(gm.currentLevel)")
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundColor(MOTTheme.gold)
        }
        .hudPill()
        .onTapGesture { showStore = true }
    }

    // MARK: - Awards Row (Gold / Silver / Bronze side by side)
    private var awardsRow: some View {
        HStack(spacing: 8) {
            awardPill(
                emoji: "🥇",
                earned: gm.levelGoldEarned,
                goal:   config.goldGoal,
                color:  MOTTheme.gold,
                total:  gm.gold
            )
            awardPill(
                emoji: "🥈",
                earned: config.silverGoal > 0 ? gm.levelSilverEarned : gm.silver,
                goal:   max(1, config.silverGoal),
                color:  Color(hex: "C0C0C0"),
                total:  gm.silver,
                dimmed: config.silverGoal == 0
            )
            awardPill(
                emoji: "🥉",
                earned: config.bronzeGoal > 0 ? gm.levelBronzeEarned : gm.bronze,
                goal:   max(1, config.bronzeGoal),
                color:  Color(hex: "CD7F32"),
                total:  gm.bronze,
                dimmed: config.bronzeGoal == 0
            )
        }
    }

    private func awardPill(
        emoji: String,
        earned: Int,
        goal: Int,
        color: Color,
        total: Int,
        dimmed: Bool = false
    ) -> some View {
        let progress = min(1.0, Double(earned) / Double(max(1, goal)))
        let met      = progress >= 1.0

        return HStack(spacing: 5) {
            Text(emoji).font(.system(size: 13))
            VStack(alignment: .leading, spacing: 2) {
                // Earned / goal  (or just balance when goal is 0)
                if goal > 1 {
                    Text("\(formatNum(earned))/\(formatNum(goal))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(met ? .green : (dimmed ? .gray.opacity(0.5) : color))
                } else {
                    Text(formatNum(total))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(dimmed ? .gray.opacity(0.5) : color)
                }
                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 3)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(met ? Color.green : (dimmed ? Color.gray.opacity(0.3) : color))
                            .frame(width: geo.size.width * CGFloat(dimmed ? 0 : progress), height: 3)
                    }
                }
                .frame(height: 3)
            }
            if met {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.green)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(MOTTheme.hudBg)
        .cornerRadius(MOTTheme.pill)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Feeding Status
    private var feedingStatus: some View {
        HStack(spacing: 6) {
            Text("🍽")
                .font(.system(size: 13))
            Text("\(min(gm.todayEatables, 20))/20")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(gm.todayEatables >= 20 ? .green : .white)
            Text("🥤")
                .font(.system(size: 13))
            Text("\(min(gm.todayDrinks, 2))/2")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(gm.todayDrinks >= 2 ? .green : .white)
            if gm.starvationDays > 0 {
                Text("⚠️\(gm.starvationDays)d")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.orange)
            }
        }
        .hudPill()
    }

    // MARK: - Vanisher Countdown
    private var vanisherPill: some View {
        let secs = max(0, Int(gm.vanisherActiveUntil.timeIntervalSinceNow))
        return HStack(spacing: 5) {
            Image(systemName: "eye.slash.fill")
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "34D399"))
            Text(String(format: "%d:%02d", secs / 60, secs % 60))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(Color(hex: "34D399"))
        }
        .hudPill()
    }

    // MARK: - Speed Boost Countdown
    private var speedBoostPill: some View {
        let secs = max(0, Int((gm.toolExpiryDates[ToolType.speedBoost.id] ?? .distantPast).timeIntervalSinceNow))
        return HStack(spacing: 5) {
            Image(systemName: "hare.fill")
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "FCD34D"))
            Text(String(format: "%d:%02d", secs / 60, secs % 60))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(Color(hex: "FCD34D"))
        }
        .hudPill()
    }

    private func formatNum(_ n: Int) -> String {
        if n >= 1_000_000 { return "\(n / 1_000_000)M" }
        if n >= 1_000     { return "\(n / 1_000)K" }
        return "\(n)"
    }
}
