import SwiftUI

struct AvatarCreatorView: View {
    @EnvironmentObject var gm: GameManager
    @Environment(\.dismiss) private var dismiss

    private let skinTones  = ["F5C842", "FDBCB4", "D4956A", "A0522D", "704214", "F5DEB3"]
    private let bodyColors = ["4F46E5", "DC2626", "059669", "D97706", "7C3AED", "0EA5E9", "EC4899", "111827"]
    private let hairColors = ["1E293B", "F59E0B", "DC2626", "FFFFFF", "8B4513", "4A4A4A", "FFA500", "C0C0C0"]

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "12141E").ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        avatarPreview
                        nameField
                        colorSection(title: "Skin Tone",  colors: skinTones,  selected: gm.player.avatar.skinTone)  { gm.player.avatar.skinTone  = $0 }
                        colorSection(title: "Body Color", colors: bodyColors, selected: gm.player.avatar.bodyColor) { gm.player.avatar.bodyColor = $0 }
                        colorSection(title: "Hair Color", colors: hairColors, selected: gm.player.avatar.hairColor) { gm.player.avatar.hairColor = $0 }
                        hairStyleSection
                        accessorySection
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Customize Avatar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { dismiss() }.foregroundColor(MOTTheme.gold)
                }
            }
        }
    }

    // MARK: - Live Preview
    private var avatarPreview: some View {
        ZStack {
            Circle()
                .fill(Color(hex: "1C1F2E"))
                .frame(width: 130, height: 130)

            Circle()
                .fill(Color(hex: gm.player.avatar.skinTone))
                .frame(width: 80, height: 80)
                .overlay(Circle().stroke(Color(hex: gm.player.avatar.bodyColor), lineWidth: 7))

            if gm.player.avatar.hairStyle != .bald {
                Circle()
                    .fill(Color(hex: gm.player.avatar.hairColor))
                    .frame(width: 80, height: 40)
                    .offset(y: -20)
                    .clipShape(Circle().offset(y: -20))
            }

            HStack(spacing: 12) {
                Circle().fill(.black).frame(width: 10, height: 10)
                Circle().fill(.black).frame(width: 10, height: 10)
            }
            .offset(y: 5)

            if gm.player.avatar.accessory != .none {
                Text(gm.player.avatar.accessory.emoji)
                    .font(.system(size: 32))
                    .offset(y: -52)
            }
        }
        .frame(width: 150, height: 150)
        .background(
            RoundedRectangle(cornerRadius: 20).fill(MOTTheme.surface)
        )
    }

    // MARK: - Name Field
    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Name")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(MOTTheme.textSub)
            TextField("Explorer", text: $gm.player.avatar.name)
                .font(.system(size: 16))
                .foregroundColor(.white)
                .padding(12)
                .background(MOTTheme.surface)
                .cornerRadius(10)
        }
    }

    // MARK: - Color Section
    private func colorSection(title: String, colors: [String], selected: String,
                               onSelect: @escaping (String) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(MOTTheme.textSub)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                ForEach(colors, id: \.self) { hex in
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(hex == selected ? MOTTheme.gold : Color.clear, lineWidth: 3))
                        .onTapGesture { onSelect(hex) }
                }
            }
        }
        .padding(16)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    // MARK: - Hair Style
    private var hairStyleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Hair Style")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(MOTTheme.textSub)
            HStack(spacing: 10) {
                ForEach(Avatar.HairStyle.allCases, id: \.self) { style in
                    Button(action: { gm.player.avatar.hairStyle = style }) {
                        Text(style.label)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(gm.player.avatar.hairStyle == style ? .black : .white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(gm.player.avatar.hairStyle == style ? MOTTheme.gold : Color.white.opacity(0.1))
                            .cornerRadius(20)
                    }
                }
            }
        }
        .padding(16)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }

    // MARK: - Accessory
    private var accessorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Accessory")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(MOTTheme.textSub)
            HStack(spacing: 10) {
                ForEach(Avatar.AvatarAccessory.allCases, id: \.self) { acc in
                    Button(action: { gm.player.avatar.accessory = acc }) {
                        VStack(spacing: 4) {
                            Text(acc == .none ? "✕" : acc.emoji)
                                .font(.system(size: 24))
                            Text(acc.label)
                                .font(.system(size: 11))
                                .foregroundColor(gm.player.avatar.accessory == acc ? .black : MOTTheme.textSub)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(gm.player.avatar.accessory == acc ? MOTTheme.gold : Color.white.opacity(0.08))
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(16)
        .background(MOTTheme.surface)
        .cornerRadius(MOTTheme.radius)
    }
}
