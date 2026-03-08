import Foundation

enum SupabaseConfig {
    /// Fill these in after creating your Supabase project at https://supabase.com
    static let url     = "https://mtzmnvwdwmxdbspafqxz.supabase.co"
    static let anonKey = "sb_publishable_Dp-XItGgpv7biJTHksXGnw_Q0Si-gjJ"

    /// Deep-link URL for password-reset emails.
    /// Must also be added in Supabase Dashboard → Auth → URL Configuration → Redirect URLs
    static let resetRedirect = URL(string: "motapp://auth/reset")!
}
