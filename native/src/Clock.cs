using System;
using System.Globalization;

namespace StudentScreenManagerNative
{
    public static class Clock
    {
        public static string TodayKey()
        {
            return DateTime.Now.ToString(AppInfo.DateFormat, CultureInfo.InvariantCulture);
        }

        public static DateTime UtcNow()
        {
            return DateTime.UtcNow;
        }

        public static string UtcNowText()
        {
            return DateTime.UtcNow.ToString("o", CultureInfo.InvariantCulture);
        }

        public static DateTime? ParseUtc(string value)
        {
            if (string.IsNullOrWhiteSpace(value))
            {
                return null;
            }

            DateTime parsed;
            if (DateTime.TryParse(value, CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind, out parsed))
            {
                return parsed;
            }

            return null;
        }

        public static string MinutesToText(double minutes)
        {
            if (minutes < 1)
            {
                return string.Format(CultureInfo.InvariantCulture, "{0:0} 秒", minutes * 60);
            }

            if (minutes >= 100)
            {
                return string.Format(CultureInfo.InvariantCulture, "{0:0} 分钟", minutes);
            }

            return string.Format(CultureInfo.InvariantCulture, "{0:0.0} 分钟", minutes);
        }

        public static string SecondsToCountdown(int totalSeconds)
        {
            if (totalSeconds < 0)
            {
                totalSeconds = 0;
            }

            TimeSpan span = TimeSpan.FromSeconds(totalSeconds);
            return string.Format(CultureInfo.InvariantCulture, "{0:D2}:{1:D2}", (int)span.TotalMinutes, span.Seconds);
        }
    }
}
