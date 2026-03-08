import SwiftUI
import StoreKit

struct SubscriptionView: View {
    @EnvironmentObject var skm: StoreKitManager
    let onSubscribed: () -> Void

    @State private var selected: SubscriptionTier = allSubscriptionTiers.first(where: { $0.isBestValue })!
    @State private var isPurchasing = false
    @State private var isRestoring  = false
    @State private var errorMessage: String? = nil
    @State private var appeared = false

    private let features: [(icon: String, text: String)] = [
        ("map.fill",             "Unlimited treasure hunting across the full 2400×2400 map"),
        ("hammer.fill",          "Access to all 6 explorer tools"),
        ("heart.fill",           "Daily hearts & life-restoration system"),
        ("fork.knife",           "Daily feeding & survival challenges"),
        ("person.crop.circle",   "Full avatar customisation"),
        ("shield.lefthalf.filled","Protection from predator lockouts"),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                    Spacer().frame(height: 52)

                    // Hero
                    VStack(spacing: 10) {
                        Text("🗺")
                            .font(.system(size: 56))
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : -20)

                        Text("Unlock Full Access")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 10)

                        Text("Choose a plan to begin your adventure")
                            .font(.system(size: 14))
                            .foregroundColor(MOTTheme.textSub)
                            .opacity(appeared ? 1 : 0)
                    }
                    .padding(.bottom, 28)

                    // Subscription tier cards
                    VStack(spacing: 10) {
                        ForEach(allSubscriptionTiers) { tier in
                            tierCard(tier)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)

                    // Feature list
                    VStack(alignment: .leading, spacing: 12) {
                        Text("What's included")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(MOTTheme.textSub)
                            .padding(.horizontal, 24)

                        VStack(spacing: 0) {
                            ForEach(features, id: \.text) { f in
                                HStack(spacing: 14) {
                                    Image(systemName: f.icon)
                                        .font(.system(size: 14))
                                        .foregroundColor(MOTTheme.gold)
                                        .frame(width: 22)
                                    Text(f.text)
                                        .font(.system(size: 13))
                                        .foregroundColor(MOTTheme.textSub)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer()
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 10)
                                if f.text != features.last?.text {
                                    Divider().background(Color.white.opacity(0.07)).padding(.leading, 56)
                                }
                            }
                        }
                        .background(Color.white.opacity(0.04))
                        .cornerRadius(MOTTheme.radius)
                        .padding(.horizontal, 24)
                    }
                    .padding(.bottom, 24)

                    // Error
                    if let err = errorMessage {
                        Text(err)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(MOTTheme.heartRed)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .padding(.bottom, 12)
                            .transition(.opacity)
                    }

                    // Free trial badge
                    HStack(spacing: 6) {
                        Image(systemName: "gift.fill")
                            .font(.system(size: 12))
                        Text("7-day free trial, then \(selected.displayPrice)/\(selected.period.lowercased())")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(MOTTheme.gold)
                    .padding(.horizontal, 24)

                    // Subscribe CTA
                    Button(action: subscribe) {
                        Group {
                            if isPurchasing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.black)
                            } else {
                                Text("Start 7-Day Free Trial")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(.black)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(isPurchasing ? MOTTheme.gold.opacity(0.6) : MOTTheme.gold)
                        .cornerRadius(MOTTheme.radius)
                    }
                    .disabled(isPurchasing || isRestoring)
                    .padding(.horizontal, 24)

                    // Restore
                    Button(action: restore) {
                        Group {
                            if isRestoring {
                                ProgressView().progressViewStyle(.circular).tint(MOTTheme.textSub).scaleEffect(0.7)
                            } else {
                                Text("Restore Purchases")
                                    .font(.system(size: 14))
                                    .foregroundColor(MOTTheme.textSub)
                                    .underline()
                            }
                        }
                        .frame(height: 44)
                    }
                    .disabled(isPurchasing || isRestoring)

                    // Legal
                    legalText

                    Spacer().frame(height: 40)
                }
            }
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "060010"), Color(hex: "120025"), Color(hex: "060010")],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                Circle()
                    .fill(MOTTheme.gold.opacity(0.07))
                    .frame(width: 500, height: 500)
                    .offset(y: -180)
                    .blur(radius: 60)
            }
            .ignoresSafeArea()
        )
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { appeared = true }
        }
    }

    // MARK: - Tier Card

    private func tierCard(_ tier: SubscriptionTier) -> some View {
        let isSelected = selected.id == tier.id
        return Button(action: {
            withAnimation(.spring(response: 0.25)) { selected = tier }
        }) {
            HStack(spacing: 16) {
                // Selection indicator
                ZStack {
                    Circle()
                        .stroke(isSelected ? MOTTheme.gold : Color.white.opacity(0.2), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(MOTTheme.gold)
                            .frame(width: 12, height: 12)
                    }
                }

                // Labels
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(tier.period)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        if tier.isBestValue {
                            Text("BEST VALUE")
                                .font(.system(size: 9, weight: .black))
                                .foregroundColor(.black)
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(MOTTheme.gold)
                                .cornerRadius(4)
                        }
                    }
                    Text(tier.perDayPrice)
                        .font(.system(size: 12))
                        .foregroundColor(isSelected ? MOTTheme.gold.opacity(0.8) : MOTTheme.textSub)
                }

                Spacer()

                // Price
                Text(tier.displayPrice)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(isSelected ? MOTTheme.gold : .white)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(isSelected ? MOTTheme.gold.opacity(0.1) : Color.white.opacity(0.05))
            .cornerRadius(MOTTheme.radius)
            .overlay(
                RoundedRectangle(cornerRadius: MOTTheme.radius)
                    .stroke(isSelected ? MOTTheme.gold : Color.white.opacity(0.1),
                            lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Legal Text

    private var legalText: some View {
        VStack(spacing: 6) {
            Text("7-day free trial available for new subscribers. After the trial, subscription auto-renews at the listed price unless cancelled at least 24 hours before renewal. Manage or cancel anytime in your Apple ID account settings.")
                .font(.system(size: 10))
                .foregroundColor(.gray.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            HStack(spacing: 16) {
                Text("Privacy Policy")
                    .font(.system(size: 11))
                    .foregroundColor(MOTTheme.textSub)
                    .underline()
                Text("Terms of Use")
                    .font(.system(size: 11))
                    .foregroundColor(MOTTheme.textSub)
                    .underline()
            }
        }
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    // MARK: - Actions

    private func subscribe() {
        withAnimation { errorMessage = nil }
        isPurchasing = true

        Task {
            // Find matching StoreKit product
            if let product = skm.subscriptionProducts.first(where: { $0.id == selected.productID }) {
                let ok = (try? await skm.purchase(product)) ?? false
                await MainActor.run {
                    isPurchasing = false
                    if ok { onSubscribed() }
                    else { withAnimation { errorMessage = "Purchase was not completed. Please try again." } }
                }
            } else {
                // Products not yet loaded from App Store Connect — allow in debug/sandbox
                await MainActor.run {
                    isPurchasing = false
                    #if DEBUG
                    // Bypass in debug builds so the flow can be tested without a live product
                    skm.hasActiveSubscription = true
                    UserDefaults.standard.set(true, forKey: "mot.subscriptionActive")
                    onSubscribed()
                    #else
                    withAnimation { errorMessage = "Could not connect to the App Store. Check your connection and try again." }
                    #endif
                }
            }
        }
    }

    private func restore() {
        isRestoring = true
        Task {
            await skm.restorePurchases()
            await MainActor.run {
                isRestoring = false
                if skm.hasActiveSubscription {
                    onSubscribed()
                } else {
                    withAnimation { errorMessage = "No active subscription found on this Apple ID." }
                }
            }
        }
    }
}
