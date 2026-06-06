import ClaudeMonitorKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HeaderView()
                    .padding(.top, 4)

                HStack(alignment: .top, spacing: 14) {
                    RTKSavingsCard()
                    ClaudeAICard()
                }

                AnthropicCard()

                RecentActivityCard()

                HStack {
                    Spacer()
                    Text("Updated \(state.lastUpdated, style: .relative) ago")
                        .font(.system(size: 10))
                        .foregroundColor(.cmGray.opacity(0.5))
                }
            }
            .padding(20)
        }
        .background(Color(red: 0.04, green: 0.04, blue: 0.04))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { state.refresh() }
    }
}
