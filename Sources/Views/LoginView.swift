import SwiftUI

// MARK: - Login / Sign-Up

struct LoginView: View {
    @EnvironmentObject var supabase: SupabaseManager
    let onLogin: (String) -> Void

    private enum Mode { case signIn, signUp }

    @State private var mode:         Mode   = .signIn
    @State private var username           = ""
    @State private var email              = ""
    @State private var password           = ""
    @State private var confirm            = ""
    @State private var error              = ""
    @State private var showReset          = false
    @State private var showPassword       = false
    @State private var showConfirm        = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "070010"), Color(hex: "150028"), Color(hex: "070010")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(MOTTheme.gold.opacity(0.06))
                .frame(width: 500, height: 500)
                .offset(y: -100)

            ScrollView {
                VStack(spacing: 0) {
                    Spacer().frame(height: 80)

                    // Logo
                    VStack(spacing: 12) {
                        Text("🗺")
                            .font(.system(size: 72))
                        Text("Master of Treasure")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text(mode == .signIn
                             ? "Sign in to continue your adventure"
                             : "Create an account to start playing")
                            .font(.system(size: 14))
                            .foregroundColor(MOTTheme.textSub)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.bottom, 36)

                    // Mode toggle
                    HStack(spacing: 0) {
                        modeTab("Sign In", active: mode == .signIn) { mode = .signIn; error = "" }
                        modeTab("Sign Up", active: mode == .signUp) { mode = .signUp; error = "" }
                    }
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(MOTTheme.radius)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 20)

                    // Fields
                    VStack(spacing: 12) {
                        if mode == .signIn {
                            inputField(icon: "person.fill", placeholder: "Username or Email", text: $username)
                        } else {
                            inputField(icon: "person.fill",   placeholder: "Username", text: $username)
                            inputField(icon: "envelope.fill", placeholder: "Email",    text: $email)
                        }
                        inputField(icon: "lock.fill", placeholder: "Password", text: $password, secure: true, showText: $showPassword)
                        if mode == .signUp {
                            inputField(icon: "lock.fill", placeholder: "Confirm Password", text: $confirm, secure: true, showText: $showConfirm)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    .padding(.horizontal, 32)
                    .animation(.spring(response: 0.3), value: mode == .signUp)

                    // Error
                    if !error.isEmpty {
                        Text(error)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(MOTTheme.heartRed)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .padding(.top, 10)
                            .transition(.opacity)
                    }

                    // Forgot password (sign-in only)
                    if mode == .signIn {
                        Button(action: { showReset = true }) {
                            Text("Forgot Password?")
                                .font(.system(size: 13))
                                .foregroundColor(MOTTheme.textSub)
                                .underline()
                        }
                        .padding(.top, 8)
                    }

                    // CTA
                    Button(action: submit) {
                        if supabase.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(MOTTheme.gold)
                                .cornerRadius(MOTTheme.radius)
                        } else {
                            Text(mode == .signIn ? "Sign In" : "Create Account")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(MOTTheme.gold)
                                .cornerRadius(MOTTheme.radius)
                        }
                    }
                    .disabled(supabase.isLoading)
                    .padding(.horizontal, 32)
                    .padding(.top, 20)

                    Spacer().frame(height: 60)
                }
            }
        }
        .sheet(isPresented: $showReset) {
            ResetPasswordView()
                .environmentObject(supabase)
        }
    }

    // MARK: - Components

    private func modeTab(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: active ? .bold : .regular))
                .foregroundColor(active ? .white : MOTTheme.textSub)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(active ? Color.white.opacity(0.13) : Color.clear)
                .cornerRadius(MOTTheme.radius)
                .padding(4)
        }
    }

    private func inputField(icon: String, placeholder: String, text: Binding<String>, secure: Bool = false, showText: Binding<Bool>? = nil) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(MOTTheme.textSub)
                .frame(width: 18)
            if secure, let showText {
                if showText.wrappedValue {
                    TextField(placeholder, text: text)
                        .foregroundColor(.white)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    SecureField(placeholder, text: text)
                        .foregroundColor(.white)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Button(action: { showText.wrappedValue.toggle() }) {
                    Image(systemName: showText.wrappedValue ? "eye.slash.fill" : "eye.fill")
                        .foregroundColor(MOTTheme.textSub)
                        .font(.system(size: 14))
                }
            } else if secure {
                SecureField(placeholder, text: text)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } else {
                TextField(placeholder, text: text)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(placeholder.lowercased().contains("email") ? .emailAddress : .default)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.08))
        .cornerRadius(MOTTheme.radius)
        .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    // MARK: - Submit

    private func submit() {
        withAnimation { error = "" }

        let u = username.trimmingCharacters(in: .whitespaces).lowercased()
        let e = email.trimmingCharacters(in: .whitespaces).lowercased()
        let p = password

        if mode == .signIn {
            guard !u.isEmpty, !p.isEmpty else {
                withAnimation { error = "Please fill in all fields." }
                return
            }
            Task {
                do {
                    let loggedIn = try await supabase.signIn(emailOrUsername: u, password: p)
                    onLogin(loggedIn)
                } catch {
                    withAnimation { self.error = error.localizedDescription }
                }
            }
        } else {
            guard !u.isEmpty, !e.isEmpty, !p.isEmpty, !confirm.isEmpty else {
                withAnimation { error = "Please fill in all fields." }
                return
            }
            guard u.count >= 3 else {
                withAnimation { error = "Username must be at least 3 characters." }
                return
            }
            guard e.contains("@"), e.contains(".") else {
                withAnimation { error = "Please enter a valid email address." }
                return
            }
            guard p.count >= 4 else {
                withAnimation { error = "Password must be at least 4 characters." }
                return
            }
            guard p == confirm else {
                withAnimation { error = "Passwords do not match." }
                return
            }
            Task {
                do {
                    try await supabase.signUp(username: u, email: e, password: p)
                    let loggedIn = try await supabase.signIn(emailOrUsername: u, password: p)
                    onLogin(loggedIn)
                } catch {
                    withAnimation { self.error = error.localizedDescription }
                }
            }
        }
    }
}

// MARK: - Reset Password (sends real Supabase email)

struct ResetPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var supabase: SupabaseManager

    @State private var email   = ""
    @State private var message = ""
    @State private var isSuccess = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "0D0F1A").ignoresSafeArea()

                VStack(spacing: 28) {
                    VStack(spacing: 10) {
                        Image(systemName: "envelope.badge.fill")
                            .font(.system(size: 44))
                            .foregroundColor(MOTTheme.gold)

                        Text("Reset Password")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundColor(.white)

                        Text("Enter the email address linked to your account.\nWe'll send you a reset link.")
                            .font(.system(size: 13))
                            .foregroundColor(MOTTheme.textSub)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }
                    .padding(.top, 12)

                    // Email field
                    HStack(spacing: 12) {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(MOTTheme.textSub)
                            .frame(width: 18)
                        TextField("Email address", text: $email)
                            .foregroundColor(.white)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.emailAddress)
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(MOTTheme.radius)
                    .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius).stroke(Color.white.opacity(0.12), lineWidth: 1))
                    .padding(.horizontal, 24)

                    // Feedback
                    if !message.isEmpty {
                        Text(message)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(isSuccess ? Color(hex: "34D399") : MOTTheme.heartRed)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .transition(.opacity)
                    }

                    // Send button
                    Button(action: sendReset) {
                        if supabase.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(MOTTheme.gold)
                                .cornerRadius(MOTTheme.radius)
                        } else {
                            Text("Send Reset Link")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(MOTTheme.gold)
                                .cornerRadius(MOTTheme.radius)
                        }
                    }
                    .disabled(supabase.isLoading || isSuccess)
                    .padding(.horizontal, 24)

                    Spacer()
                }
            }
            .navigationTitle("Forgot Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(MOTTheme.gold)
                }
            }
        }
    }

    private func sendReset() {
        let e = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard !e.isEmpty else {
            withAnimation { message = "Please enter your email address." }
            return
        }
        guard e.contains("@"), e.contains(".") else {
            withAnimation { message = "Please enter a valid email address." }
            return
        }
        Task {
            do {
                try await supabase.sendPasswordReset(email: e)
                withAnimation {
                    message   = "Reset link sent! Check your email inbox."
                    isSuccess = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { dismiss() }
            } catch {
                withAnimation { self.message = error.localizedDescription; isSuccess = false }
            }
        }
    }
}

// MARK: - Set New Password (shown after tapping reset link)

struct SetNewPasswordView: View {
    @EnvironmentObject var supabase: SupabaseManager

    @State private var newPassword  = ""
    @State private var confirm      = ""
    @State private var message      = ""
    @State private var isSuccess    = false
    @State private var showNew      = false
    @State private var showConfirm  = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "070010"), Color(hex: "150028"), Color(hex: "070010")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 10) {
                    Image(systemName: "lock.rotation")
                        .font(.system(size: 52))
                        .foregroundColor(MOTTheme.gold)

                    Text("Set New Password")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(.white)

                    Text("Choose a new password for your account.")
                        .font(.system(size: 14))
                        .foregroundColor(MOTTheme.textSub)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 12) {
                    secureField(placeholder: "New Password", text: $newPassword, showText: $showNew)
                    secureField(placeholder: "Confirm Password", text: $confirm, showText: $showConfirm)
                }
                .padding(.horizontal, 32)

                if !message.isEmpty {
                    Text(message)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(isSuccess ? Color(hex: "34D399") : MOTTheme.heartRed)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .transition(.opacity)
                }

                Button(action: savePassword) {
                    if supabase.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .black))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(MOTTheme.gold)
                            .cornerRadius(MOTTheme.radius)
                    } else {
                        Text("Save Password")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(MOTTheme.gold)
                            .cornerRadius(MOTTheme.radius)
                    }
                }
                .disabled(supabase.isLoading || isSuccess)
                .padding(.horizontal, 32)

                Spacer()
            }
        }
    }

    private func secureField(placeholder: String, text: Binding<String>, showText: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .foregroundColor(MOTTheme.textSub)
                .frame(width: 18)
            if showText.wrappedValue {
                TextField(placeholder, text: text)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } else {
                SecureField(placeholder, text: text)
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Button(action: { showText.wrappedValue.toggle() }) {
                Image(systemName: showText.wrappedValue ? "eye.slash.fill" : "eye.fill")
                    .foregroundColor(MOTTheme.textSub)
                    .font(.system(size: 14))
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.08))
        .cornerRadius(MOTTheme.radius)
        .overlay(RoundedRectangle(cornerRadius: MOTTheme.radius).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    private func savePassword() {
        guard !newPassword.isEmpty, !confirm.isEmpty else {
            withAnimation { message = "Please fill in all fields." }
            return
        }
        guard newPassword.count >= 4 else {
            withAnimation { message = "Password must be at least 4 characters." }
            return
        }
        guard newPassword == confirm else {
            withAnimation { message = "Passwords do not match." }
            return
        }
        Task {
            do {
                try await supabase.updatePassword(newPassword)
                withAnimation {
                    message   = "Password updated! You can now sign in."
                    isSuccess = true
                }
            } catch {
                withAnimation { self.message = error.localizedDescription }
            }
        }
    }
}
