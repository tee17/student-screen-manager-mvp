using System;
using System.Collections.Generic;

namespace StudentScreenManagerNative
{
    public static class PolicyCatalog
    {
        public static AppSettings CreateDefaultSettings()
        {
            string salt = SecurityUtil.CreateSalt();
            AppSettings settings = new AppSettings();
            settings.ChildProfile = new ChildProfile
            {
                ChildName = "小明",
                Age = 11,
                GradeBand = GradeBands.PrimaryUpper
            };
            settings.TimePolicy = CreateTimePolicy(settings.ChildProfile.GradeBand);
            settings.UnlockPacks = CreateUnlockPacks();
            settings.EnabledSubjects = Subjects.All;
            settings.AllowedDifficulties = GetAllowedDifficulties(settings.ChildProfile.GradeBand);
            settings.ParentPasswordSalt = salt;
            settings.ParentPasswordHash = SecurityUtil.HashPassword("1234", salt);
            settings.CreatedAtUtc = DateTime.UtcNow.ToString("o");
            settings.UpdatedAtUtc = settings.CreatedAtUtc;
            return settings;
        }

        public static TimePolicy CreateTimePolicy(string gradeBand)
        {
            TimePolicy policy = new TimePolicy();
            policy.QuietHoursStart = "21:00";
            policy.QuietHoursEnd = "07:00";
            policy.MaxQuizUnlocksPerDay = 3;
            policy.RestUnlockMinutes = 5;
            policy.ParentOverrideMinutes = 30;
            policy.AutoStartEnabled = true;

            if (gradeBand == GradeBands.Kindergarten)
            {
                policy.ReminderMinutes = 15;
                policy.SessionLimitMinutes = 20;
                policy.DailyLimitMinutes = 45;
            }
            else if (gradeBand == GradeBands.PrimaryLower)
            {
                policy.ReminderMinutes = 20;
                policy.SessionLimitMinutes = 25;
                policy.DailyLimitMinutes = 60;
            }
            else if (gradeBand == GradeBands.PrimaryUpper)
            {
                policy.ReminderMinutes = 25;
                policy.SessionLimitMinutes = 30;
                policy.DailyLimitMinutes = 90;
            }
            else if (gradeBand == GradeBands.JuniorHigh)
            {
                policy.ReminderMinutes = 30;
                policy.SessionLimitMinutes = 40;
                policy.DailyLimitMinutes = 120;
            }
            else
            {
                policy.ReminderMinutes = 35;
                policy.SessionLimitMinutes = 45;
                policy.DailyLimitMinutes = 150;
            }

            policy.DailyBonusCapMinutes = policy.DailyLimitMinutes / 2;
            return policy;
        }

        public static Dictionary<string, UnlockPack> CreateUnlockPacks()
        {
            Dictionary<string, UnlockPack> packs = new Dictionary<string, UnlockPack>();
            packs[Difficulties.Easy] = new UnlockPack
            {
                Difficulty = Difficulties.Easy,
                QuestionCount = 1,
                HintsEnabled = true,
                RetriesPerQuestion = 1,
                RewardMinutes = 8
            };
            packs[Difficulties.Medium] = new UnlockPack
            {
                Difficulty = Difficulties.Medium,
                QuestionCount = 2,
                HintsEnabled = true,
                RetriesPerQuestion = 1,
                RewardMinutes = 15
            };
            packs[Difficulties.Hard] = new UnlockPack
            {
                Difficulty = Difficulties.Hard,
                QuestionCount = 3,
                HintsEnabled = false,
                RetriesPerQuestion = 0,
                RewardMinutes = 25
            };
            return packs;
        }

        public static string[] GetAllowedDifficulties(string gradeBand)
        {
            if (gradeBand == GradeBands.Kindergarten)
            {
                return new string[] { Difficulties.Easy };
            }

            if (gradeBand == GradeBands.PrimaryLower)
            {
                return new string[] { Difficulties.Easy, Difficulties.Medium };
            }

            if (gradeBand == GradeBands.PrimaryUpper)
            {
                return new string[] { Difficulties.Easy, Difficulties.Medium, Difficulties.Hard };
            }

            if (gradeBand == GradeBands.JuniorHigh)
            {
                return new string[] { Difficulties.Medium, Difficulties.Hard };
            }

            return new string[] { Difficulties.Medium, Difficulties.Hard };
        }

        public static RuntimeState CreateDefaultRuntime(AppSettings settings)
        {
            RuntimeState runtime = new RuntimeState();
            runtime.LastActiveDate = DateTime.Now.ToString(AppInfo.DateFormat);
            runtime.CurrentSessionMinutes = 0;
            runtime.TodayUsageMinutes = 0;
            runtime.SessionAllowanceMinutes = settings.TimePolicy.SessionLimitMinutes;
            runtime.QuizBonusGrantedTodayMinutes = 0;
            runtime.ParentGrantedTodayMinutes = 0;
            runtime.ReminderShown = false;
            runtime.IsLocked = false;
            runtime.LockReason = LockReasons.None;
            runtime.LockMessage = string.Empty;
            runtime.RestEndsAtUtc = string.Empty;
            runtime.CooldownEndsAtUtc = string.Empty;
            runtime.QuizUnlockSuccessCountToday = 0;
            runtime.ActiveQuizSession = new QuizSessionState
            {
                IsActive = false,
                Subject = string.Empty,
                Difficulty = string.Empty,
                CurrentQuestionIndex = 0,
                QuestionIds = new List<string>(),
                RetryCounts = new List<int>(),
                LastFeedback = string.Empty
            };
            runtime.LastHeartbeatUtc = string.Empty;
            return runtime;
        }
    }
}
