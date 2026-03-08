import SwiftUI

struct HowToPlayView: View {
    @Environment(\.dismiss) private var dismiss

    /// When set, the view shows as an onboarding step with a "Let's Play!" CTA calling this closure.
    var onComplete: (() -> Void)? = nil
    /// When set, shows a camera-mode tip banner near the top.
    var cameraMode: CameraMode? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "0D0F1A").ignoresSafeArea()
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

                        // Camera mode tip (shown only during onboarding)
                        if let mode = cameraMode {
                            cameraModeBanner(mode)
                        }

                        ruleSection(emoji: "🕹", title: "Movement",
                            rules: ["Use the joystick (bottom-left) to move your avatar around the 2400×2400 world."])

                        ruleSection(emoji: "📦", title: "Treasure Chests",
                            rules: [
                                "Walk into a chest to open it and collect Bronze 🟫, Silver ⬜ and Gold 🥇.",
                                "⚠️ RISK: If the chest's value in any denomination exceeds your balance, you lose 1 ❤️.",
                                "A new chest spawns every time you open one."])

                        ruleSection(emoji: "🍽", title: "Feeding Your Avatar",
                            rules: [
                                "Your avatar needs 1 drink and 3 eatables every day to survive.",
                                "Walk over food items on the map to collect them instantly.",
                                "Drinks: 🍊 Orange and 🥕 Carrot Soup.",
                                "Eatables: 🥦 Broccoli, 🍅 Tomato, 🍟 Fries, 🍗 Chicken, 🍚 Rice, 🍎 Apple.",
                                "Miss feeding for 200 consecutive days → avatar dies → 1 day lockout."])

                        ruleSection(emoji: "💣", title: "Bombs",
                            rules: ["Stepping on a bomb 💣 costs –5 ❤️. Avoid them!"])

                        ruleSection(emoji: "👹", title: "Predators",
                            rules: [
                                "6 enemy predators roam the map.",
                                "Within 350pt of you, they chase you. Each hit –2 ❤️.",
                                "Buy the Vanisher tool to become invisible to them."])

                        ruleSection(emoji: "❤️", title: "Health & Penalties",
                            rules: [
                                "You start with 10 hearts.",
                                "Reaching 0 hearts locks you out until the next day.",
                                "10 total deaths → Weekause (locked 1 week).",
                                "30 Weekauses → Month Ban (locked 1 month).",
                                "Buy Life Packs to instantly restore hearts and skip any lockout."])

                        ruleSection(emoji: "💰", title: "Currency",
                            rules: [
                                "100 Bronze 🟫 = 1 Silver ⬜",
                                "100 Silver ⬜ = 1 Gold 🥇",
                                "You start with 1,000 Bronze, 1,000 Silver, and 1,000 Gold.",
                                "Spend Gold in the Shop to buy tools or extra chests."])

                        ruleSection(emoji: "🔧", title: "Tools (\(ToolType.cost) 🥇 each)",
                            rules: [
                                "Metal Detector – detects hidden chests nearby.",
                                "Telescope – see chests from far away.",
                                "X-Ray – see Bronze/Silver/Gold value of each chest before opening.",
                                "Vanisher – predators can't see you.",
                                "Magnet – auto-attract nearby loot.",
                                "Magnifying Glass – preview chests before opening."])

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
            }
            .navigationBarHidden(true)
        }
    }

    @ViewBuilder
    private func cameraModeBanner(_ mode: CameraMode) -> some View {
        let isFirst = mode == .firstPerson
        HStack(alignment: .top, spacing: 14) {
            Text(isFirst ? "⚠️" : "✅")
                .font(.system(size: 28))
            VStack(alignment: .leading, spacing: 6) {
                Text(isFirst ? "First Person — Hard Mode" : "Third Person — Standard Mode")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isFirst ? Color(hex: "FCD34D") : Color(hex: "34D399"))
                Text(isFirst
                     ? "You can only see what is directly in front of you. Predators and hazards can appear from behind without warning. Experienced players only!"
                     : "You can see your explorer from above and behind, making it easier to spot predators and navigate the map.")
                    .font(.system(size: 13))
                    .foregroundColor(MOTTheme.textSub)
                    .fixedSize(horizontal: false, vertical: true)
                Text("You can change this later from the How to Play menu.")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((isFirst ? Color(hex: "78350F") : Color(hex: "064E3B")).opacity(0.6))
        .cornerRadius(MOTTheme.radius)
        .overlay(
            RoundedRectangle(cornerRadius: MOTTheme.radius)
                .stroke(isFirst ? Color(hex: "F59E0B").opacity(0.5) : Color(hex: "34D399").opacity(0.5), lineWidth: 1)
        )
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
