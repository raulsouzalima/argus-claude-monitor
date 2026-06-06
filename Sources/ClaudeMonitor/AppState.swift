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
        refresh()
        usbRenderer.start(state: self)
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refresh()
            self?.renderUSB()
        }
    }

    func renderUSB() {
        guard usbRenderer.isConnected else { return }
        Task { @MainActor in
            // Trigger a re-render on the USB display with current state
        }
    }

    func refresh() {
        DispatchQueue.main.async {
            self.isUSBConnected = DisplayService.isUSBMonitorConnected
        }
        DispatchQueue.global(qos: .background).async {
            let stats    = RTKService.fetchStats()
            let commands = RTKService.fetchRecentCommands()
            DispatchQueue.main.async {
                self.rtkStats       = stats
                self.recentCommands = commands
                self.lastUpdated    = Date()
            }
        }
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
