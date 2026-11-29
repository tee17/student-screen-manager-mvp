import Foundation
import SQLite3

final class SQLiteStore {
    private let databaseURL: URL
    private let queue = DispatchQueue(label: "StudentScreenManagerMac.SQLiteStore")
    private var initialized = false

    init(databaseURL: URL) {
        self.databaseURL = databaseURL
    }

    func initialize() {
        queue.sync {
            guard !initialized else { return }
            _ = AppInfo.ensureUsableDirectory(databaseURL.deletingLastPathComponent())
            guard let db = openDatabase() else {
                fatalError("Unable to open SQLite database at \(databaseURL.path)")
            }
            defer { sqlite3_close(db) }

            execute(db, """
            CREATE TABLE IF NOT EXISTS app_settings (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS runtime_state (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS question_bank (
                id TEXT PRIMARY KEY,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS usage_events (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS unlock_attempts (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS parent_overrides (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS admin_audit_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS eye_care_tips (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS usage_sessions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS daily_summaries (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                payload TEXT NOT NULL
            );
            """)
            execute(db, """
            CREATE TABLE IF NOT EXISTS app_meta (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            );
            """)

            seedDefaults(db)
            initialized = true
        }
    }

    func loadSettings() -> AppSettings {
        initialize()
        return queue.sync {
            guard let db = openDatabase() else { return PolicyCatalog.defaultSettings() }
            defer { sqlite3_close(db) }
            if let payload = scalar(db, "SELECT payload FROM app_settings WHERE id = 1;"),
               let data = payload.data(using: .utf8),
               let settings = try? JSONDecoder().decode(AppSettings.self, from: data) {
                return settings
            }
            return PolicyCatalog.defaultSettings()
        }
    }

    func saveSettings(_ settings: AppSettings) {
        initialize()
        queue.sync {
            guard let db = openDatabase(),
                  let data = try? JSONEncoder().encode(settings),
                  let payload = String(data: data, encoding: .utf8)
            else { return }
            defer { sqlite3_close(db) }
            execute(db, "INSERT OR REPLACE INTO app_settings(id, payload) VALUES(1, ?);", [payload])
        }
    }

    func loadRuntime(defaults settings: AppSettings) -> RuntimeState {
        initialize()
        return queue.sync {
            guard let db = openDatabase() else { return PolicyCatalog.defaultRuntime(settings: settings) }
            defer { sqlite3_close(db) }
            if let payload = scalar(db, "SELECT payload FROM runtime_state WHERE id = 1;"),
               let data = payload.data(using: .utf8),
               let runtime = try? JSONDecoder().decode(RuntimeState.self, from: data) {
                return runtime
            }
            return PolicyCatalog.defaultRuntime(settings: settings)
        }
    }

    func saveRuntime(_ runtime: RuntimeState) {
        initialize()
        queue.sync {
            guard let db = openDatabase(),
                  let data = try? JSONEncoder().encode(runtime),
                  let payload = String(data: data, encoding: .utf8)
            else { return }
            defer { sqlite3_close(db) }
            execute(db, "INSERT OR REPLACE INTO runtime_state(id, payload) VALUES(1, ?);", [payload])
        }
    }

    func loadQuestions() -> [QuestionItem] {
        initialize()
        return queue.sync {
            guard let db = openDatabase() else { return [] }
            defer { sqlite3_close(db) }
            return queryStrings(db, "SELECT payload FROM question_bank ORDER BY id;").compactMap { payload in
                guard let data = payload.data(using: .utf8) else { return nil }
                return try? JSONDecoder().decode(QuestionItem.self, from: data)
            }
        }
    }

    func addUsageEvent(_ event: UsageEvent) {
        insertPayload(table: "usage_events", event)
    }

    func addUnlockAttempt(_ attempt: UnlockAttempt) {
        insertPayload(table: "unlock_attempts", attempt)
    }

    func addParentOverride(_ override: ParentOverride) {
        insertPayload(table: "parent_overrides", override)
    }

    func addAdminAuditLog(_ log: AdminAuditLog) {
        insertPayload(table: "admin_audit_logs", log)
    }

    func loadRecentAuditLogs(limit: Int) -> [AdminAuditLog] {
        loadPayloads(table: "admin_audit_logs", limit: limit)
    }

    func addUsageSession(_ session: UsageSession) {
        insertPayload(table: "usage_sessions", session)
    }

    func loadRecentSessions(limit: Int) -> [UsageSession] {
        loadPayloads(table: "usage_sessions", limit: limit)
    }

    func addDailySummary(_ summary: DailySummary) {
        insertPayload(table: "daily_summaries", summary)
    }

    func loadRecentDailySummaries(limit: Int) -> [DailySummary] {
        loadPayloads(table: "daily_summaries", limit: limit)
    }

    func loadRecentEvents(limit: Int) -> [UsageEvent] {
        loadPayloads(table: "usage_events", limit: limit)
    }

    func loadRecentAttempts(limit: Int) -> [UnlockAttempt] {
        loadPayloads(table: "unlock_attempts", limit: limit)
    }

    private func insertPayload<T: Encodable>(table: String, _ value: T) {
        initialize()
        queue.sync {
            guard let db = openDatabase(),
                  let data = try? JSONEncoder().encode(value),
                  let payload = String(data: data, encoding: .utf8)
            else { return }
            defer { sqlite3_close(db) }
            execute(db, "INSERT INTO \(table)(payload) VALUES(?);", [payload])
        }
    }

    private func loadPayloads<T: Decodable>(table: String, limit: Int) -> [T] {
        initialize()
        return queue.sync {
            guard let db = openDatabase() else { return [] }
            defer { sqlite3_close(db) }
            return queryStrings(db, "SELECT payload FROM \(table) ORDER BY id DESC LIMIT \(limit);").compactMap { payload in
                guard let data = payload.data(using: .utf8) else { return nil }
                return try? JSONDecoder().decode(T.self, from: data)
            }
        }
    }

    private func seedDefaults(_ db: OpaquePointer?) {
        let settingsCount = scalarInt(db, "SELECT COUNT(*) FROM app_settings;")
        if settingsCount == 0 {
            let settings = PolicyCatalog.defaultSettings()
            let runtime = PolicyCatalog.defaultRuntime(settings: settings)
            if let data = try? JSONEncoder().encode(settings),
               let payload = String(data: data, encoding: .utf8) {
                execute(db, "INSERT INTO app_settings(id, payload) VALUES(1, ?);", [payload])
            }
            if let data = try? JSONEncoder().encode(runtime),
               let payload = String(data: data, encoding: .utf8) {
                execute(db, "INSERT INTO runtime_state(id, payload) VALUES(1, ?);", [payload])
            }
        }

        let questionBankVersion = QuestionSeedBank.questionBankVersion
        let storedQuestionBankVersion = scalar(db, "SELECT value FROM app_meta WHERE key = 'question_bank_version';")
        let storedQuestionCount = scalarInt(db, "SELECT value FROM app_meta WHERE key = 'question_bank_count';")
        let questionCount = scalarInt(db, "SELECT COUNT(*) FROM question_bank;")
        let countMismatch = storedQuestionCount > 0 && storedQuestionCount != questionCount

        if storedQuestionBankVersion != questionBankVersion || questionCount == 0 || countMismatch {
            replaceQuestionBank(QuestionSeedBank.createSeeds(), version: questionBankVersion, db: db)
        }
    }

    private func replaceQuestionBank(_ questions: [QuestionItem], version: String, db: OpaquePointer?) {
        guard execute(db, "BEGIN IMMEDIATE TRANSACTION;") else { return }
        guard execute(db, "DELETE FROM question_bank;") else {
            _ = execute(db, "ROLLBACK;")
            return
        }

        let sql = "INSERT INTO question_bank(id, payload) VALUES(?, ?);"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            _ = execute(db, "ROLLBACK;")
            return
        }

        var insertSucceeded = true
        for question in questions {
            guard let data = try? JSONEncoder().encode(question),
                  let payload = String(data: data, encoding: .utf8) else {
                insertSucceeded = false
                break
            }

            sqlite3_reset(statement)
            sqlite3_clear_bindings(statement)
            sqlite3_bind_text(statement, 1, question.id, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, payload, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) != SQLITE_DONE {
                insertSucceeded = false
                break
            }
        }
        sqlite3_finalize(statement)

        guard insertSucceeded,
              execute(db, "INSERT INTO app_meta(key, value) VALUES('question_bank_version', ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value;", [version]),
              execute(db, "INSERT INTO app_meta(key, value) VALUES('question_bank_count', ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value;", [String(questions.count)]),
              execute(db, "COMMIT;") else {
            _ = execute(db, "ROLLBACK;")
            return
        }
    }

    private func openDatabase() -> OpaquePointer? {
        var db: OpaquePointer?
        if sqlite3_open(databaseURL.path, &db) == SQLITE_OK {
            return db
        }
        return nil
    }

    @discardableResult
    private func execute(_ db: OpaquePointer?, _ sql: String, _ bindings: [String] = []) -> Bool {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return false }
        defer { sqlite3_finalize(statement) }

        for (index, binding) in bindings.enumerated() {
            sqlite3_bind_text(statement, Int32(index + 1), binding, -1, SQLITE_TRANSIENT)
        }

        return sqlite3_step(statement) == SQLITE_DONE
    }

    private func scalar(_ db: OpaquePointer?, _ sql: String) -> String? {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return nil }
        defer { sqlite3_finalize(statement) }

        if sqlite3_step(statement) == SQLITE_ROW, let cString = sqlite3_column_text(statement, 0) {
            return String(cString: cString)
        }
        return nil
    }

    private func scalarInt(_ db: OpaquePointer?, _ sql: String) -> Int {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return 0 }
        defer { sqlite3_finalize(statement) }

        if sqlite3_step(statement) == SQLITE_ROW {
            return Int(sqlite3_column_int(statement, 0))
        }
        return 0
    }

    private func queryStrings(_ db: OpaquePointer?, _ sql: String) -> [String] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }

        var result: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            if let cString = sqlite3_column_text(statement, 0) {
                result.append(String(cString: cString))
            }
        }
        return result
    }
}

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
