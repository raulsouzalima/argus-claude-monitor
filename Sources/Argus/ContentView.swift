import ClaudeMonitorKit
import SwiftUI

// Mac-window mirror of what renders on the USB display, plus connection status.
struct ContentView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 6) {
                Circle()
                    .fill(state.isUSBConnected ? Color.cmGreen : Color.cmOrange)
                    .frame(width: 7, height: 7)
                Text(state.isUSBConnected
                     ? "USB Monitor Connected"
                     : "USB Monitor Not Detected")
                    .font(.system(size: 11))
                    .foregroundColor(state.isUSBConnected ? .cmGreen : .cmOrange)
                Spacer()
                Text("Updated \(state.lastUpdated, style: .relative) ago")
                    .font(.system(size: 10))
                    .foregroundColor(.cmGray)
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)

            CompactDashboardView(snapshot: DashboardSnapshot.from(state))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1)))

            Spacer(minLength: 0)
        }
        .frame(minWidth: 520, minHeight: 420)
        .background(Color(red: 0.04, green: 0.04, blue: 0.04))
        .onAppear { state.refresh() }
    }
}
