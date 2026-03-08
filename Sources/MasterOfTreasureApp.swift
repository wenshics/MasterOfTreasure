import SwiftUI

@main
struct MasterOfTreasureApp: App {
    @StateObject private var gm       = GameManager()
    @StateObject private var skm      = StoreKitManager()
    @StateObject private var supabase = SupabaseManager()

    @State private var loggedInUser: String = ""

    @State private var instructionsSeen   = false
    @State private var levelSelected      = false
    @State private var isSessionLoading   = true

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if isSessionLoading {
                    // Splash while checking subscription status
                    ZStack {
                        Color(hex: "070010").ignoresSafeArea()
                        VStack(spacing: 16) {
                            Text("🗺")
                                .font(.system(size: 72))
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        }
                    }

                } else if supabase.isPasswordRecovery {
                    // User tapped a password-reset link — let them set a new password
                    SetNewPasswordView()
                        .environmentObject(supabase)

                } else if loggedInUser.isEmpty {
                    // Step 1 — Login / Sign Up
                    LoginView { user in
                        handleLogin(user)
                    }
                    .environmentObject(supabase)

                } else if !instructionsSeen {
                    // Step 2 — How to Play (shown every login)
                    HowToPlayView(
                        onComplete: {
                            instructionsSeen = true
                        }
                    )

                } else if !skm.hasActiveSubscription {
                    // Step 3 — Subscription paywall
                    SubscriptionView(onSubscribed: {})
                        .environmentObject(skm)

                } else if !levelSelected {
                    // Step 4 — Level selection
                    LevelSelectView {
                        levelSelected = true
                    }
                    .environmentObject(gm)

                } else {
                    // Step 5 — Game
                    GameView(onLogout: {
                        loggedInUser     = ""
                        levelSelected    = false
                        instructionsSeen = false
                    })
                        .environmentObject(gm)
                        .environmentObject(skm)
                        .environmentObject(supabase)
                }
            }
            .preferredColorScheme(.dark)
            .task {
                // Verify subscription status with StoreKit before dismissing
                // the splash — ensures the paywall is never shown to active subscribers
                await skm.checkSubscriptionStatus()
                isSessionLoading = false
            }
            .onChange(of: scenePhase) { phase in
                if phase == .background, !loggedInUser.isEmpty {
                    Task { await syncGameToCloud() }
                }
            }
            .onOpenURL { url in
                Task { await supabase.handleURL(url) }
            }
        }
    }

    // MARK: - Login callback

    private func handleLogin(_ user: String) {
        loggedInUser     = user
        levelSelected    = false
        instructionsSeen = false
        Task { await loadCloudGameState() }
    }

    // MARK: - Cloud helpers

    private func loadCloudGameState() async {
        guard let userId = await supabase.fetchUserId() else { return }
        if let record = await supabase.loadGameState(userId: userId) {
            await MainActor.run { gm.apply(cloudRecord: record) }
        }
    }

    private func syncGameToCloud() async {
        guard let userId = await supabase.fetchUserId() else { return }
        let record = await MainActor.run { gm.toCloudRecord(userId: userId) }
        await supabase.saveGameState(record)
    }
}
