using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

namespace StudentScreenManagerNative
{
    public class SqliteStore
    {
        private readonly string _databasePath;
        private readonly object _syncRoot = new object();
        private bool _initialized;

        public SqliteStore(string databasePath)
        {
            _databasePath = databasePath;
        }

        public void Initialize()
        {
            lock (_syncRoot)
            {
                if (_initialized)
                {
                    return;
                }

                AppInfo.EnsureDirectory(Path.GetDirectoryName(_databasePath));
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    db.ExecuteNonQuery(@"CREATE TABLE IF NOT EXISTS app_settings (
id INTEGER PRIMARY KEY CHECK (id = 1),
payload TEXT NOT NULL
);");
                    db.ExecuteNonQuery(@"CREATE TABLE IF NOT EXISTS runtime_state (
id INTEGER PRIMARY KEY CHECK (id = 1),
payload TEXT NOT NULL
);");
                    db.ExecuteNonQuery(@"CREATE TABLE IF NOT EXISTS question_bank (
id TEXT PRIMARY KEY,
grade_band TEXT NOT NULL,
subject TEXT NOT NULL,
difficulty TEXT NOT NULL,
prompt TEXT NOT NULL,
options_json TEXT NOT NULL,
answer_index INTEGER NOT NULL,
hint TEXT NOT NULL,
explanation TEXT NOT NULL,
review_status TEXT NOT NULL
);");
                    db.ExecuteNonQuery(@"CREATE TABLE IF NOT EXISTS usage_events (
id INTEGER PRIMARY KEY AUTOINCREMENT,
category TEXT NOT NULL,
timestamp_utc TEXT NOT NULL,
payload TEXT NOT NULL
);");
                    db.ExecuteNonQuery(@"CREATE TABLE IF NOT EXISTS unlock_attempts (
id INTEGER PRIMARY KEY AUTOINCREMENT,
attempt_type TEXT NOT NULL,
subject TEXT,
difficulty TEXT,
success INTEGER NOT NULL,
reward_minutes INTEGER NOT NULL,
answered_at_utc TEXT NOT NULL,
duration_seconds INTEGER NOT NULL,
note TEXT
);");
                    db.ExecuteNonQuery(@"CREATE TABLE IF NOT EXISTS parent_overrides (
id INTEGER PRIMARY KEY AUTOINCREMENT,
minutes_granted INTEGER NOT NULL,
reason TEXT NOT NULL,
created_at_utc TEXT NOT NULL
);");
                    EnsureDefaults(db);
                }

                _initialized = true;
            }
        }

        public AppSettings LoadSettings()
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    string payload = db.ExecuteScalarString("SELECT payload FROM app_settings WHERE id = 1;");
                    if (string.IsNullOrWhiteSpace(payload))
                    {
                        AppSettings settings = PolicyCatalog.CreateDefaultSettings();
                        SaveSettings(settings);
                        return settings;
                    }

                    return JsonUtil.Deserialize<AppSettings>(payload);
                }
            }
        }

        public void SaveSettings(AppSettings settings)
        {
            Initialize();
            lock (_syncRoot)
            {
                settings.UpdatedAtUtc = Clock.UtcNowText();
                string payload = JsonUtil.Serialize(settings);
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    db.ExecuteNonQuery("INSERT OR REPLACE INTO app_settings(id, payload) VALUES(1, ?1);", delegate(SqliteStatement stmt)
                    {
                        stmt.BindText(1, payload);
                    });
                }
            }
        }

        public RuntimeState LoadRuntime()
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    string payload = db.ExecuteScalarString("SELECT payload FROM runtime_state WHERE id = 1;");
                    if (string.IsNullOrWhiteSpace(payload))
                    {
                        RuntimeState runtime = PolicyCatalog.CreateDefaultRuntime(LoadSettings());
                        SaveRuntime(runtime);
                        return runtime;
                    }

                    return JsonUtil.Deserialize<RuntimeState>(payload);
                }
            }
        }

        public void SaveRuntime(RuntimeState runtime)
        {
            Initialize();
            lock (_syncRoot)
            {
                string payload = JsonUtil.Serialize(runtime);
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    db.ExecuteNonQuery("INSERT OR REPLACE INTO runtime_state(id, payload) VALUES(1, ?1);", delegate(SqliteStatement stmt)
                    {
                        stmt.BindText(1, payload);
                    });
                }
            }
        }

        public List<QuestionItem> LoadQuestions()
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    return db.Query("SELECT id, grade_band, subject, difficulty, prompt, options_json, answer_index, hint, explanation, review_status FROM question_bank ORDER BY grade_band, subject, difficulty, id;",
                        delegate(SqliteStatement stmt)
                        {
                            QuestionItem item = new QuestionItem();
                            item.Id = stmt.ColumnString(0);
                            item.GradeBand = stmt.ColumnString(1);
                            item.Subject = stmt.ColumnString(2);
                            item.Difficulty = stmt.ColumnString(3);
                            item.Prompt = stmt.ColumnString(4);
                            item.Options = JsonUtil.Deserialize<string[]>(stmt.ColumnString(5));
                            item.AnswerIndex = stmt.ColumnInt(6);
                            item.Hint = stmt.ColumnString(7);
                            item.Explanation = stmt.ColumnString(8);
                            item.ReviewStatus = stmt.ColumnString(9);
                            return item;
                        });
                }
            }
        }

        public void AddUsageEvent(string category, string payload)
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    db.ExecuteNonQuery("INSERT INTO usage_events(category, timestamp_utc, payload) VALUES(?1, ?2, ?3);", delegate(SqliteStatement stmt)
                    {
                        stmt.BindText(1, category);
                        stmt.BindText(2, Clock.UtcNowText());
                        stmt.BindText(3, payload);
                    });
                }
            }
        }

        public void AddUnlockAttempt(UnlockAttempt attempt)
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    db.ExecuteNonQuery("INSERT INTO unlock_attempts(attempt_type, subject, difficulty, success, reward_minutes, answered_at_utc, duration_seconds, note) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8);",
                        delegate(SqliteStatement stmt)
                        {
                            stmt.BindText(1, attempt.Type ?? string.Empty);
                            stmt.BindNullableText(2, attempt.Subject);
                            stmt.BindNullableText(3, attempt.Difficulty);
                            stmt.BindInt(4, attempt.Success ? 1 : 0);
                            stmt.BindInt(5, attempt.RewardMinutes);
                            stmt.BindText(6, attempt.AnsweredAtUtc ?? Clock.UtcNowText());
                            stmt.BindInt(7, attempt.DurationSeconds);
                            stmt.BindNullableText(8, attempt.Note);
                        });
                }
            }
        }

        public void AddParentOverride(ParentOverride parentOverride)
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    db.ExecuteNonQuery("INSERT INTO parent_overrides(minutes_granted, reason, created_at_utc) VALUES(?1, ?2, ?3);", delegate(SqliteStatement stmt)
                    {
                        stmt.BindInt(1, parentOverride.MinutesGranted);
                        stmt.BindText(2, parentOverride.Reason ?? string.Empty);
                        stmt.BindText(3, parentOverride.CreatedAtUtc ?? Clock.UtcNowText());
                    });
                }
            }
        }

        public List<UsageEvent> LoadRecentEvents(int limit)
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    return db.Query("SELECT id, category, timestamp_utc, payload FROM usage_events ORDER BY id DESC LIMIT " + limit + ";",
                        delegate(SqliteStatement stmt)
                        {
                            UsageEvent item = new UsageEvent();
                            item.Id = stmt.ColumnInt64(0);
                            item.Category = stmt.ColumnString(1);
                            item.TimestampUtc = stmt.ColumnString(2);
                            item.Payload = stmt.ColumnString(3);
                            return item;
                        });
                }
            }
        }

        public List<UnlockAttempt> LoadRecentAttempts(int limit)
        {
            Initialize();
            lock (_syncRoot)
            {
                using (SqliteDb db = new SqliteDb(_databasePath))
                {
                    return db.Query("SELECT id, attempt_type, subject, difficulty, success, reward_minutes, answered_at_utc, duration_seconds, note FROM unlock_attempts ORDER BY id DESC LIMIT " + limit + ";",
                        delegate(SqliteStatement stmt)
                        {
                            UnlockAttempt item = new UnlockAttempt();
                            item.Id = stmt.ColumnInt64(0);
                            item.Type = stmt.ColumnString(1);
                            item.Subject = stmt.ColumnString(2);
                            item.Difficulty = stmt.ColumnString(3);
                            item.Success = stmt.ColumnInt(4) == 1;
                            item.RewardMinutes = stmt.ColumnInt(5);
                            item.AnsweredAtUtc = stmt.ColumnString(6);
                            item.DurationSeconds = stmt.ColumnInt(7);
                            item.Note = stmt.ColumnString(8);
                            return item;
                        });
                }
            }
        }

        private void EnsureDefaults(SqliteDb db)
        {
            long settingsCount = db.ExecuteScalarInt64("SELECT COUNT(*) FROM app_settings;");
            if (settingsCount == 0)
            {
                AppSettings settings = PolicyCatalog.CreateDefaultSettings();
                db.ExecuteNonQuery("INSERT INTO app_settings(id, payload) VALUES(1, ?1);", delegate(SqliteStatement stmt)
                {
                    stmt.BindText(1, JsonUtil.Serialize(settings));
                });
                db.ExecuteNonQuery("INSERT INTO runtime_state(id, payload) VALUES(1, ?1);", delegate(SqliteStatement stmt)
                {
                    stmt.BindText(1, JsonUtil.Serialize(PolicyCatalog.CreateDefaultRuntime(settings)));
                });
            }

            long questionCount = db.ExecuteScalarInt64("SELECT COUNT(*) FROM question_bank;");
            if (questionCount == 0)
            {
                foreach (QuestionItem item in QuestionSeedBank.CreateSeeds())
                {
                    db.ExecuteNonQuery("INSERT INTO question_bank(id, grade_band, subject, difficulty, prompt, options_json, answer_index, hint, explanation, review_status) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10);",
                        delegate(SqliteStatement stmt)
                        {
                            stmt.BindText(1, item.Id);
                            stmt.BindText(2, item.GradeBand);
                            stmt.BindText(3, item.Subject);
                            stmt.BindText(4, item.Difficulty);
                            stmt.BindText(5, item.Prompt);
                            stmt.BindText(6, JsonUtil.Serialize(item.Options));
                            stmt.BindInt(7, item.AnswerIndex);
                            stmt.BindText(8, item.Hint);
                            stmt.BindText(9, item.Explanation);
                            stmt.BindText(10, item.ReviewStatus);
                        });
                }
            }
        }
    }

    internal sealed class SqliteDb : IDisposable
    {
        private const int SQLITE_OK = 0;
        private const int SQLITE_ROW = 100;
        private const int SQLITE_DONE = 101;
        private const int SQLITE_OPEN_READWRITE = 0x00000002;
        private const int SQLITE_OPEN_CREATE = 0x00000004;
        private static readonly IntPtr SQLITE_TRANSIENT = new IntPtr(-1);

        private IntPtr _db;

        public SqliteDb(string path)
        {
            int result = sqlite3_open_v2(Utf8(path), out _db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, IntPtr.Zero);
            if (result != SQLITE_OK)
            {
                throw new InvalidOperationException("打开 SQLite 失败：" + GetError());
            }
        }

        public void ExecuteNonQuery(string sql)
        {
            ExecuteNonQuery(sql, null);
        }

        public void ExecuteNonQuery(string sql, Action<SqliteStatement> binder)
        {
            using (SqliteStatement stmt = Prepare(sql))
            {
                if (binder != null)
                {
                    binder(stmt);
                }

                int step = sqlite3_step(stmt.Handle);
                if (step != SQLITE_DONE)
                {
                    throw new InvalidOperationException("执行 SQL 失败：" + sql + Environment.NewLine + GetError());
                }
            }
        }

        public string ExecuteScalarString(string sql)
        {
            using (SqliteStatement stmt = Prepare(sql))
            {
                int step = sqlite3_step(stmt.Handle);
                if (step == SQLITE_ROW)
                {
                    return stmt.ColumnString(0);
                }

                return string.Empty;
            }
        }

        public long ExecuteScalarInt64(string sql)
        {
            using (SqliteStatement stmt = Prepare(sql))
            {
                int step = sqlite3_step(stmt.Handle);
                if (step == SQLITE_ROW)
                {
                    return stmt.ColumnInt64(0);
                }

                return 0;
            }
        }

        public List<T> Query<T>(string sql, Func<SqliteStatement, T> projector)
        {
            List<T> result = new List<T>();
            using (SqliteStatement stmt = Prepare(sql))
            {
                while (true)
                {
                    int step = sqlite3_step(stmt.Handle);
                    if (step == SQLITE_ROW)
                    {
                        result.Add(projector(stmt));
                        continue;
                    }

                    if (step == SQLITE_DONE)
                    {
                        break;
                    }

                    throw new InvalidOperationException("查询失败：" + sql + Environment.NewLine + GetError());
                }
            }

            return result;
        }

        public SqliteStatement Prepare(string sql)
        {
            IntPtr stmt;
            int result = sqlite3_prepare_v2(_db, Utf8(sql), -1, out stmt, IntPtr.Zero);
            if (result != SQLITE_OK)
            {
                throw new InvalidOperationException("准备 SQL 失败：" + sql + Environment.NewLine + GetError());
            }

            return new SqliteStatement(stmt);
        }

        public string GetError()
        {
            return PtrToStringUtf8(sqlite3_errmsg(_db));
        }

        public void Dispose()
        {
            if (_db != IntPtr.Zero)
            {
                sqlite3_close(_db);
                _db = IntPtr.Zero;
            }
        }

        private static byte[] Utf8(string value)
        {
            return Encoding.UTF8.GetBytes(value + "\0");
        }

        private static string PtrToStringUtf8(IntPtr ptr)
        {
            if (ptr == IntPtr.Zero)
            {
                return string.Empty;
            }

            int length = 0;
            while (Marshal.ReadByte(ptr, length) != 0)
            {
                length += 1;
            }

            byte[] bytes = new byte[length];
            Marshal.Copy(ptr, bytes, 0, length);
            return Encoding.UTF8.GetString(bytes);
        }

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_open_v2(byte[] filename, out IntPtr db, int flags, IntPtr zvfs);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_close(IntPtr db);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        private static extern IntPtr sqlite3_errmsg(IntPtr db);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_prepare_v2(IntPtr db, byte[] sql, int numBytes, out IntPtr statement, IntPtr trailingPtr);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_step(IntPtr statement);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_finalize(IntPtr statement);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_bind_text(IntPtr statement, int index, byte[] value, int count, IntPtr destructor);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_bind_int(IntPtr statement, int index, int value);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_bind_int64(IntPtr statement, int index, long value);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_bind_null(IntPtr statement, int index);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern IntPtr sqlite3_column_text(IntPtr statement, int index);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern int sqlite3_column_int(IntPtr statement, int index);

        [DllImport("e_sqlite3", CallingConvention = CallingConvention.Cdecl)]
        internal static extern long sqlite3_column_int64(IntPtr statement, int index);

        internal static void BindTextInternal(IntPtr statement, int index, string value)
        {
            sqlite3_bind_text(statement, index, Utf8(value ?? string.Empty), -1, SQLITE_TRANSIENT);
        }

        internal static void BindNullableTextInternal(IntPtr statement, int index, string value)
        {
            if (value == null)
            {
                sqlite3_bind_null(statement, index);
                return;
            }

            BindTextInternal(statement, index, value);
        }

        internal static string ColumnStringInternal(IntPtr statement, int index)
        {
            return PtrToStringUtf8(sqlite3_column_text(statement, index));
        }
    }

    internal sealed class SqliteStatement : IDisposable
    {
        public IntPtr Handle { get; private set; }

        public SqliteStatement(IntPtr handle)
        {
            Handle = handle;
        }

        public void BindText(int index, string value)
        {
            SqliteDb.BindTextInternal(Handle, index, value);
        }

        public void BindNullableText(int index, string value)
        {
            SqliteDb.BindNullableTextInternal(Handle, index, value);
        }

        public void BindInt(int index, int value)
        {
            SqliteDb.sqlite3_bind_int(Handle, index, value);
        }

        public void BindInt64(int index, long value)
        {
            SqliteDb.sqlite3_bind_int64(Handle, index, value);
        }

        public string ColumnString(int index)
        {
            return SqliteDb.ColumnStringInternal(Handle, index);
        }

        public int ColumnInt(int index)
        {
            return SqliteDb.sqlite3_column_int(Handle, index);
        }

        public long ColumnInt64(int index)
        {
            return SqliteDb.sqlite3_column_int64(Handle, index);
        }

        public void Dispose()
        {
            if (Handle != IntPtr.Zero)
            {
                SqliteDb.sqlite3_finalize(Handle);
                Handle = IntPtr.Zero;
            }
        }
    }
}
