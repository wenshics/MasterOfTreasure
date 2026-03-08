import SwiftUI

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch h.count {
        case 3: (a,r,g,b) = (255,(int>>8)*17,(int>>4 & 0xF)*17,(int & 0xF)*17)
        case 6: (a,r,g,b) = (255,int>>16,int>>8 & 0xFF,int & 0xFF)
        case 8: (a,r,g,b) = (int>>24,int>>16 & 0xFF,int>>8 & 0xFF,int & 0xFF)
        default:(a,r,g,b) = (255,120,120,120)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

enum MOTTheme {
    // Map palette
    static let grassDark   = Color(hex: "2E6B1E")
    static let grassLight  = Color(hex: "3A8026")
    static let dirtBrown   = Color(hex: "8B6347")
    static let pathTan     = Color(hex: "C8A96E")

    // UI palette
    static let gold        = Color(hex: "F59E0B")
    static let goldLight   = Color(hex: "FCD34D")
    static let crimson     = Color(hex: "DC2626")
    static let heartRed    = Color(hex: "EF4444")
    static let hudBg       = Color.black.opacity(0.55)
    static let cardBg      = Color(hex: "1C1F2E")
    static let surface     = Color(hex: "252840")
    static let textPrimary = Color.white
    static let textSub     = Color(hex: "94A3B8")

    // Game entities
    static let chestBrown   = Color(hex: "92400E")
    static let chestGold    = Color(hex: "F59E0B")
    static let predatorRed  = Color(hex: "B91C1C")
    static let predatorDark = Color(hex: "7F1D1D")

    // Corner radius
    static let radius: CGFloat = 14
    static let pill:   CGFloat = 100
}

struct HUDPill: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(MOTTheme.hudBg)
            .cornerRadius(MOTTheme.pill)
    }
}

extension View {
    func hudPill() -> some View { modifier(HUDPill()) }
}

struct GoldButton: ButtonStyle {
    var disabled: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: MOTTheme.radius)
                    .fill(disabled ? Color.gray.opacity(0.4) : MOTTheme.gold)
                    .scaleEffect(configuration.isPressed ? 0.97 : 1)
            )
            .contentShape(Rectangle())
        .animation(.spring(response: 0.2), value: configuration.isPressed)
    }
}
