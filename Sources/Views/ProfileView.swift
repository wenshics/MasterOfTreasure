import SwiftUI
import StoreKit

struct ProfileView: View {
    @EnvironmentObject var gm:      GameManager
    @EnvironmentObject var skm:     StoreKitManager
    @EnvironmentObject var supabase: SupabaseManager
    @Environment(\.dismiss) private var dismiss

    var username: String = ""
    var onLogout: () -> Void = {}

    @State private var showDeleteConfirm = false
    @State private var isDeleting        = false
    @State private var deleteError: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "12141E").ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        avatarHeader
                        statsCard
                        subscriptionCard
                        dangerZoneCard
                        Spacer().frame(height: 20)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(MOTTheme.gold)
                }
            }
            .alert("Delete Account?", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) { performDelete() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete your account and all game data. This cannot be undone.")
            }
        }
    }

    // MARK: - Avatar Header

    private var avatarHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(MOTTheme.gold.opacity(0.15))
                    .frame(width: 80, height: 80)
                Text("🧭")
                    .font(.system(size: 40))
            }
            Text(username.capitalized)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text("Level \(gm.currentLevel) Explorer")
                .font(.system(size: 14))
                .foregroundColor(MOTTheme.textSub)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    // MARK: - Stats Card

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Treasure")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(MOTTheme.textSub)

            HStack(spacing: 0) {
                statCell(emoji: "🥇", label: "Gold",   value: gm.formatNum(gm.gold))
                Divider().background(Color.white.opacity(0.1))
                statCell(emoji: "🥈", label: "Silver", value: gm.formatNum(gm.silver))
                Divider().background(Color.white.opacity(0.1))
                statCell(emoji: "🥉", label: "Bronze", value: gm.formatNum(gm.bronze))
            }
            .frame(maxWidth: .infinity)
            .background(Color.white.opacity(0.04))
            .cornerRadius(MOTTheme.radius)
        }
        .padding(16)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    private func statCell(emoji: String, label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(emoji).font(.system(size: 22))
            Text(value)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.textSub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    // MARK: - Subscription Card

    private var subscriptionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Subscription")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(MOTTheme.textSub)

            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(skm.hasActiveSubscription
                              ? Color(hex: "34D399").opacity(0.15)
                              : MOTTheme.heartRed.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: skm.hasActiveSubscription ? "checkmark.seal.fill" : "xmark.seal.fill")
                        .font(.system(size: 22))
                        .foregroundColor(skm.hasActiveSubscription ? Color(hex: "34D399") : MOTTheme.heartRed)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(skm.hasActiveSubscription ? "Active" : "No Active Plan")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(skm.hasActiveSubscription
                         ? "Your adventure continues!"
                         : "Subscribe to unlock the full map")
                        .font(.system(size: 12))
                        .foregroundColor(MOTTheme.textSub)
                }
                Spacer()
            }

            Divider().background(Color.white.opacity(0.1))

            // Manage / Cancel via Apple
            Button(action: openSubscriptionSettings) {
                HStack(spacing: 10) {
                    Image(systemName: "gear")
                        .font(.system(size: 15))
                    Text("Manage Subscription")
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundColor(MOTTheme.textSub)
                }
                .foregroundColor(MOTTheme.gold)
            }

            Text("To cancel, tap Manage Subscription above and select Cancel in your Apple ID settings.")
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.textSub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    private func openSubscriptionSettings() {
        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
            UIApplication.shared.open(url)
        }
    }

    // MARK: - Danger Zone Card

    private var dangerZoneCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Danger Zone")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(MOTTheme.heartRed)

            if let err = deleteError {
                Text(err)
                    .font(.system(size: 12))
                    .foregroundColor(MOTTheme.heartRed)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: { showDeleteConfirm = true }) {
                HStack(spacing: 10) {
                    if isDeleting {
                        ProgressView().progressViewStyle(.circular).tint(MOTTheme.heartRed).scaleEffect(0.8)
                    } else {
                        Image(systemName: "trash.fill").font(.system(size: 15))
                    }
                    Text(isDeleting ? "Deleting…" : "Delete Account")
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                }
                .foregroundColor(MOTTheme.heartRed)
            }
            .disabled(isDeleting)

            Text("Permanently deletes your account and all associated data.")
                .font(.system(size: 11))
                .foregroundColor(MOTTheme.textSub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
        .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius).stroke(MOTTheme.heartRed.opacity(0.3), lineWidth: 1))
    }

    // MARK: - Delete Action

    private func performDelete() {
        isDeleting = true
        deleteError = nil
        Task {
            do {
                try await supabase.deleteAccount()
                await MainActor.run {
                    isDeleting = false
                    dismiss()
                    onLogout()
                }
            } catch {
                await MainActor.run {
                    isDeleting = false
                    deleteError = "Failed to delete account: \(error.localizedDescription)"
                }
            }
        }
    }
}
