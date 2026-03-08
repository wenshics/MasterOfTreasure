import SwiftUI

struct LevelSelectView: View {
    @EnvironmentObject var gm: GameManager
    let onComplete: () -> Void

    @State private var selected: Int? = nil
    @State private var appeared = false

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "070010"), Color(hex: "150028"), Color(hex: "070010")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 8) {
                    Text("Choose Starting Level")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("You can start from any level you've reached.")
                        .font(.system(size: 14))
                        .foregroundColor(MOTTheme.textSub)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 52)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 20)

                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(1...100, id: \.self) { level in
                            levelCell(level)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 120)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 30)
            }

            // Confirm button pinned at bottom
            VStack {
                Spacer()
                if let level = selected {
                    Button(action: { confirm(level: level) }) {
                        HStack(spacing: 10) {
                            Text("Start at Level \(level)")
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
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .onAppear {
            selected = gm.currentLevel
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
                appeared = true
            }
        }
    }

    private func levelCell(_ level: Int) -> some View {
        let isUnlocked = level <= gm.maxLevel
        let isSelected = selected == level
        let isCurrent  = level == gm.currentLevel

        return Button(action: {
            guard isUnlocked else { return }
            withAnimation(.spring(response: 0.25)) { selected = level }
        }) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(isSelected ? MOTTheme.gold.opacity(0.25) : Color.white.opacity(isUnlocked ? 0.07 : 0.03))
                        .frame(width: 52, height: 52)
                    if isUnlocked {
                        Text("\(level)")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundColor(isSelected ? MOTTheme.gold : .white.opacity(0.8))
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.white.opacity(0.2))
                    }
                }
                if isCurrent {
                    Text("Current")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(MOTTheme.gold)
                        .cornerRadius(4)
                } else {
                    Text(isUnlocked ? "\(level)" : "")
                        .font(.system(size: 10))
                        .foregroundColor(.clear)
                }
            }
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(
                isSelected ? MOTTheme.gold.opacity(0.12)
                : Color.white.opacity(isUnlocked ? 0.05 : 0.02)
            )
            .cornerRadius(MOTTheme.radius)
            .overlay(
                RoundedRectangle(cornerRadius: MOTTheme.radius)
                    .stroke(
                        isSelected ? MOTTheme.gold : Color.white.opacity(isUnlocked ? 0.1 : 0.04),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
            .scaleEffect(isSelected ? 1.04 : 1)
            .opacity(isUnlocked ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
    }

    private func confirm(level: Int) {
        gm.startFromLevel(level)
        onComplete()
    }
}
