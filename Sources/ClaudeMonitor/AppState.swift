import ClaudeMonitorKit
import Foundation

class AppState: ObservableObject {
    @Published var rtkStats = RTKStats()
    @Published var claudeUsage: ClaudeUsage? = nil
    @Published var modelUsage: [ModelUsage] = []
    @Published var isUSBConnected = false
    @Published var lastUpdated = Date()

    let usbRenderer = USBRenderer()

    private var timer: Timer?

    func startRefreshing() {
        refreshAll(firstTime: true)
        // Refresh every 60s — usage and RTK stats both re-fetch
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refreshAll(firstTime: false)
        }
    }

    private func refreshAll(firstTime: Bool) {
        DispatchQueue.global(qos: .background).async {
            let stats  = RTKService.fetchStats()
            let models = ClaudeStatsService.fetchModelUsage()
            DispatchQueue.main.async {
                self.rtkStats    = stats
                self.modelUsage  = models
                self.lastUpdated = Date()
                if firstTime {
                    self.usbRenderer.start(state: self)
                } else {
                    self.usbRenderer.renderNow(state: self)
                }
            }
        }
        Task {
            let usage = await ClaudeUsageService.fetch()
            await MainActor.run {
                if let usage { self.claudeUsage = usage }
                self.usbRenderer.renderNow(state: self)
            }
        }
    }

    func refresh() {
        isUSBConnected = DisplayService.isUSBMonitorConnected
        refreshAll(firstTime: false)
    }

    func refreshDisplayStatus() {
        isUSBConnected = DisplayService.isUSBMonitorConnected
    }
}
