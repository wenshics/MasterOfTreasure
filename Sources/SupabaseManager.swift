import Foundation
import Supabase

// MARK: - Custom errors

enum SupabaseAuthError: LocalizedError {
    case usernameTaken
    case emailTaken
    case notFound
    case invalidCredentials
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .usernameTaken:       return "Username already taken. Try another."
        case .emailTaken:          return "An account with that email already exists."
        case .notFound:            return "No account found with that email address."
        case .invalidCredentials:  return "Incorrect username/email or password."
        case .network(let e):      return e.localizedDescription
        }
    }
}

// MARK: - DB row types

struct UserProfile: Codable {
    let id:       String
    let username: String
    let email:    String
}

// MARK: - SupabaseManager

@MainActor
final class SupabaseManager: ObservableObject {

    // Published flags observed by the UI
    @Published var isLoading:          Bool = false
    @Published var isPasswordRecovery: Bool = false

    let client: SupabaseClient

    init() {
        client = SupabaseClient(
            supabaseURL: URL(string: SupabaseConfig.url)!,
            supabaseKey: SupabaseConfig.anonKey
        )
    }

    // MARK: - Session restore

    /// Call on app launch. Returns the persisted username if a valid session exists.
    func restoreSession() async -> String? {
        do {
            let session = try await client.auth.session
            guard !session.user.id.uuidString.isEmpty else { return nil }
            let userId = session.user.id.uuidString.lowercased()
            return await fetchUsername(userId: userId)
        } catch {
            return nil
        }
    }

    // MARK: - Sign Up

    func signUp(username: String, email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }

        // Check username availability
        let existing: [UserProfile] = try await client
            .from("user_profiles")
            .select()
            .eq("username", value: username)
            .execute()
            .value
        if !existing.isEmpty { throw SupabaseAuthError.usernameTaken }

        // Create auth user (Supabase will error if email is already registered)
        do {
            let response = try await client.auth.signUp(email: email, password: password)
            let userId = response.user.id.uuidString.lowercased()

            // Insert profile row
            let profile: [String: String] = [
                "id":       userId,
                "username": username,
                "email":    email
            ]
            try await client
                .from("user_profiles")
                .insert(profile)
                .execute()
        } catch let err as SupabaseAuthError {
            throw err
        } catch {
            let msg = error.localizedDescription.lowercased()
            if msg.contains("already registered") || msg.contains("email") {
                throw SupabaseAuthError.emailTaken
            }
            throw SupabaseAuthError.network(error)
        }
    }

    // MARK: - Sign In

    /// Accepts either a username or an email address.
    /// Returns the username on success.
    func signIn(emailOrUsername: String, password: String) async throws -> String {
        isLoading = true
        defer { isLoading = false }

        // Resolve to email if user passed a username
        let resolvedEmail: String
        if emailOrUsername.contains("@") {
            resolvedEmail = emailOrUsername
        } else {
            // Look up the email for this username
            let profiles: [UserProfile] = try await client
                .from("user_profiles")
                .select()
                .eq("username", value: emailOrUsername)
                .execute()
                .value
            guard let profile = profiles.first else {
                throw SupabaseAuthError.invalidCredentials
            }
            resolvedEmail = profile.email
        }

        do {
            let session = try await client.auth.signIn(email: resolvedEmail, password: password)
            let userId = session.user.id.uuidString.lowercased()
            return await fetchUsername(userId: userId) ?? emailOrUsername
        } catch let err as SupabaseAuthError {
            throw err
        } catch {
            throw SupabaseAuthError.invalidCredentials
        }
    }

    // MARK: - Password reset (email)

    /// Sends a password-reset email. Throws `SupabaseAuthError.notFound` if email not registered.
    func sendPasswordReset(email: String) async throws {
        isLoading = true
        defer { isLoading = false }

        // Verify the email exists in our profiles table
        let profiles: [UserProfile] = try await client
            .from("user_profiles")
            .select()
            .eq("email", value: email.lowercased())
            .execute()
            .value
        guard !profiles.isEmpty else { throw SupabaseAuthError.notFound }

        do {
            try await client.auth.resetPasswordForEmail(
                email,
                redirectTo: SupabaseConfig.resetRedirect
            )
        } catch {
            throw SupabaseAuthError.network(error)
        }
    }

    // MARK: - Update password (after deep-link recovery)

    func updatePassword(_ newPassword: String) async throws {
        isLoading = true
        defer { isLoading = false }

        do {
            try await client.auth.update(user: UserAttributes(password: newPassword))
            isPasswordRecovery = false
        } catch {
            throw SupabaseAuthError.network(error)
        }
    }

    // MARK: - Sign out

    func signOut() async throws {
        try await client.auth.signOut()
    }

    // MARK: - Delete account
    // Requires a Supabase SQL function — run this once in your Supabase SQL Editor:
    // CREATE OR REPLACE FUNCTION delete_own_account()
    // RETURNS void LANGUAGE plpgsql SECURITY DEFINER AS $$
    // BEGIN DELETE FROM auth.users WHERE id = auth.uid(); END; $$;

    func deleteAccount() async throws {
        // Delete game state and profile rows
        if let userId = await fetchUserId() {
            try await client.from("game_states").delete().eq("user_id", value: userId).execute()
            try await client.from("user_profiles").delete().eq("id", value: userId).execute()
        }
        // Delete the auth user via RPC (requires the SQL function above)
        try await client.rpc("delete_own_account").execute()
    }

    // MARK: - Deep-link handling

    /// Call from `.onOpenURL`. Detects password-recovery links and sets `isPasswordRecovery`.
    func handleURL(_ url: URL) async {
        let urlString = url.absoluteString

        // Detect recovery in both fragment (#type=recovery) and query (?type=recovery)
        let isRecovery = urlString.contains("type=recovery")
            || url.host == "auth" && url.path.contains("reset")

        do {
            _ = try await client.auth.session(from: url)
            if isRecovery { isPasswordRecovery = true }
        } catch {
            // session(from:) failed — try exchanging a PKCE code manually
            if isRecovery,
               let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let code = comps.queryItems?.first(where: { $0.name == "code" })?.value {
                do {
                    _ = try await client.auth.exchangeCodeForSession(authCode: code)
                    isPasswordRecovery = true
                } catch {
                    print("[SupabaseManager] handleURL PKCE exchange failed: \(error)")
                }
            }
        }
    }

    // MARK: - Game state cloud sync

    func saveGameState(_ record: GameStateRecord) async {
        do {
            try await client
                .from("game_states")
                .upsert(record)
                .execute()
        } catch {
            // Non-fatal — local state is the fallback
            print("[SupabaseManager] saveGameState failed: \(error)")
        }
    }

    func loadGameState(userId: String) async -> GameStateRecord? {
        do {
            let records: [GameStateRecord] = try await client
                .from("game_states")
                .select()
                .eq("user_id", value: userId)
                .limit(1)
                .execute()
                .value
            return records.first
        } catch {
            print("[SupabaseManager] loadGameState failed: \(error)")
            return nil
        }
    }

    // MARK: - Helpers

    func fetchUsername(userId: String) async -> String? {
        let profiles: [UserProfile]? = try? await client
            .from("user_profiles")
            .select()
            .eq("id", value: userId)
            .limit(1)
            .execute()
            .value
        return profiles?.first?.username
    }

    func fetchUserId() async -> String? {
        guard let session = try? await client.auth.session else { return nil }
        return session.user.id.uuidString.lowercased()
    }
}
