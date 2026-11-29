using System;
using System.Linq;
using System.Windows;

namespace StudentScreenManagerNative
{
    public static class Program
    {
        [STAThread]
        public static void Main(string[] args)
        {
            string mode = args != null && args.Length > 0 ? args[0].Trim().ToLowerInvariant() : "guardian";
            SqliteStore store = new SqliteStore(AppInfo.DatabasePath);
            GuardianEngine engine = new GuardianEngine(store);

            if (mode == "guardian")
            {
                using (SingleInstance instance = new SingleInstance(AppInfo.GuardianMutexName))
                {
                    if (!instance.IsOwner)
                    {
                        return;
                    }

                    StartupManager.ApplyAutoStart(engine.Settings.TimePolicy.AutoStartEnabled);
                    RunWindow(new GuardianAppWindow(engine));
                    return;
                }
            }

            if (mode == "parent")
            {
                using (SingleInstance instance = new SingleInstance(AppInfo.ParentMutexName))
                {
                    if (!instance.IsOwner)
                    {
                        return;
                    }

                    RunWindow(new ParentConsoleWindow(engine));
                    return;
                }
            }

            if (mode == "watchdog")
            {
                using (SingleInstance instance = new SingleInstance(AppInfo.WatchdogMutexName))
                {
                    if (!instance.IsOwner)
                    {
                        return;
                    }

                    RunWindow(new WatchdogWindow());
                    return;
                }
            }

            if (mode == "lock")
            {
                RunLockShell(engine);
                return;
            }

            if (mode == "smoke")
            {
                Environment.Exit(SmokeVerifier.Run());
                return;
            }

            RunWindow(new GuardianAppWindow(engine));
        }

        private static void RunWindow(Window window)
        {
            Application app = new Application();
            app.Run(window);
        }

        private static void RunLockShell(GuardianEngine engine)
        {
            Application app = new Application();
            foreach (System.Windows.Forms.Screen screen in System.Windows.Forms.Screen.AllScreens)
            {
                LockScreenWindow window = new LockScreenWindow(engine, screen.Bounds.Left, screen.Bounds.Top, screen.Bounds.Width, screen.Bounds.Height);
                if (screen == System.Windows.Forms.Screen.AllScreens.First())
                {
                    app.MainWindow = window;
                }
                window.Show();
            }
            app.Run();
        }
    }
}
