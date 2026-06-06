import SwiftUI

// A drawn approximation of the Claude "spark" mark: tapered rays radiating
// from a center point. Vector-based so it stays crisp when rendered to the
// USB display via ImageRenderer.
struct ClaudeMark: View {
    var size: CGFloat = 20
    var color: Color = .cmClay
    private let rayCount = 12

    var body: some View {
        ZStack {
            ForEach(0..<rayCount, id: \.self) { i in
                Capsule()
                    .fill(color)
                    .frame(width: size * 0.13, height: size)
                    .rotationEffect(.degrees(Double(i) * 360.0 / Double(rayCount)))
            }
        }
        .frame(width: size, height: size)
    }
}
