import Foundation
import Testing
import SQLite3
@testable import ClaudeMonitorKit

@Suite struct RTKServiceTests {

    // MARK: - DB Helpers

    private static func makeTestDB() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("test-rtk-\(UUID().uuidString).db")
        var db: OpaquePointer?
        sqlite3_open(url.path, &db)
        sqlite3_exec(db, """
            CREATE TABLE commands (
                id INTEGER PRIMARY KEY,
                timestamp TEXT NOT NULL,
                original_cmd TEXT NOT NULL,
                rtk_cmd TEXT NOT NULL,
                input_tokens INTEGER NOT NULL,
                output_tokens INTEGER NOT NULL,
                saved_tokens INTEGER NOT NULL,
                savings_pct REAL NOT NULL,
                exec_time_ms INTEGER DEFAULT 0,
                project_path TEXT DEFAULT ''
            );
            """, nil, nil, nil)
        sqlite3_close(db)
        return url
    }

    private static func insert(into url: URL, cmd: String, input: Int, saved: Int,
                                pct: Double, execMs: Int = 0,
                                ts: String = "2026-06-06T12:00:00.000000+00:00") {
        var db: OpaquePointer?
        sqlite3_open(url.path, &db)
        sqlite3_exec(db, """
            INSERT INTO commands (timestamp, original_cmd, rtk_cmd, input_tokens,
                                  output_tokens, saved_tokens, savings_pct, exec_time_ms)
            VALUES ('\(ts)', '\(cmd)', 'rtk \(cmd)', \(input), 0, \(saved), \(pct), \(execMs));
            """, nil, nil, nil)
        sqlite3_close(db)
    }

    // MARK: - fetchStats

    @Test func fetchStatsEmptyDbReturnsZero() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.totalCommands == 0)
        #expect(stats.savedTokens == 0)
        #expect(stats.savingsPercent == 0)
    }

    @Test func fetchStatsCountsCommands() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "git status", input: 100, saved: 50, pct: 50)
        Self.insert(into: url, cmd: "git log",    input: 200, saved: 100, pct: 50)
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.totalCommands == 2)
    }

    @Test func fetchStatsSumsSavedTokens() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "git diff",   input: 50,  saved: 200, pct: 80)
        Self.insert(into: url, cmd: "cargo test", input: 100, saved: 900, pct: 90)
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.savedTokens == 1100)
    }

    @Test func fetchStatsComputesSavingsPercent() {
        // saved=800 input=200 → total=1000 → 80%
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "jest", input: 200, saved: 800, pct: 80)
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(abs(stats.savingsPercent - 80) < 0.1)
    }

    @Test func fetchStatsSumsExecTime() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "a", input: 10, saved: 10, pct: 50, execMs: 500)
        Self.insert(into: url, cmd: "b", input: 10, saved: 10, pct: 50, execMs: 1500)
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.totalExecTimeMs == 2000)
    }

    @Test func fetchStatsTodaySeparatedFromAll() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        let todayTS = ISO8601DateFormatter().string(from: Date())
        Self.insert(into: url, cmd: "new", input: 100, saved: 100, pct: 50, ts: todayTS)
        Self.insert(into: url, cmd: "old", input: 100, saved: 100, pct: 50,
                    ts: "2020-01-01T00:00:00.000000+00:00")
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.totalCommands == 2)
        #expect(stats.todayCommands == 1)
        #expect(stats.todaySavedTokens == 100)
    }

    // MARK: - fetchRecentCommands

    @Test func fetchRecentCommandsEmptyDb() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        let commands = RTKService.fetchRecentCommands(dbPath: url.path)
        #expect(commands.isEmpty)
    }

    @Test func fetchRecentCommandsReverseChronological() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "first",  input: 10, saved: 5, pct: 50,
                    ts: "2026-06-06T10:00:00.000000+00:00")
        Self.insert(into: url, cmd: "second", input: 10, saved: 5, pct: 50,
                    ts: "2026-06-06T11:00:00.000000+00:00")
        let commands = RTKService.fetchRecentCommands(dbPath: url.path)
        #expect(commands.first?.originalCmd == "second")
        #expect(commands.last?.originalCmd  == "first")
    }

    @Test func fetchRecentCommandsRespectsLimit() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        for i in 0..<20 {
            Self.insert(into: url, cmd: "cmd-\(i)", input: 10, saved: 5, pct: 50)
        }
        let commands = RTKService.fetchRecentCommands(limit: 5, dbPath: url.path)
        #expect(commands.count == 5)
    }

    @Test func fetchRecentCommandsParsesFields() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "vitest", input: 1000, saved: 9000, pct: 90, execMs: 250)
        let cmd = RTKService.fetchRecentCommands(dbPath: url.path).first!
        #expect(cmd.originalCmd == "vitest")
        #expect(cmd.savedTokens == 9000)
        #expect(abs(cmd.savingsPercent - 90) < 0.01)
        #expect(cmd.execTimeMs == 250)
    }

    @Test func fetchRecentCommandsNonexistentDb() {
        let commands = RTKService.fetchRecentCommands(dbPath: "/nonexistent/path.db")
        #expect(commands.isEmpty)
    }
}
