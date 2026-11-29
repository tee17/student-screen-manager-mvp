using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;

namespace StudentScreenManagerNative
{
    public class GuardianEngine
    {
        private readonly SqliteStore _store;
        private readonly Random _random;
        private AppSettings _settings;
        private RuntimeState _runtime;
        private List<QuestionItem> _questions;

        public GuardianEngine(SqliteStore store)
        {
            _store = store;
            _random = new Random();
            Reload();
        }

        public AppSettings Settings
        {
            get { return _settings; }
        }

        public RuntimeState Runtime
        {
            get { return _runtime; }
        }

        public void Reload()
        {
            _store.Initialize();
            _settings = _store.LoadSettings();
            _runtime = _store.LoadRuntime();
            _questions = _store.LoadQuestions();
            EnsureRuntimeShape();
            SaveRuntime();
        }

        public AppSnapshot GetSnapshot()
        {
            return new AppSnapshot
            {
                Settings = _settings,
                Runtime = _runtime,
                RecentEvents = _store.LoadRecentEvents(20),
                RecentAttempts = _store.LoadRecentAttempts(20)
            };
        }

        public void Tick(double elapsedMinutes)
        {
            if (elapsedMinutes < 0)
            {
                elapsedMinutes = 0;
            }

            DetectDateRollover();
            DetectTimeAnomaly(elapsedMinutes);

            if (IsRestActive())
            {
                if (Clock.ParseUtc(_runtime.RestEndsAtUtc) <= Clock.UtcNow())
                {
                    CompleteRestUnlock();
                }
            }

            if (_runtime.IsLocked)
            {
                SaveRuntime();
                Heartbeat();
                return;
            }

            if (IsWithinQuietHours())
            {
                Lock(LockReasons.QuietHours, "当前处于安静时段，只有家长可以放行。");
                SaveRuntime();
                Heartbeat();
                return;
            }

            _runtime.CurrentSessionMinutes += elapsedMinutes;
            _runtime.TodayUsageMinutes += elapsedMinutes;

            if (!_runtime.ReminderShown && _runtime.CurrentSessionMinutes >= _settings.TimePolicy.ReminderMinutes)
            {
                _runtime.ReminderShown = true;
                LogEvent("timer", "已达到休息提醒阈值。");
            }

            if (_runtime.TodayUsageMinutes >= GetEffectiveDailyLimitMinutes())
            {
                Lock(LockReasons.DailyLimit, "今日可用时长已经用完，可以答题恢复，或者由家长放行。");
            }
            else if (_runtime.CurrentSessionMinutes >= _runtime.SessionAllowanceMinutes)
            {
                Lock(LockReasons.SessionLimit, "已经连续使用较久，先休息一下，或者完成答题后恢复。");
            }

            SaveRuntime();
            Heartbeat();
        }

        public void ManualLock()
        {
            Lock(LockReasons.Manual, "已进入休息模式，可以等待恢复，或者完成答题后恢复。");
            SaveRuntime();
        }

        public bool CanStartRest()
        {
            return _runtime.IsLocked && _runtime.LockReason == LockReasons.SessionLimit && !IsRestActive();
        }

        public string StartRestUnlock()
        {
            if (!CanStartRest())
            {
                return "当前不能通过休息恢复。";
            }

            _runtime.RestEndsAtUtc = Clock.UtcNow().AddMinutes(_settings.TimePolicy.RestUnlockMinutes).ToString("o");
            LogEvent("rest", "学生开始休息倒计时。");
            SaveRuntime();
            return "已经开始休息，倒计时结束后会自动恢复。";
        }

        public int GetRemainingRestSeconds()
        {
            DateTime? end = Clock.ParseUtc(_runtime.RestEndsAtUtc);
            if (!end.HasValue)
            {
                return 0;
            }

            int seconds = (int)Math.Ceiling((end.Value - Clock.UtcNow()).TotalSeconds);
            if (seconds < 0)
            {
                seconds = 0;
            }

            return seconds;
        }

        public bool IsRestActive()
        {
            return GetRemainingRestSeconds() > 0;
        }

        public string GetRemainingCooldownText()
        {
            DateTime? end = Clock.ParseUtc(_runtime.CooldownEndsAtUtc);
            if (!end.HasValue)
            {
                return string.Empty;
            }

            int seconds = (int)Math.Ceiling((end.Value - Clock.UtcNow()).TotalSeconds);
            if (seconds <= 0)
            {
                return string.Empty;
            }

            return Clock.SecondsToCountdown(seconds);
        }

        public bool IsCooldownActive()
        {
            return !string.IsNullOrWhiteSpace(GetRemainingCooldownText());
        }

        public List<UnlockPackOption> GetAvailableUnlockPackOptions()
        {
            List<UnlockPackOption> options = new List<UnlockPackOption>();
            foreach (string difficulty in _settings.AllowedDifficulties)
            {
                if (!_settings.UnlockPacks.ContainsKey(difficulty))
                {
                    continue;
                }

                UnlockPack pack = _settings.UnlockPacks[difficulty];
                options.Add(new UnlockPackOption
                {
                    Difficulty = difficulty,
                    DifficultyLabel = Difficulties.ToLabel(difficulty),
                    QuestionCount = pack.QuestionCount,
                    RewardMinutes = pack.RewardMinutes,
                    HintsEnabled = pack.HintsEnabled,
                    RetriesPerQuestion = pack.RetriesPerQuestion,
                    IsAvailable = CanUseUnlockPack(difficulty),
                    DisabledReason = GetUnlockPackDisabledReason(difficulty)
                });
            }

            return options;
        }

        public string StartQuiz(string subject, string difficulty)
        {
            if (!_runtime.IsLocked)
            {
                return "当前没有处于锁定状态。";
            }

            if (IsWithinQuietHours())
            {
                return "安静时段只能由家长放行。";
            }

            if (IsCooldownActive())
            {
                return "答题恢复正在冷却，请稍后再试。";
            }

            if (!_settings.EnabledSubjects.Contains(subject))
            {
                return "该学科当前未启用。";
            }

            if (!_settings.AllowedDifficulties.Contains(difficulty))
            {
                return "该难度不适用于当前年级。";
            }

            if (!CanUseUnlockPack(difficulty))
            {
                return GetUnlockPackDisabledReason(difficulty);
            }

            UnlockPack pack = _settings.UnlockPacks[difficulty];
            List<QuestionItem> pool = _questions
                .Where(q => q.ReviewStatus == "approved" && q.Subject == subject && q.Difficulty == difficulty && q.GradeBand == _settings.ChildProfile.GradeBand)
                .ToList();
            if (pool.Count < pack.QuestionCount)
            {
                pool = _questions
                    .Where(q => q.ReviewStatus == "approved" && q.Subject == subject && q.Difficulty == difficulty)
                    .ToList();
            }

            if (pool.Count == 0)
            {
                return "当前没有可用题目。";
            }

            List<QuestionItem> selected = Shuffle(pool).Take(pack.QuestionCount).ToList();
            _runtime.ActiveQuizSession = new QuizSessionState
            {
                IsActive = true,
                Subject = subject,
                Difficulty = difficulty,
                CurrentQuestionIndex = 0,
                QuestionIds = selected.Select(q => q.Id).ToList(),
                RetryCounts = Enumerable.Repeat(0, selected.Count).ToList(),
                LastFeedback = string.Empty
            };
            LogEvent("quiz", "已开始 " + subject + " / " + Difficulties.ToLabel(difficulty) + " 恢复包。");
            SaveRuntime();
            return string.Empty;
        }

        public QuestionItem GetCurrentQuizQuestion()
        {
            if (_runtime.ActiveQuizSession == null || !_runtime.ActiveQuizSession.IsActive)
            {
                return null;
            }

            string id = _runtime.ActiveQuizSession.QuestionIds[_runtime.ActiveQuizSession.CurrentQuestionIndex];
            return _questions.FirstOrDefault(q => q.Id == id);
        }

        public QuizAnswerResult SubmitQuizAnswer(int selectedIndex)
        {
            if (_runtime.ActiveQuizSession == null || !_runtime.ActiveQuizSession.IsActive)
            {
                return QuizAnswerResult.Failed("当前没有正在进行的恢复包。");
            }

            QuestionItem question = GetCurrentQuizQuestion();
            if (question == null)
            {
                return QuizAnswerResult.Failed("题目不存在。");
            }

            UnlockPack pack = _settings.UnlockPacks[_runtime.ActiveQuizSession.Difficulty];
            int questionPosition = _runtime.ActiveQuizSession.CurrentQuestionIndex;
            bool success = selectedIndex == question.AnswerIndex;

            if (!success)
            {
                _runtime.ActiveQuizSession.RetryCounts[questionPosition] += 1;
                int retriesUsed = _runtime.ActiveQuizSession.RetryCounts[questionPosition];
                if (retriesUsed <= pack.RetriesPerQuestion)
                {
                    string retryMessage = "回答还不对，再想一想。";
                    if (pack.HintsEnabled && !string.IsNullOrWhiteSpace(question.Hint))
                    {
                        retryMessage += Environment.NewLine + "提示：" + question.Hint;
                    }

                    LogEvent("quiz", "答题错误，允许重试。");
                    SaveRuntime();
                    return QuizAnswerResult.Retry(retryMessage);
                }

                _runtime.ActiveQuizSession.IsActive = false;
                _runtime.CooldownEndsAtUtc = Clock.UtcNow().AddSeconds(60).ToString("o");
                LogEvent("quiz", "答题恢复失败，进入冷却。");
                _store.AddUnlockAttempt(new UnlockAttempt
                {
                    Type = "quiz",
                    Subject = _runtime.ActiveQuizSession.Subject,
                    Difficulty = _runtime.ActiveQuizSession.Difficulty,
                    Success = false,
                    RewardMinutes = 0,
                    AnsweredAtUtc = Clock.UtcNowText(),
                    DurationSeconds = 0,
                    Note = "恢复包失败"
                });
                SaveRuntime();
                return QuizAnswerResult.Failed("恢复包没有通过，先休息一分钟，再重新开始。");
            }

            if (questionPosition + 1 < _runtime.ActiveQuizSession.QuestionIds.Count)
            {
                _runtime.ActiveQuizSession.CurrentQuestionIndex += 1;
                LogEvent("quiz", "当前题目回答正确，进入下一题。");
                SaveRuntime();
                return QuizAnswerResult.NextQuestion("回答正确，继续下一题。");
            }

            _runtime.ActiveQuizSession.IsActive = false;
            _runtime.QuizUnlockSuccessCountToday += 1;
            _runtime.QuizBonusGrantedTodayMinutes += pack.RewardMinutes;
            _runtime.SessionAllowanceMinutes = Math.Max(_runtime.SessionAllowanceMinutes, _runtime.CurrentSessionMinutes) + pack.RewardMinutes;
            Unlock();
            LogEvent("unlock", "通过答题恢复了 " + pack.RewardMinutes + " 分钟使用时长。");
            _store.AddUnlockAttempt(new UnlockAttempt
            {
                Type = "quiz",
                Subject = _runtime.ActiveQuizSession.Subject,
                Difficulty = _runtime.ActiveQuizSession.Difficulty,
                Success = true,
                RewardMinutes = pack.RewardMinutes,
                AnsweredAtUtc = Clock.UtcNowText(),
                DurationSeconds = 0,
                Note = "恢复包完成"
            });
            SaveRuntime();
            return QuizAnswerResult.Succeeded("恢复成功，已增加 " + pack.RewardMinutes + " 分钟可用时长。", pack.RewardMinutes);
        }

        public bool ParentUnlock(string password, out string message)
        {
            if (!SecurityUtil.VerifyPassword(password, _settings.ParentPasswordSalt, _settings.ParentPasswordHash))
            {
                LogEvent("security", "家长密码校验失败。");
                message = "密码不正确。";
                SaveRuntime();
                return false;
            }

            _runtime.ParentGrantedTodayMinutes += _settings.TimePolicy.ParentOverrideMinutes;
            _runtime.SessionAllowanceMinutes = Math.Max(_runtime.SessionAllowanceMinutes, _runtime.CurrentSessionMinutes) + _settings.TimePolicy.ParentOverrideMinutes;
            Unlock();
            _store.AddParentOverride(new ParentOverride
            {
                MinutesGranted = _settings.TimePolicy.ParentOverrideMinutes,
                Reason = "家长即时放行",
                CreatedAtUtc = Clock.UtcNowText()
            });
            LogEvent("unlock", "家长放行成功，新增 " + _settings.TimePolicy.ParentOverrideMinutes + " 分钟。");
            SaveRuntime();
            message = "家长已放行，本次增加 " + _settings.TimePolicy.ParentOverrideMinutes + " 分钟可用时长。";
            return true;
        }

        public void UpdateSettings(AppSettings settings)
        {
            settings.TimePolicy.DailyBonusCapMinutes = settings.TimePolicy.DailyLimitMinutes / 2;
            settings.AllowedDifficulties = PolicyCatalog.GetAllowedDifficulties(settings.ChildProfile.GradeBand);
            settings.UpdatedAtUtc = Clock.UtcNowText();
            _settings = settings;
            _store.SaveSettings(_settings);
            EnsureRuntimeShape();
            LogEvent("settings", "家长端更新了规则配置。");
            SaveRuntime();
        }

        public string GetStatusText()
        {
            if (_runtime.IsLocked)
            {
                if (IsRestActive())
                {
                    return "休息中";
                }

                return "已锁定";
            }

            return "正常使用中";
        }

        public string GetRulesSummary()
        {
            return "提醒 " + _settings.TimePolicy.ReminderMinutes + " 分钟 / 锁定 " + _settings.TimePolicy.SessionLimitMinutes + " 分钟 / 每日上限 " + _settings.TimePolicy.DailyLimitMinutes + " 分钟";
        }

        public string GetTodayUsageText()
        {
            return Clock.MinutesToText(_runtime.TodayUsageMinutes);
        }

        public string GetCurrentSessionText()
        {
            return Clock.MinutesToText(_runtime.CurrentSessionMinutes);
        }

        public string GetSessionRemainingText()
        {
            return Clock.MinutesToText(Math.Max(0, _runtime.SessionAllowanceMinutes - _runtime.CurrentSessionMinutes));
        }

        public string GetDailyRemainingText()
        {
            return Clock.MinutesToText(Math.Max(0, GetEffectiveDailyLimitMinutes() - _runtime.TodayUsageMinutes));
        }

        public string GetQuizBonusText()
        {
            return Clock.MinutesToText(_runtime.QuizBonusGrantedTodayMinutes);
        }

        public string GetLockMessage()
        {
            return string.IsNullOrWhiteSpace(_runtime.LockMessage) ? "当前未触发锁定。" : _runtime.LockMessage;
        }

        public void Heartbeat()
        {
            try
            {
                _runtime.LastHeartbeatUtc = Clock.UtcNowText();
                File.WriteAllText(AppInfo.HeartbeatPath, _runtime.LastHeartbeatUtc);
                File.WriteAllText(AppInfo.GuardianPidPath, System.Diagnostics.Process.GetCurrentProcess().Id.ToString());
            }
            catch (Exception ex)
            {
                Logger.Error("写入心跳失败。", ex);
            }
        }

        private bool CanUseUnlockPack(string difficulty)
        {
            return string.IsNullOrEmpty(GetUnlockPackDisabledReason(difficulty));
        }

        private string GetUnlockPackDisabledReason(string difficulty)
        {
            if (!_settings.UnlockPacks.ContainsKey(difficulty))
            {
                return "恢复包不存在。";
            }

            if (_runtime.QuizUnlockSuccessCountToday >= _settings.TimePolicy.MaxQuizUnlocksPerDay)
            {
                return "今天的答题恢复次数已经用完。";
            }

            if (_runtime.QuizBonusGrantedTodayMinutes >= _settings.TimePolicy.DailyBonusCapMinutes)
            {
                return "今天通过答题恢复的总时长已经达到上限。";
            }

            UnlockPack pack = _settings.UnlockPacks[difficulty];
            if (_runtime.QuizBonusGrantedTodayMinutes + pack.RewardMinutes > _settings.TimePolicy.DailyBonusCapMinutes)
            {
                return "这个恢复包会超过今天的奖励上限。";
            }

            return string.Empty;
        }

        private void DetectDateRollover()
        {
            string today = Clock.TodayKey();
            if (_runtime.LastActiveDate == today)
            {
                return;
            }

            _runtime.LastActiveDate = today;
            _runtime.CurrentSessionMinutes = 0;
            _runtime.TodayUsageMinutes = 0;
            _runtime.SessionAllowanceMinutes = _settings.TimePolicy.SessionLimitMinutes;
            _runtime.QuizBonusGrantedTodayMinutes = 0;
            _runtime.ParentGrantedTodayMinutes = 0;
            _runtime.QuizUnlockSuccessCountToday = 0;
            _runtime.ReminderShown = false;
            _runtime.CooldownEndsAtUtc = string.Empty;
            _runtime.RestEndsAtUtc = string.Empty;
            _runtime.ActiveQuizSession = PolicyCatalog.CreateDefaultRuntime(_settings).ActiveQuizSession;
            if (_runtime.IsLocked && _runtime.LockReason != LockReasons.QuietHours)
            {
                Unlock();
            }
            LogEvent("system", "已切换到新的一天，今日计时已重置。");
        }

        private void DetectTimeAnomaly(double elapsedMinutes)
        {
            if (elapsedMinutes > 30)
            {
                LogEvent("anomaly", "检测到异常时间跨度：" + elapsedMinutes.ToString("0.0") + " 分钟。");
            }
        }

        private void CompleteRestUnlock()
        {
            _runtime.RestEndsAtUtc = string.Empty;
            _runtime.CurrentSessionMinutes = 0;
            _runtime.SessionAllowanceMinutes = _settings.TimePolicy.SessionLimitMinutes;
            Unlock();
            LogEvent("rest", "休息结束，已恢复使用。");
        }

        private void Lock(string reason, string message)
        {
            _runtime.IsLocked = true;
            _runtime.LockReason = reason;
            _runtime.LockMessage = message;
            if (_runtime.ActiveQuizSession == null)
            {
                _runtime.ActiveQuizSession = PolicyCatalog.CreateDefaultRuntime(_settings).ActiveQuizSession;
            }
            LogEvent("lock", reason + " -> " + message);
        }

        private void Unlock()
        {
            _runtime.IsLocked = false;
            _runtime.LockReason = LockReasons.None;
            _runtime.LockMessage = string.Empty;
            _runtime.RestEndsAtUtc = string.Empty;
            _runtime.ReminderShown = false;
            _runtime.ActiveQuizSession = PolicyCatalog.CreateDefaultRuntime(_settings).ActiveQuizSession;
        }

        private bool IsWithinQuietHours()
        {
            TimeSpan start;
            TimeSpan end;
            if (!TimeSpan.TryParse(_settings.TimePolicy.QuietHoursStart, out start))
            {
                return false;
            }

            if (!TimeSpan.TryParse(_settings.TimePolicy.QuietHoursEnd, out end))
            {
                return false;
            }

            TimeSpan now = DateTime.Now.TimeOfDay;
            if (start == end)
            {
                return true;
            }

            if (start < end)
            {
                return now >= start && now < end;
            }

            return now >= start || now < end;
        }

        private double GetEffectiveDailyLimitMinutes()
        {
            return _settings.TimePolicy.DailyLimitMinutes + _runtime.QuizBonusGrantedTodayMinutes + _runtime.ParentGrantedTodayMinutes;
        }

        private void EnsureRuntimeShape()
        {
            if (_runtime == null)
            {
                _runtime = PolicyCatalog.CreateDefaultRuntime(_settings);
            }

            if (_runtime.ActiveQuizSession == null)
            {
                _runtime.ActiveQuizSession = PolicyCatalog.CreateDefaultRuntime(_settings).ActiveQuizSession;
            }

            if (_runtime.SessionAllowanceMinutes < _settings.TimePolicy.SessionLimitMinutes)
            {
                _runtime.SessionAllowanceMinutes = _settings.TimePolicy.SessionLimitMinutes;
            }
        }

        private void SaveRuntime()
        {
            _store.SaveRuntime(_runtime);
        }

        private void LogEvent(string category, string message)
        {
            _store.AddUsageEvent(category, message);
            Logger.Info(category + ": " + message);
        }

        private List<QuestionItem> Shuffle(List<QuestionItem> list)
        {
            return list.OrderBy(item => _random.Next()).ToList();
        }
    }

    public class UnlockPackOption
    {
        public string Difficulty { get; set; }
        public string DifficultyLabel { get; set; }
        public int QuestionCount { get; set; }
        public int RewardMinutes { get; set; }
        public bool HintsEnabled { get; set; }
        public int RetriesPerQuestion { get; set; }
        public bool IsAvailable { get; set; }
        public string DisabledReason { get; set; }

        public override string ToString()
        {
            return DifficultyLabel + " / " + QuestionCount + " 题 / 奖励 " + RewardMinutes + " 分钟";
        }
    }

    public class QuizAnswerResult
    {
        public bool Success { get; set; }
        public bool ShouldRetry { get; set; }
        public bool MoveNext { get; set; }
        public string Message { get; set; }
        public int RewardMinutes { get; set; }

        public static QuizAnswerResult Failed(string message)
        {
            return new QuizAnswerResult
            {
                Success = false,
                ShouldRetry = false,
                MoveNext = false,
                Message = message,
                RewardMinutes = 0
            };
        }

        public static QuizAnswerResult Retry(string message)
        {
            return new QuizAnswerResult
            {
                Success = false,
                ShouldRetry = true,
                MoveNext = false,
                Message = message,
                RewardMinutes = 0
            };
        }

        public static QuizAnswerResult NextQuestion(string message)
        {
            return new QuizAnswerResult
            {
                Success = false,
                ShouldRetry = false,
                MoveNext = true,
                Message = message,
                RewardMinutes = 0
            };
        }

        public static QuizAnswerResult Succeeded(string message, int rewardMinutes)
        {
            return new QuizAnswerResult
            {
                Success = true,
                ShouldRetry = false,
                MoveNext = false,
                Message = message,
                RewardMinutes = rewardMinutes
            };
        }
    }
}
