using System;
using System.Diagnostics;
using System.IO;
using Microsoft.Win32;

namespace StudentScreenManagerNative
{
    public static class AppInfo
    {
        public const string AppName = "学生屏幕管理软件";
        public const string AppVersion = "1.0.0-native";
        public const string CompanyName = "Student Screen Manager contributors";
        public const string GuardianMutexName = "Global\\StudentScreenManagerNative.Guardian";
        public const string WatchdogMutexName = "Global\\StudentScreenManagerNative.Watchdog";
        public const string ParentMutexName = "Global\\StudentScreenManagerNative.Parent";
        public const string StartupValueName = "StudentScreenManagerGuardian";
        public const string DateFormat = "yyyy-MM-dd";

        public static string ExecutablePath
        {
            get { return Process.GetCurrentProcess().MainModule.FileName; }
        }

        public static string DataDirectory
        {
            get
            {
                string overridePath = Environment.GetEnvironmentVariable("SSM_NATIVE_DATA_DIR");
                if (!string.IsNullOrWhiteSpace(overridePath))
                {
                    return EnsureUsableDirectory(overridePath);
                }

                string localAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                if (!string.IsNullOrWhiteSpace(localAppData))
                {
                    string candidate = Path.Combine(localAppData, "StudentScreenManagerNative");
                    string usable = TryEnsureUsableDirectory(candidate);
                    if (!string.IsNullOrWhiteSpace(usable))
                    {
                        return usable;
                    }
                }

                string fallback = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "runtime");
                return EnsureUsableDirectory(fallback);
            }
        }

        public static string DatabasePath
        {
            get { return Path.Combine(DataDirectory, "student-screen-manager.db"); }
        }

        public static string LogDirectory
        {
            get
            {
                string path = Path.Combine(DataDirectory, "logs");
                EnsureDirectory(path);
                return path;
            }
        }

        public static string RuntimeDirectory
        {
            get
            {
                string path = Path.Combine(DataDirectory, "runtime");
                EnsureDirectory(path);
                return path;
            }
        }

        public static string HeartbeatPath
        {
            get { return Path.Combine(RuntimeDirectory, "guardian-heartbeat.txt"); }
        }

        public static string GuardianPidPath
        {
            get { return Path.Combine(RuntimeDirectory, "guardian.pid"); }
        }

        public static string AppLogPath
        {
            get { return Path.Combine(LogDirectory, "app.log"); }
        }

        public static RegistryKey OpenStartupRunKey(bool writable)
        {
            return Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Run", writable);
        }

        public static void EnsureDirectory(string path)
        {
            if (!Directory.Exists(path))
            {
                Directory.CreateDirectory(path);
            }
        }

        private static string TryEnsureUsableDirectory(string path)
        {
            try
            {
                return EnsureUsableDirectory(path);
            }
            catch
            {
                return string.Empty;
            }
        }

        private static string EnsureUsableDirectory(string path)
        {
            EnsureDirectory(path);
            string probePath = Path.Combine(path, ".write-probe");
            File.WriteAllText(probePath, "ok");
            if (File.Exists(probePath))
            {
                File.Delete(probePath);
            }
            return path;
        }
    }
}
