import ClaudeMonitorKit
import Foundation

class AppState: ObservableObject {
    @Published var rtkStats = RTKStats()
    @Published var claudeUsage: ClaudeUsage? = nil
    @Published var modelUsage: [ModelUsage] = []
    @Published var isUSBConnected = false
    @Published var lastUpdated = Date()

    let usbRenderer = USBRenderer()

    private var localTimer: Timer?
    private var usageTimer: Timer?

    func startRefreshing() {
        refreshLocal(firstTime: true)
        fetchUsage()
        // Local stats (RTK + model tokens) are cheap files — refresh + render every 60s.
        localTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refreshLocal(firstTime: false)
        }
        // Claude.ai usage is a rate-limited API and changes slowly — poll every 5 min.
        usageTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            self?.fetchUsage()
        }
    }

    private func refreshLocal(firstTime: Bool) {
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
    }

    private func fetchUsage() {
        Task {
            let usage = await ClaudeUsageService.fetch()
            await MainActor.run {
                if let usage {
                    self.claudeUsage = usage
                    self.usbRenderer.renderNow(state: self)
                }
            }
        }
    }

    func refresh() {
        isUSBConnected = DisplayService.isUSBMonitorConnected
        refreshLocal(firstTime: false)
    }

    func refreshDisplayStatus() {
        isUSBConnected = DisplayService.isUSBMonitorConnected
    }
}
