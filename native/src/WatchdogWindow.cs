using System;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Threading;

namespace StudentScreenManagerNative
{
    public class WatchdogWindow : Window
    {
        private readonly DispatcherTimer _timer;
        private readonly TextBlock _statusText;

        public WatchdogWindow()
        {
            Title = AppInfo.AppName + " · Watchdog";
            Width = 420;
            Height = 220;
            Background = new SolidColorBrush(Color.FromRgb(243, 244, 246));
            WindowStartupLocation = WindowStartupLocation.CenterScreen;

            StackPanel root = new StackPanel();
            root.Margin = new Thickness(24);
            Content = root;
            root.Children.Add(new TextBlock
            {
                Text = "守护进程已启动",
                FontSize = 24,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(25, 62, 43))
            });
            _statusText = new TextBlock
            {
                Margin = new Thickness(0, 16, 0, 0),
                FontSize = 14,
                TextWrapping = TextWrapping.Wrap,
                Foreground = new SolidColorBrush(Color.FromRgb(75, 85, 99))
            };
            root.Children.Add(_statusText);

            _timer = new DispatcherTimer();
            _timer.Interval = TimeSpan.FromSeconds(5);
            _timer.Tick += OnTick;
            _timer.Start();
            Closed += delegate { _timer.Stop(); };

            OnTick(null, EventArgs.Empty);
        }

        private void OnTick(object sender, EventArgs e)
        {
            bool alive = ProcessLauncher.IsGuardianAlive();
            string heartbeat = File.Exists(AppInfo.HeartbeatPath) ? File.ReadAllText(AppInfo.HeartbeatPath) : "无";
            if (!alive)
            {
                _statusText.Text = "Guardian 未运行，正在尝试拉起。" + Environment.NewLine + "最近心跳：" + heartbeat;
                ProcessLauncher.LaunchMode("guardian");
                Logger.Info("watchdog: guardian not alive, relaunched.");
                return;
            }

            _statusText.Text = "Guardian 正常运行。" + Environment.NewLine + "最近心跳：" + heartbeat;
        }
    }
}
