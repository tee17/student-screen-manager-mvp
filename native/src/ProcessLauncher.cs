using System;
using System.Diagnostics;

namespace StudentScreenManagerNative
{
    public static class ProcessLauncher
    {
        public static void LaunchMode(string mode)
        {
            ProcessStartInfo startInfo = new ProcessStartInfo();
            startInfo.FileName = AppInfo.ExecutablePath;
            startInfo.Arguments = mode;
            startInfo.UseShellExecute = true;
            Process.Start(startInfo);
        }

        public static bool IsGuardianAlive()
        {
            try
            {
                string text = System.IO.File.Exists(AppInfo.GuardianPidPath) ? System.IO.File.ReadAllText(AppInfo.GuardianPidPath).Trim() : string.Empty;
                int pid;
                if (!int.TryParse(text, out pid))
                {
                    return false;
                }

                Process process = Process.GetProcessById(pid);
                return !process.HasExited;
            }
            catch
            {
                return false;
            }
        }
    }
}
