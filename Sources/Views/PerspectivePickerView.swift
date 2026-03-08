import SwiftUI

struct PerspectivePickerView: View {
    @EnvironmentObject var gm: GameManager
    let username: String
    let onComplete: () -> Void

    @State private var selected: CameraMode? = nil
    @State private var appeared = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "070010"), Color(hex: "150028"), Color(hex: "070010")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 36) {
                Spacer()

                // Header
                VStack(spacing: 10) {
                    Text("Welcome, \(username.capitalized)!")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("How do you want to experience the world?")
                        .font(.system(size: 15))
                        .foregroundColor(MOTTheme.textSub)
                        .multilineTextAlignment(.center)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 20)

                // Perspective cards
                HStack(spacing: 16) {
                    card(
                        mode: .firstPerson,
                        icon: "eye.fill",
                        title: "First Person",
                        desc: "See through your\nexplorer's own eyes",
                        color: Color(hex: "3B82F6")
                    )
                    card(
                        mode: .thirdPerson,
                        icon: "person.fill.viewfinder",
                        title: "Third Person",
                        desc: "Watch your explorer\nfrom above and behind",
                        color: Color(hex: "8B5CF6")
                    )
                }
                .padding(.horizontal, 28)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 30)

                // Start button
                if selected != nil {
                    Button(action: confirm) {
                        HStack(spacing: 10) {
                            Text("Start Adventure")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.black)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.black)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(MOTTheme.gold)
                        .cornerRadius(MOTTheme.radius)
                    }
                    .padding(.horizontal, 32)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer()
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
                appeared = true
            }
        }
    }

    // MARK: - Card

    private func card(mode: CameraMode, icon: String, title: String, desc: String, color: Color) -> some View {
        let isSelected = selected == mode
        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selected = mode }
        }) {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(color.opacity(isSelected ? 0.25 : 0.08))
                        .frame(width: 82, height: 82)
                    Image(systemName: icon)
                        .font(.system(size: 36))
                        .foregroundColor(isSelected ? color : .white.opacity(0.5))
                }
                Text(title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundColor(MOTTheme.textSub)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(color)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 200)
            .background(isSelected ? color.opacity(0.12) : Color.white.opacity(0.05))
            .cornerRadius(MOTTheme.radius + 2)
            .overlay(
                RoundedRectangle(cornerRadius: MOTTheme.radius + 2)
                    .stroke(isSelected ? color : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
            )
            .scaleEffect(isSelected ? 1.03 : 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Action

    private func confirm() {
        guard let mode = selected else { return }
        gm.cameraMode = mode
        UserDefaults.standard.set(true, forKey: "mot.perspectiveChosen_\(username)")
        UserDefaults.standard.set(mode.rawValue, forKey: "mot.cameraMode_\(username)")
        onComplete()
    }
}
