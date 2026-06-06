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
                                ts: String = "2026-06-06T12:00:00.000000+00:00") {
        var db: OpaquePointer?
        sqlite3_open(url.path, &db)
        sqlite3_exec(db, """
            INSERT INTO commands (timestamp, original_cmd, rtk_cmd, input_tokens,
                                  output_tokens, saved_tokens, savings_pct, exec_time_ms)
            VALUES ('\(ts)', '\(cmd)', 'rtk \(cmd)', \(input), 0, \(saved), 0, 0);
            """, nil, nil, nil)
        sqlite3_close(db)
    }

    // MARK: - fetchStats

    @Test func fetchStatsEmptyDbReturnsZero() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.savedTokens == 0)
        #expect(stats.savingsPercent == 0)
    }

    @Test func fetchStatsSumsSavedTokens() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "git diff",   input: 250, saved: 200)
        Self.insert(into: url, cmd: "cargo test", input: 1000, saved: 900)
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(stats.savedTokens == 1100)
    }

    // savings% must match `rtk gain`: saved / input (NOT saved / (input+saved)).
    @Test func fetchStatsComputesSavingsPercentAsSavedOverInput() {
        let url = Self.makeTestDB()
        defer { try? FileManager.default.removeItem(at: url) }
        Self.insert(into: url, cmd: "jest", input: 1000, saved: 800)
        let stats = RTKService.fetchStats(dbPath: url.path)
        #expect(abs(stats.savingsPercent - 80) < 0.1)
    }

    @Test func fetchStatsNonexistentDbReturnsZero() {
        let stats = RTKService.fetchStats(dbPath: "/nonexistent/path.db")
        #expect(stats.savedTokens == 0)
        #expect(stats.savingsPercent == 0)
    }
}
