using System;
using System.Collections.Generic;

namespace StudentScreenManagerNative
{
    public static class GradeBands
    {
        public const string Kindergarten = "幼儿园";
        public const string PrimaryLower = "小学低年级";
        public const string PrimaryUpper = "小学高年级";
        public const string JuniorHigh = "初中";
        public const string SeniorHigh = "高中";

        public static readonly string[] All = new string[]
        {
            Kindergarten,
            PrimaryLower,
            PrimaryUpper,
            JuniorHigh,
            SeniorHigh
        };
    }

    public static class Subjects
    {
        public const string Chinese = "语文";
        public const string Math = "数学";
        public const string English = "英语";

        public static readonly string[] All = new string[]
        {
            Chinese,
            Math,
            English
        };
    }

    public static class Difficulties
    {
        public const string Easy = "easy";
        public const string Medium = "medium";
        public const string Hard = "hard";

        public static readonly string[] All = new string[]
        {
            Easy,
            Medium,
            Hard
        };

        public static string ToLabel(string difficulty)
        {
            if (difficulty == Easy)
            {
                return "简单";
            }

            if (difficulty == Medium)
            {
                return "中等";
            }

            if (difficulty == Hard)
            {
                return "困难";
            }

            return difficulty;
        }
    }

    public static class LockReasons
    {
        public const string None = "";
        public const string SessionLimit = "session_limit";
        public const string DailyLimit = "daily_limit";
        public const string QuietHours = "quiet_hours";
        public const string Manual = "manual";
    }

    public class ChildProfile
    {
        public string ChildName { get; set; }
        public int Age { get; set; }
        public string GradeBand { get; set; }
    }

    public class TimePolicy
    {
        public int ReminderMinutes { get; set; }
        public int SessionLimitMinutes { get; set; }
        public int DailyLimitMinutes { get; set; }
        public string QuietHoursStart { get; set; }
        public string QuietHoursEnd { get; set; }
        public int MaxQuizUnlocksPerDay { get; set; }
        public int DailyBonusCapMinutes { get; set; }
        public int ParentOverrideMinutes { get; set; }
        public int RestUnlockMinutes { get; set; }
        public bool AutoStartEnabled { get; set; }
    }

    public class UnlockPack
    {
        public string Difficulty { get; set; }
        public int QuestionCount { get; set; }
        public bool HintsEnabled { get; set; }
        public int RetriesPerQuestion { get; set; }
        public int RewardMinutes { get; set; }
    }

    public class QuestionItem
    {
        public string Id { get; set; }
        public string GradeBand { get; set; }
        public string Subject { get; set; }
        public string Difficulty { get; set; }
        public string Prompt { get; set; }
        public string[] Options { get; set; }
        public int AnswerIndex { get; set; }
        public string Hint { get; set; }
        public string Explanation { get; set; }
        public string ReviewStatus { get; set; }
    }

    public class LockSession
    {
        public string Reason { get; set; }
        public string StartedAtUtc { get; set; }
        public double CurrentSessionMinutes { get; set; }
        public double TodayUsageMinutes { get; set; }
        public int RemainingRestSeconds { get; set; }
    }

    public class QuizSessionState
    {
        public bool IsActive { get; set; }
        public string Subject { get; set; }
        public string Difficulty { get; set; }
        public int CurrentQuestionIndex { get; set; }
        public List<string> QuestionIds { get; set; }
        public List<int> RetryCounts { get; set; }
        public string LastFeedback { get; set; }
    }

    public class RuntimeState
    {
        public string LastActiveDate { get; set; }
        public double CurrentSessionMinutes { get; set; }
        public double TodayUsageMinutes { get; set; }
        public double SessionAllowanceMinutes { get; set; }
        public double QuizBonusGrantedTodayMinutes { get; set; }
        public double ParentGrantedTodayMinutes { get; set; }
        public bool ReminderShown { get; set; }
        public bool IsLocked { get; set; }
        public string LockReason { get; set; }
        public string LockMessage { get; set; }
        public string RestEndsAtUtc { get; set; }
        public string CooldownEndsAtUtc { get; set; }
        public int QuizUnlockSuccessCountToday { get; set; }
        public QuizSessionState ActiveQuizSession { get; set; }
        public string LastHeartbeatUtc { get; set; }
    }

    public class AppSettings
    {
        public ChildProfile ChildProfile { get; set; }
        public TimePolicy TimePolicy { get; set; }
        public Dictionary<string, UnlockPack> UnlockPacks { get; set; }
        public string[] EnabledSubjects { get; set; }
        public string[] AllowedDifficulties { get; set; }
        public string ParentPasswordHash { get; set; }
        public string ParentPasswordSalt { get; set; }
        public string CreatedAtUtc { get; set; }
        public string UpdatedAtUtc { get; set; }
    }

    public class UnlockAttempt
    {
        public long Id { get; set; }
        public string Type { get; set; }
        public string Subject { get; set; }
        public string Difficulty { get; set; }
        public bool Success { get; set; }
        public int RewardMinutes { get; set; }
        public string AnsweredAtUtc { get; set; }
        public int DurationSeconds { get; set; }
        public string Note { get; set; }
    }

    public class ParentOverride
    {
        public long Id { get; set; }
        public int MinutesGranted { get; set; }
        public string Reason { get; set; }
        public string CreatedAtUtc { get; set; }
    }

    public class UsageEvent
    {
        public long Id { get; set; }
        public string Category { get; set; }
        public string TimestampUtc { get; set; }
        public string Payload { get; set; }
    }

    public class AppSnapshot
    {
        public AppSettings Settings { get; set; }
        public RuntimeState Runtime { get; set; }
        public List<UsageEvent> RecentEvents { get; set; }
        public List<UnlockAttempt> RecentAttempts { get; set; }
    }
}
