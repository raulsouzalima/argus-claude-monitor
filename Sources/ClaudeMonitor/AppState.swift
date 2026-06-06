import ClaudeMonitorKit
import Foundation

class AppState: ObservableObject {
    @Published var rtkStats = RTKStats()
    @Published var recentCommands: [RTKCommand] = []
    @Published var anthropicRateLimit: AnthropicRateLimit? = nil
    @Published var isCheckingAPI = false
    @Published var isUSBConnected = false
    @Published var lastUpdated = Date()

    let claudeConfig = ClaudeAIConfig()
    let usbRenderer  = USBRenderer()

    private var timer: Timer?

    func startRefreshing() {
        // Load data first, then start USB renderer once data is ready
        refreshAndThenRenderUSB(firstTime: true)
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refreshAndThenRenderUSB(firstTime: false)
        }
    }

    private func refreshAndThenRenderUSB(firstTime: Bool) {
        DispatchQueue.global(qos: .background).async {
            let stats    = RTKService.fetchStats()
            let commands = RTKService.fetchRecentCommands()
            DispatchQueue.main.async {
                self.rtkStats       = stats
                self.recentCommands = commands
                self.lastUpdated    = Date()

                if firstTime {
                    // Start renderer after data is populated
                    self.usbRenderer.start(state: self)
                } else {
                    self.usbRenderer.renderNow(state: self)
                }
            }
        }
    }

    func refresh() {
        DispatchQueue.main.async {
            self.isUSBConnected = DisplayService.isUSBMonitorConnected
        }
        refreshAndThenRenderUSB(firstTime: false)
    }

    func refreshDisplayStatus() {
        isUSBConnected = DisplayService.isUSBMonitorConnected
    }

    func checkAnthropicRateLimits() {
        let key = claudeConfig.anthropicAPIKey
        guard !key.isEmpty else { return }
        isCheckingAPI = true
        Task {
            let result = await AnthropicService.fetchRateLimits(apiKey: key)
            await MainActor.run {
                self.anthropicRateLimit = result
                self.isCheckingAPI = false
            }
        }
    }
}
