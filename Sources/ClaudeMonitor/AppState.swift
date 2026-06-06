import ClaudeMonitorKit
import Foundation
import Darwin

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
    private var usageFileSource: DispatchSourceFileSystemObject?
    private var usageFileFD: Int32 = -1

    func startRefreshing() {
        refreshAndThenRenderUSB(firstTime: true)
        startWatchingUsageFile()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refreshAndThenRenderUSB(firstTime: false)
        }
    }

    // Watch ~/.claude/claude_usage_count for writes by the Stop hook
    private func startWatchingUsageFile() {
        // Ensure file exists so we can open it for watching
        let path = ClaudeAIConfig.usageCountFile
        if !FileManager.default.fileExists(atPath: path) {
            try? "0".write(toFile: path, atomically: true, encoding: .utf8)
        }

        let fd = Darwin.open(path, O_EVTONLY)
        guard fd >= 0 else { return }
        usageFileFD = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: .write,
            queue: .main
        )
        source.setEventHandler { [weak self] in
            guard let self else { return }
            self.claudeConfig.reloadFromFile()
            self.usbRenderer.renderNow(state: self)
        }
        source.setCancelHandler { Darwin.close(fd) }
        source.resume()
        usageFileSource = source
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
                    self.usbRenderer.start(state: self)
                } else {
                    self.usbRenderer.renderNow(state: self)
                }
            }
        }
    }

    func refresh() {
        isUSBConnected = DisplayService.isUSBMonitorConnected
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
