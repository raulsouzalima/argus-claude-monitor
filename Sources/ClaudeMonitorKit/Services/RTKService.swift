import Foundation
import SQLite3


public struct RTKService {
    public static var defaultDBPath: String {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return support.appendingPathComponent("rtk/history.db").path
    }

    public static func fetchStats(dbPath: String = defaultDBPath) -> RTKStats {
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

        // savings% matches `rtk gain`: saved / input (input = original token count).
        let sql = "SELECT COALESCE(SUM(input_tokens),0), COALESCE(SUM(saved_tokens),0) FROM commands"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            if sqlite3_step(stmt) == SQLITE_ROW {
                let input = Int(sqlite3_column_int(stmt, 0))
                stats.savedTokens = Int(sqlite3_column_int(stmt, 1))
                stats.savingsPercent = input > 0 ? Double(stats.savedTokens) / Double(input) * 100 : 0
            }
            sqlite3_finalize(stmt)
        }

        return stats
    }
}
