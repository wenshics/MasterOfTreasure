import SwiftUI

enum JoystickMode { case movement, turning }

struct JoystickView: View {
    @EnvironmentObject var gm: GameManager
    var mode: JoystickMode = .movement
    @State private var dragOffset: CGSize = .zero

    private let baseRadius: CGFloat = 55
    private let knobRadius: CGFloat = 26

    private var knobColor: Color {
        mode == .movement ? MOTTheme.gold : Color(hex: "60A5FA")
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: baseRadius * 2, height: baseRadius * 2)
                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1.5))
            Circle()
                .fill(RadialGradient(colors: [knobColor, knobColor.opacity(0.75)],
                                     center: .center, startRadius: 2, endRadius: knobRadius))
                .frame(width: knobRadius * 2, height: knobRadius * 2)
                .shadow(color: knobColor.opacity(0.5), radius: 6)
                .offset(dragOffset)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    var drag = value.translation
                    if mode == .turning { drag.height = 0 }   // horizontal-only for turning

                    let mag    = sqrt(drag.width * drag.width + drag.height * drag.height)
                    let maxMag = baseRadius - knobRadius

                    if mag <= maxMag {
                        dragOffset = drag
                    } else {
                        let scale  = maxMag / mag
                        dragOffset = CGSize(width: drag.width * scale, height: drag.height * scale)
                    }

                    let norm  = maxMag > 0 ? min(mag, maxMag) / maxMag : 0
                    let angle = atan2(dragOffset.height, dragOffset.width)
                    let vec   = CGVector(dx: cos(angle) * norm, dy: sin(angle) * norm)

                    switch mode {
                    case .movement: gm.joystickVector = vec
                    case .turning:  gm.turnVector     = vec
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.3)) { dragOffset = .zero }
                    switch mode {
                    case .movement: gm.joystickVector = .zero
                    case .turning:  gm.turnVector     = .zero
                    }
                }
        )
    }
}
