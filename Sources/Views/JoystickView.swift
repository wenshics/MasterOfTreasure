import SwiftUI

struct JoystickView: View {
    @EnvironmentObject var gm: GameManager
    @State private var dragOffset: CGSize = .zero

    private let baseRadius: CGFloat = 55
    private let knobRadius: CGFloat = 26

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: baseRadius * 2, height: baseRadius * 2)
                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1.5))
            Circle()
                .fill(RadialGradient(colors: [MOTTheme.gold, MOTTheme.gold.opacity(0.75)],
                                     center: .center, startRadius: 2, endRadius: knobRadius))
                .frame(width: knobRadius * 2, height: knobRadius * 2)
                .shadow(color: MOTTheme.gold.opacity(0.5), radius: 6)
                .offset(dragOffset)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let drag   = value.translation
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
                    gm.joystickVector = CGVector(dx: cos(angle) * norm, dy: sin(angle) * norm)
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.3)) { dragOffset = .zero }
                    gm.joystickVector = .zero
                }
        )
    }
}
