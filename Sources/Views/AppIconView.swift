import SwiftUI

/// Render this view at 1024×1024 to export the App Store icon.
struct AppIconView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "1A0E3C"), Color(hex: "0A0818")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Color(hex: "C89A00").opacity(0.35), Color.clear],
                center: .center, startRadius: 60, endRadius: 280
            )
            ForEach(sparkles, id: \.id) { s in
                StarShape()
                    .fill(Color(hex: "FFD700").opacity(s.opacity))
                    .frame(width: s.size, height: s.size)
                    .offset(x: s.x, y: s.y)
            }
            VStack(spacing: 0) {
                TreasureChestIcon().frame(width: 420, height: 320)
                CoinArc().frame(width: 380, height: 80).offset(y: -20)
            }
            .offset(y: -20)
        }
        .frame(width: 1024, height: 1024)
        .clipShape(RoundedRectangle(cornerRadius: 220))
    }

    private var sparkles: [Sparkle] {
        [
            Sparkle(id: 0, x: -340, y: -360, size: 28, opacity: 0.9),
            Sparkle(id: 1, x:  300, y: -300, size: 20, opacity: 0.7),
            Sparkle(id: 2, x: -280, y:  300, size: 16, opacity: 0.6),
            Sparkle(id: 3, x:  360, y:  250, size: 22, opacity: 0.8),
            Sparkle(id: 4, x:  -80, y: -420, size: 12, opacity: 0.5),
            Sparkle(id: 5, x:  160, y: -420, size: 14, opacity: 0.6),
            Sparkle(id: 6, x: -380, y:   60, size: 10, opacity: 0.4),
            Sparkle(id: 7, x:  400, y:  -60, size: 12, opacity: 0.5),
        ]
    }
}

struct Sparkle { let id: Int; let x: CGFloat; let y: CGFloat; let size: CGFloat; let opacity: Double }

struct TreasureChestIcon: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width; let h = geo.size.height
            let gold = Color(hex: "FFD700"); let amber = Color(hex: "C89A00")
            let dark = Color(hex: "3B1A00"); let wood  = Color(hex: "7B4A1A"); let woodL = Color(hex: "A0622A")
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(colors: [woodL, wood], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.92, height: h * 0.38).offset(y: -h * 0.30)
                RoundedRectangle(cornerRadius: 4).fill(amber)
                    .frame(width: w * 0.88, height: h * 0.10).offset(y: -h * 0.30)
                RoundedRectangle(cornerRadius: 12)
                    .fill(LinearGradient(colors: [wood, dark], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.92, height: h * 0.52).offset(y: h * 0.10)
                Rectangle().fill(amber).frame(width: w * 0.92, height: h * 0.10).offset(y: h * 0.10)
                ForEach([-1, 1], id: \.self) { side in
                    Rectangle().fill(amber).frame(width: h * 0.06, height: h * 0.52)
                        .offset(x: CGFloat(side) * w * 0.28, y: h * 0.10)
                }
                RoundedRectangle(cornerRadius: 8).fill(gold)
                    .frame(width: w * 0.15, height: h * 0.20).offset(y: h * 0.10)
                Circle().fill(dark).frame(width: w * 0.07, height: w * 0.07).offset(y: h * 0.07)
                Rectangle().fill(dark).frame(width: w * 0.03, height: h * 0.07).offset(y: h * 0.13)
                ForEach(spillCoins, id: \.id) { c in
                    Circle()
                        .fill(LinearGradient(colors: [gold, amber], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: c.size, height: c.size)
                        .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 1))
                        .offset(x: c.x * w / 420, y: c.y * h / 320 - h * 0.12)
                }
            }
        }
    }
    private var spillCoins: [SpillCoin] {
        [SpillCoin(id:0,x:-60,y:-200,size:36),SpillCoin(id:1,x:0,y:-220,size:42),
         SpillCoin(id:2,x:65,y:-200,size:34),SpillCoin(id:3,x:-30,y:-240,size:28),SpillCoin(id:4,x:35,y:-245,size:24)]
    }
}

struct SpillCoin { let id: Int; let x: CGFloat; let y: CGFloat; let size: CGFloat }

struct CoinArc: View {
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { i in
                let scale: CGFloat = i == 3 ? 1.3 : (i == 2 || i == 4 ? 1.1 : 0.85)
                Circle()
                    .fill(LinearGradient(colors: [Color(hex:"FFD700"),Color(hex:"C89A00")],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 38 * scale, height: 38 * scale)
                    .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
            }
        }
    }
}

struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX; let cy = rect.midY
        let r = min(rect.width, rect.height) / 2; let inner = r * 0.38
        for i in 0..<8 {
            let angle  = CGFloat(i) * .pi / 4 - .pi / 2
            let radius = i.isMultiple(of: 2) ? r : inner
            let x = cx + cos(angle) * radius; let y = cy + sin(angle) * radius
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
            else       { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath(); return path
    }
}

#Preview {
    AppIconView().frame(width: 512, height: 512)
}
