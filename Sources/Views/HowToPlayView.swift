import SwiftUI

struct HowToPlayView: View {
    @Environment(\.dismiss) private var dismiss

    /// When set, the view shows as an onboarding step with a "Let's Play!" CTA calling this closure.
    var onComplete: (() -> Void)? = nil

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero
                    VStack(spacing: 10) {
                        Text("🗺️").font(.system(size: 64))
                        Text("How to Play")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text("Master of Treasure")
                            .font(.system(size: 14))
                            .foregroundColor(MOTTheme.textSub)
                    }
                    .padding(.top, 8)

                    ruleSection(emoji: "🕹", title: "Movement",
                        rules: ["Use the joystick at the bottom-left to move your avatar around the 2400×2400 top-down world map."])

                    ruleSection(emoji: "📦", title: "Treasure Chests",
                        rules: [
                            "Walk into a chest to open it and collect Bronze 🥉, Silver 🥈, and Gold 🥇.",
                            "⚠️ RISK: If a chest's value in any denomination exceeds your current balance, you lose 1 ❤️.",
                            "Some chests are hidden — only visible when you have the Metal Detector active.",
                            "A new chest spawns every time you open one.",
                            "Spend 1,000 🥇 in the Shop to add an extra chest to the map."])

                    ruleSection(emoji: "📈", title: "Levels",
                        rules: [
                            "Each level has a Gold accumulation goal — reach it to advance.",
                            "Higher levels add more predators, faster enemies, and more chests.",
                            "You can start from any level you've previously reached via the Level Select screen."])

                    ruleSection(emoji: "🍽", title: "Feeding Your Avatar",
                        rules: [
                            "Your avatar needs 2 drinks and 20 eatables every day to survive.",
                            "Walk over food items on the map to collect them instantly.",
                            "Drinks: 🍊 Orange and 🥕 Carrot Soup.",
                            "Eatables: 🥦 Broccoli, 🍅 Tomato, 🍟 Fries, 🍗 Chicken, 🍚 Rice, 🍎 Apple.",
                            "Miss feeding for 200 consecutive days → avatar dies → 1 day lockout."])

                    ruleSection(emoji: "💣", title: "Bombs",
                        rules: ["Stepping on a bomb 💣 costs –5 ❤️. Watch your step!"])

                    ruleSection(emoji: "🌲", title: "Trees",
                        rules: ["Trees are solid obstacles — you cannot walk through them. Plan your route around them."])

                    ruleSection(emoji: "👹", title: "Predators",
                        rules: [
                            "Predators roam the map — their count and speed increase with each level.",
                            "When within range, they chase you. Each hit costs –1 ❤️.",
                            "Use the Vanisher tool to turn invisible to predators for 5 minutes."])

                    ruleSection(emoji: "❤️", title: "Health & Penalties",
                        rules: [
                            "You start with 10 hearts. Reach 0 → locked out until the next day.",
                            "10 total deaths → Weekause (locked 1 week).",
                            "30 Weekauses → Month Ban (locked 1 month).",
                            "Buy Life Packs to restore hearts instantly and clear any lockout.",
                            "Purchased lives stack on top of your current hearts — no cap!"])

                    ruleSection(emoji: "💰", title: "Currency",
                        rules: [
                            "100 Bronze 🥉 = 1 Silver 🥈",
                            "100 Silver 🥈 = 1 Gold 🥇",
                            "You start with 1,000 Bronze, 1,000 Silver, and 1,000 Gold.",
                            "Spend Gold in the Shop to buy tools or extra chests."])

                    ruleSection(emoji: "🔧", title: "Tools (\(ToolType.cost) 🥇 · 5 min each)",
                        rules: [
                            "All tools are active for 5 minutes. You can extend any active tool for another 5 minutes from the Shop.",
                            "Metal Detector – reveals hidden chests that are otherwise invisible on the map.",
                            "Telescope – tap the 🔭 button to open a minimap showing all chest locations across the full world.",
                            "Magnifying Glass – walk close to a chest to preview its exact Gold/Silver/Bronze value before opening.",
                            "Vanisher – become invisible to predators for 5 minutes.",
                            "Magnet – automatically pulls nearby food and chests toward you (does not affect bombs or predators).",
                            "Speed Boost 🐇 – move 2× faster for 5 minutes. Great for escaping predators or covering the map quickly."])

                    // CTA button
                    Button(action: { onComplete != nil ? onComplete!() : dismiss() }) {
                        Text(onComplete != nil ? "Got It — Let's Play!" : "OK — Let's Play!")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(MOTTheme.gold)
                            .cornerRadius(MOTTheme.radius)
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 32)
                }
                .padding(16)
            }
            .frame(maxWidth: .infinity)
            .background(Color(hex: "0D0F1A").ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }

    private func ruleSection(emoji: String, title: String, rules: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(emoji).font(.system(size: 22))
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 7) {
                ForEach(rules, id: \.self) { rule in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•").foregroundColor(MOTTheme.gold).font(.system(size: 14))
                        Text(rule)
                            .font(.system(size: 14))
                            .foregroundColor(MOTTheme.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }
}
