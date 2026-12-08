import SwiftUI

struct ActivityRingsView: View {
    let mindProgress: Double       // 0.0 ... 1.5+
    let bodyProgress: Double
    let disciplineProgress: Double
    var size: CGFloat = 148
    var lineWidth: CGFloat = 14

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animated = false

    private var gap: CGFloat { lineWidth + 4 }

    var body: some View {
        ZStack {
            ringTrack(diameter: size, color: LockinTheme.mindBlue)
            ringArc(diameter: size, progress: animated ? mindProgress : 0, color: LockinTheme.mindBlue)

            ringTrack(diameter: size - gap * 2, color: LockinTheme.bodyGreen)
            ringArc(diameter: size - gap * 2, progress: animated ? bodyProgress : 0, color: LockinTheme.bodyGreen)

            ringTrack(diameter: size - gap * 4, color: LockinTheme.disciplineAmber)
            ringArc(diameter: size - gap * 4, progress: animated ? disciplineProgress : 0, color: LockinTheme.disciplineAmber)
        }
        .frame(width: size, height: size)
        .onAppear {
            if reduceMotion {
                animated = true
            } else {
                withAnimation(.spring(response: 0.9, dampingFraction: 0.82)) {
                    animated = true
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Discipline Activity Rings")
        .accessibilityValue("Mind \(Int(mindProgress * 100)) percent, Body \(Int(bodyProgress * 100)) percent, Discipline \(Int(disciplineProgress * 100)) percent")
    }

    private func ringTrack(diameter: CGFloat, color: Color) -> some View {
        Circle()
            .stroke(color.opacity(0.18), lineWidth: lineWidth)
            .frame(width: diameter, height: diameter)
    }

    private func ringArc(diameter: CGFloat, progress: Double, color: Color) -> some View {
        Circle()
            .trim(from: 0, to: CGFloat(min(max(progress, 0.02), 1.0)))
            .stroke(
                AngularGradient(
                    gradient: Gradient(colors: [color.opacity(0.85), color]),
                    center: .center,
                    startAngle: .degrees(0),
                    endAngle: .degrees(360)
                ),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
            )
            .rotationEffect(.degrees(-90))
            .frame(width: diameter, height: diameter)
    }
}
