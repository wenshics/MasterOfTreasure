import SwiftUI

@main
struct MasterOfTreasureApp: App {
    @StateObject private var gm       = GameManager()
    @StateObject private var skm      = StoreKitManager()
    @StateObject private var supabase = SupabaseManager()

    @AppStorage("mot.loggedInUser") private var loggedInUser: String = ""

    @State private var perspectiveChosen  = false
    @State private var instructionsSeen   = false
    @State private var levelSelected      = false
    @State private var isSessionLoading   = true

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if isSessionLoading {
                    // Splash while we restore the Supabase session from keychain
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

                } else if !perspectiveChosen {
                    // Step 2 — Perspective picker (always shown on every login)
                    PerspectivePickerView(username: loggedInUser) {
                        perspectiveChosen = true
                    }
                    .environmentObject(gm)

                } else if !instructionsSeen {
                    // Step 3 — How to Play
                    HowToPlayView(
                        onComplete: {
                            UserDefaults.standard.set(true, forKey: "mot.instructionsSeen_\(loggedInUser)")
                            instructionsSeen = true
                        },
                        cameraMode: gm.cameraMode
                    )

                } else if !skm.hasActiveSubscription {
                    // Step 4 — Subscription paywall
                    SubscriptionView(onSubscribed: {})
                        .environmentObject(skm)

                } else if !levelSelected {
                    // Step 5 — Level selection
                    LevelSelectView {
                        levelSelected = true
                    }
                    .environmentObject(gm)

                } else {
                    // Step 6 — Game
                    GameView()
                        .environmentObject(gm)
                        .environmentObject(skm)
                        .environmentObject(supabase)
                }
            }
            .preferredColorScheme(.dark)
            .task {
                // Restore Supabase session from keychain on app launch
                if let user = await supabase.restoreSession() {
                    loggedInUser      = user
                    perspectiveChosen = false
                    levelSelected     = false
                    instructionsSeen  = UserDefaults.standard.bool(forKey: "mot.instructionsSeen_\(user)")
                    loadUserSettings(user)
                    await loadCloudGameState()
                }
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
        loadUserSettings(user)
        loggedInUser      = user
        perspectiveChosen = false   // always show perspective picker on every login
        levelSelected     = false   // always show level select on every login
        instructionsSeen  = UserDefaults.standard.bool(forKey: "mot.instructionsSeen_\(user)")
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

    // MARK: - Local settings

    private func loadUserSettings(_ user: String) {
        if let raw  = UserDefaults.standard.string(forKey: "mot.cameraMode_\(user)"),
           let mode = CameraMode(rawValue: raw) {
            gm.cameraMode = mode
        }
    }
}
