import Foundation
import SQLite3

private extension String {
    public func appendLine(to path: String) throws {
        let data = (self).data(using: .utf8)!
        let url = URL(fileURLWithPath: path)
        if FileManager.default.fileExists(atPath: path),
           let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            handle.closeFile()
        } else {
            try data.write(to: url)
        }
    }
}

public struct RTKService {
    public static var defaultDBPath: String {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return support.appendingPathComponent("rtk/history.db").path
    }

    public static func fetchStats(dbPath: String = defaultDBPath) -> RTKStats {
        NSLog("RTKService.fetchStats ENTER dbPath=%@", dbPath)
        var db: OpaquePointer?
        // DB is in WAL mode — SQLITE_OPEN_READONLY can't attach to the WAL from a
        // second process. Open READWRITE (WAL allows concurrent readers+writers);
        // we only issue SELECTs so nothing is written.
        let openRC = sqlite3_open_v2(dbPath, &db, SQLITE_OPEN_READWRITE, nil)
        defer { sqlite3_close(db) }

        guard openRC == SQLITE_OK else {
            NSLog("RTKService.fetchStats OPEN FAILED rc=%d path=%@ err=%@",
                  openRC, dbPath, String(cString: sqlite3_errmsg(db)))
            return RTKStats()
        }

        var stats = RTKStats()
        var stmt: OpaquePointer?

        let totalSQL = """
            SELECT COUNT(*),
                   COALESCE(SUM(input_tokens),0),
                   COALESCE(SUM(output_tokens),0),
                   COALESCE(SUM(saved_tokens),0),
                   COALESCE(SUM(exec_time_ms),0)
            FROM commands
            """
        if sqlite3_prepare_v2(db, totalSQL, -1, &stmt, nil) == SQLITE_OK {
            if sqlite3_step(stmt) == SQLITE_ROW {
                stats.totalCommands   = Int(sqlite3_column_int(stmt, 0))
                stats.inputTokens     = Int(sqlite3_column_int(stmt, 1))
                stats.outputTokens    = Int(sqlite3_column_int(stmt, 2))
                stats.savedTokens     = Int(sqlite3_column_int(stmt, 3))
                stats.totalExecTimeMs = sqlite3_column_int64(stmt, 4)
            }
            sqlite3_finalize(stmt)
        }

        let totalTokens = stats.inputTokens + stats.savedTokens
        stats.savingsPercent = totalTokens > 0 ? Double(stats.savedTokens) / Double(totalTokens) * 100 : 0

        NSLog("RTKService.fetchStats: cmds=%d saved=%d path=%@", stats.totalCommands, stats.savedTokens, dbPath)

        let todayISO = Calendar.current.startOfDay(for: Date()).ISO8601Format()
        let todaySQL = "SELECT COUNT(*), COALESCE(SUM(saved_tokens),0) FROM commands WHERE timestamp >= '\(todayISO)'"
        if sqlite3_prepare_v2(db, todaySQL, -1, &stmt, nil) == SQLITE_OK {
            if sqlite3_step(stmt) == SQLITE_ROW {
                stats.todayCommands    = Int(sqlite3_column_int(stmt, 0))
                stats.todaySavedTokens = Int(sqlite3_column_int(stmt, 1))
            }
            sqlite3_finalize(stmt)
        }

        return stats
    }

    public static func fetchRecentCommands(limit: Int = 15,
                                    dbPath: String = defaultDBPath) -> [RTKCommand] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbPath, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_close(db) }

        let sql = """
            SELECT id, timestamp, original_cmd, saved_tokens, savings_pct, exec_time_ms
            FROM commands
            ORDER BY timestamp DESC
            LIMIT \(limit)
            """
        var stmt: OpaquePointer?
        var commands: [RTKCommand] = []

        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            let isoParser = ISO8601DateFormatter()
            isoParser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

            while sqlite3_step(stmt) == SQLITE_ROW {
                let id     = Int(sqlite3_column_int(stmt, 0))
                let tsStr  = String(cString: sqlite3_column_text(stmt, 1))
                let cmd    = String(cString: sqlite3_column_text(stmt, 2))
                let saved  = Int(sqlite3_column_int(stmt, 3))
                let pct    = sqlite3_column_double(stmt, 4)
                let execMs = Int(sqlite3_column_int(stmt, 5))
                let ts     = isoParser.date(from: tsStr) ?? Date()
                commands.append(RTKCommand(id: id, timestamp: ts, originalCmd: cmd,
                                           savedTokens: saved, savingsPercent: pct, execTimeMs: execMs))
            }
            sqlite3_finalize(stmt)
        }

        return commands
    }
}
