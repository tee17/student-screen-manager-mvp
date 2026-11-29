using System;
using System.IO;
using System.Text;

namespace StudentScreenManagerNative
{
    public static class Logger
    {
        private static readonly object SyncRoot = new object();

        public static void Info(string message)
        {
            Write("INFO", message);
        }

        public static void Error(string message)
        {
            Write("ERROR", message);
        }

        public static void Error(string message, Exception ex)
        {
            Write("ERROR", message + Environment.NewLine + ex);
        }

        private static void Write(string level, string message)
        {
            lock (SyncRoot)
            {
                string line = string.Format("{0:u} [{1}] {2}", DateTime.UtcNow, level, message);
                File.AppendAllText(AppInfo.AppLogPath, line + Environment.NewLine, Encoding.UTF8);
            }
        }
    }
}
