import SwiftUI

struct MeterBar: View {
    var value: Double  // 0–1
    var color: Color = .green
    var height: CGFloat = 8

    private var safeValue: Double { min(1, max(0, value)) }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08)).frame(height: height)
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * safeValue, height: height)
                    .animation(.easeInOut(duration: 0.6), value: safeValue)
            }
        }
        .frame(height: height)
    }
}

extension Color {
    static let cmGreen  = Color(red: 0.0,  green: 1.0,  blue: 0.53)
    static let cmOrange = Color(red: 1.0,  green: 0.55, blue: 0.0)
    static let cmRed    = Color(red: 1.0,  green: 0.2,  blue: 0.2)
    static let cmBlue   = Color(red: 0.0,  green: 0.55, blue: 1.0)
    static let cmGray   = Color(red: 0.4,  green: 0.4,  blue: 0.4)
    static let cmCard   = Color(red: 0.07, green: 0.07, blue: 0.07)
}
