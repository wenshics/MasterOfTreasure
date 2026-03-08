import SwiftUI

struct ShopView: View {
    @EnvironmentObject var gm: GameManager
    @Environment(\.dismiss) private var dismiss
    @State private var tab: ShopTab = .tools

    enum ShopTab: String, CaseIterable { case tools = "Tools", chests = "Chests" }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "12141E").ignoresSafeArea()
                VStack(spacing: 0) {
                    goldHeader
                    HStack(spacing: 0) {
                        ForEach(ShopTab.allCases, id: \.self) { t in
                            Button(action: { tab = t }) {
                                Text(t.rawValue)
                                    .font(.system(size: 15, weight: tab == t ? .bold : .regular))
                                    .foregroundColor(tab == t ? .white : MOTTheme.textSub)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(tab == t ? Color.white.opacity(0.13) : Color.clear)
                                    .cornerRadius(MOTTheme.radius)
                                    .padding(4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(MOTTheme.radius)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    ScrollView(showsIndicators: false) {
                        if tab == .tools { toolsGrid } else { chestSection }
                    }
                }
            }
            .navigationTitle("Shop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(MOTTheme.gold)
                }
            }
        }
    }

    // MARK: - Gold Header
    private var goldHeader: some View {
        HStack(spacing: 16) {
            currencyChip(amount: gm.formatNum(gm.gold),   label: "Gold",   color: MOTTheme.gold)
            currencyChip(amount: gm.formatNum(gm.silver), label: "Silver", color: Color(hex: "C0C0C0"))
            currencyChip(amount: gm.formatNum(gm.bronze), label: "Bronze", color: Color(hex: "CD7F32"))
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(MOTTheme.surface)
    }

    private func currencyChip(amount: String, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(amount)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.textSub)
        }
    }

    // MARK: - Tools Grid
    private var toolsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
            ForEach(ToolType.allCases) { tool in
                ToolCard(tool: tool,
                         isOwned: tool == .vanisher ? false : gm.ownedTools.contains(tool.id),
                         vanisherActive: tool == .vanisher ? gm.isVanished : false,
                         canAfford: gm.gold >= ToolType.cost) {
                    _ = gm.buyTool(tool)
                }
            }
        }
        .padding(16)
    }

    // MARK: - Chest Section
    private var chestSection: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                Text("⛏️").font(.system(size: 52))
                Text("Bury a Treasure Chest")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Hides a new chest under a glowing rock on the map. Walk into the rock to excavate it — Bronze, Silver, and Gold await!")
                    .font(.system(size: 14))
                    .foregroundColor(MOTTheme.textSub)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(MOTTheme.surface)
            .cornerRadius(MOTTheme.radius)

            HStack {
                Image(systemName: "shippingbox.fill").foregroundColor(MOTTheme.chestGold)
                Text("Active chests on map:").foregroundColor(MOTTheme.textSub)
                Spacer()
                Text("\(gm.chestCount)")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }
            .padding(16)
            .background(MOTTheme.surface)
            .cornerRadius(MOTTheme.radius)

            Button(action: { _ = gm.buyChest() }) {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                    Text("Bury Chest — \(gm.chestCost) 🥇 Gold")
                }
            }
            .buttonStyle(GoldButton(disabled: gm.gold < gm.chestCost))
            .disabled(gm.gold < gm.chestCost)

            if gm.gold < gm.chestCost {
                Text("Need \(gm.chestCost - gm.gold) more Gold")
                    .font(.system(size: 13))
                    .foregroundColor(MOTTheme.crimson)
            }
        }
        .padding(16)
    }
}

// MARK: - Tool Card
struct ToolCard: View {
    let tool: ToolType
    let isOwned: Bool
    var vanisherActive: Bool = false
    let canAfford: Bool
    let onBuy: () -> Void

    private var highlighted: Bool { isOwned || vanisherActive }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(highlighted ? MOTTheme.gold.opacity(0.2) : Color.white.opacity(0.07))
                    .frame(width: 56, height: 56)
                Image(systemName: tool.icon)
                    .font(.system(size: 26))
                    .foregroundColor(highlighted ? MOTTheme.gold : .white.opacity(0.7))
            }
            Text(tool.rawValue)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
            Text(tool.description)
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.textSub)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if vanisherActive {
                Label("Active", systemImage: "eye.slash.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color(hex: "34D399"))
            } else if isOwned {
                Label("Owned", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(MOTTheme.gold)
            } else {
                Button(action: onBuy) {
                    Text("\(ToolType.cost) 🥇")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(canAfford ? .black : .gray)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(canAfford ? MOTTheme.gold : Color.gray.opacity(0.3))
                        .cornerRadius(8)
                }
                .disabled(!canAfford)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(MOTTheme.surface)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(highlighted ? MOTTheme.gold.opacity(0.5) : Color.clear, lineWidth: 1.5)
        )
    }
}
