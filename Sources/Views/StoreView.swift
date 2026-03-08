import SwiftUI
import StoreKit

struct StoreView: View {
    @EnvironmentObject var gm: GameManager
    @StateObject private var skm = StoreKitManager()
    @Environment(\.dismiss) private var dismiss
    @State private var purchasing: String? = nil
    @State private var showSuccess = false
    @State private var successText = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "0D0F1A").ignoresSafeArea()
                VStack(spacing: 0) {
                    storeHeader
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            livesSection
                            Divider().background(Color.white.opacity(0.1)).padding(.vertical, 4)
                            goldSection
                        }
                    }
                }
                if showSuccess { successOverlay }
            }
            .navigationTitle("Store")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(MOTTheme.gold)
                }
            }
        }
    }

    // MARK: - Header
    private var storeHeader: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "1A1440"), Color(hex: "0D0F1A")],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 6) {
                Text("🥇").font(.system(size: 42))
                Text("Your Gold Balance")
                    .font(.system(size: 13))
                    .foregroundColor(MOTTheme.textSub)
                Text(gm.formatNum(gm.gold) + " Gold")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(MOTTheme.gold)
            }
            .padding(.vertical, 20)
        }
        .frame(height: 120)
    }

    // MARK: - Lives Section
    private var livesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill").foregroundColor(MOTTheme.heartRed)
                Text("Extra Lives — Skip the Lock")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }
            Text("Instantly restore hearts and clear any lockout.")
                .font(.system(size: 13))
                .foregroundColor(MOTTheme.textSub)
            ForEach(allLifePacks) { pack in
                LifePackCard(pack: pack, isPurchasing: purchasing == pack.id) {
                    purchaseLife(pack)
                }
            }
        }
        .padding(16)
    }

    // MARK: - Gold Section
    private var goldSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("🥇").font(.system(size: 16))
                Text("Gold Packs")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }
            ForEach(allCoinPacks) { pack in
                GoldPackCard(pack: pack, isPurchasing: purchasing == pack.id) {
                    purchasePack(pack)
                }
            }
            restoreButton
        }
        .padding(16)
    }

    // MARK: - Restore
    private var restoreButton: some View {
        Button(action: { Task { await skm.restorePurchases() } }) {
            Text("Restore Purchases")
                .font(.system(size: 14))
                .foregroundColor(MOTTheme.textSub)
                .underline()
        }
        .padding(.top, 8)
    }

    // MARK: - Success Overlay
    private var successOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(MOTTheme.gold)
                Text(successText)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
            }
            .padding(32)
            .background(MOTTheme.cardBg)
            .cornerRadius(24)
            .padding(40)
        }
        .onTapGesture { showSuccess = false }
    }

    // MARK: - Purchase Life
    private func purchaseLife(_ pack: LifePack) {
        purchasing = pack.id
        guard let product = skm.products.first(where: { $0.id == pack.productID }) else {
            purchasing = nil
            #if DEBUG
            gm.purchaseLifePack(pack)
            successText = "+\(pack.lives) ❤️ added — lock cleared! 🎉"
            showSuccess = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showSuccess = false }
            #endif
            return
        }
        Task {
            let ok = (try? await skm.purchase(product)) ?? false
            await MainActor.run {
                purchasing = nil
                if ok {
                    gm.purchaseLifePack(pack)
                    successText = "+\(pack.lives) ❤️ added — lock cleared! 🎉"
                    showSuccess = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showSuccess = false }
                }
            }
        }
    }

    // MARK: - Purchase Gold
    private func purchasePack(_ pack: CoinPack) {
        purchasing = pack.id
        guard let product = skm.products.first(where: { $0.id == pack.productID }) else {
            purchasing = nil
            #if DEBUG
            gm.purchaseCoinPack(pack)
            successText = "+\(pack.formattedGold) Gold added! 🎉"
            showSuccess = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showSuccess = false }
            #endif
            return
        }
        Task {
            let ok = (try? await skm.purchase(product)) ?? false
            await MainActor.run {
                purchasing = nil
                if ok {
                    gm.purchaseCoinPack(pack)
                    successText = "+\(pack.formattedGold) Gold added! 🎉"
                    showSuccess = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showSuccess = false }
                }
            }
        }
    }
}

// MARK: - Life Pack Card
struct LifePackCard: View {
    let pack: LifePack
    let isPurchasing: Bool
    let onBuy: () -> Void

    private var heartEmoji: String {
        if pack.lives >= 20 { return "💖" }
        if pack.lives >= 5  { return "❤️‍🔥" }
        return "❤️"
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(MOTTheme.heartRed.opacity(0.18))
                    .frame(width: 56, height: 56)
                Text(heartEmoji).font(.system(size: 26))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(pack.label)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Restores \(pack.lives) ❤️ + clears lockout")
                    .font(.system(size: 12))
                    .foregroundColor(MOTTheme.textSub)
            }
            Spacer()
            Button(action: onBuy) {
                Group {
                    if isPurchasing {
                        ProgressView().progressViewStyle(.circular).tint(.white).scaleEffect(0.8)
                    } else {
                        Text(pack.displayPrice)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .frame(width: 80, height: 36)
                .background(MOTTheme.heartRed)
                .cornerRadius(10)
            }
            .disabled(isPurchasing)
        }
        .padding(14)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
        .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius)
            .stroke(MOTTheme.heartRed.opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Gold Pack Card
struct GoldPackCard: View {
    let pack: CoinPack
    let isPurchasing: Bool
    let onBuy: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(pack.isBestValue ? MOTTheme.gold.opacity(0.2) : Color.white.opacity(0.06))
                    .frame(width: 56, height: 56)
                Text(goldEmoji(pack.gold)).font(.system(size: 28))
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("\(pack.formattedGold) Gold")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    if pack.isBestValue {
                        Text("BEST VALUE")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(MOTTheme.gold)
                            .cornerRadius(4)
                    }
                }
                Text(pack.displayPrice)
                    .font(.system(size: 13))
                    .foregroundColor(MOTTheme.textSub)
            }
            Spacer()
            Button(action: onBuy) {
                Group {
                    if isPurchasing {
                        ProgressView().progressViewStyle(.circular).tint(.black).scaleEffect(0.8)
                    } else {
                        Text(pack.displayPrice)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.black)
                    }
                }
                .frame(width: 80, height: 36)
                .background(MOTTheme.gold)
                .cornerRadius(10)
            }
            .disabled(isPurchasing)
        }
        .padding(14)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
        .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius)
            .stroke(pack.isBestValue ? MOTTheme.gold.opacity(0.6) : Color.clear, lineWidth: 1.5))
    }

    private func goldEmoji(_ n: Int) -> String {
        if n >= 500_000 { return "💰" }
        if n >= 50_000  { return "🏆" }
        if n >= 5_000   { return "🥇" }
        return "🪙"
    }
}
