using System;
using System.IO;

namespace StudentScreenManagerNative
{
    public static class SmokeVerifier
    {
        public static int Run()
        {
            try
            {
                SqliteStore store = new SqliteStore(AppInfo.DatabasePath);
                GuardianEngine engine = new GuardianEngine(store);

                engine.Tick(1);
                string before = engine.GetTodayUsageText();
                engine.ManualLock();
                string lockMessage = engine.GetLockMessage();

                string message;
                bool unlocked = engine.ParentUnlock("1234", out message);

                File.WriteAllText(Path.Combine(AppInfo.RuntimeDirectory, "smoke-result.txt"),
                    "today=" + before + Environment.NewLine +
                    "lockMessage=" + lockMessage + Environment.NewLine +
                    "parentUnlock=" + unlocked + Environment.NewLine +
                    "message=" + message);
                return unlocked ? 0 : 1;
            }
            catch (Exception ex)
            {
                File.WriteAllText(Path.Combine(AppInfo.RuntimeDirectory, "smoke-result.txt"), ex.ToString());
                return 2;
            }
        }
    }
}
