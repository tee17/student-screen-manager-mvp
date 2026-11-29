using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using System.Windows.Threading;

namespace StudentScreenManagerNative
{
    public class GuardianAppWindow : Window
    {
        private readonly GuardianEngine _engine;
        private readonly DispatcherTimer _timer;
        private DateTime _lastTickLocal;
        private readonly Label _statusLabel;
        private readonly Label _todayUsageLabel;
        private readonly Label _sessionUsageLabel;
        private readonly Label _sessionRemainingLabel;
        private readonly Label _dailyRemainingLabel;
        private readonly Label _bonusLabel;
        private readonly TextBlock _rulesText;
        private readonly TextBlock _lockText;
        private readonly ListBox _eventList;
        private List<Window> _lockWindows;
        private bool _lockShellOpen;

        public GuardianAppWindow(GuardianEngine engine)
        {
            _engine = engine;
            _lastTickLocal = DateTime.Now;
            Title = AppInfo.AppName + " · Guardian";
            Width = 980;
            Height = 720;
            MinWidth = 900;
            MinHeight = 640;
            Background = new SolidColorBrush(Color.FromRgb(246, 240, 229));

            Grid root = new Grid();
            root.Margin = new Thickness(20);
            root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
            Content = root;

            StackPanel header = new StackPanel();
            header.Orientation = Orientation.Vertical;
            root.Children.Add(header);
            Grid.SetRow(header, 0);
            header.Children.Add(new TextBlock
            {
                Text = AppInfo.AppName,
                FontSize = 30,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(25, 62, 43))
            });
            header.Children.Add(new TextBlock
            {
                Text = "Windows 家庭单机版 Guardian 运行中",
                Margin = new Thickness(0, 6, 0, 0),
                FontSize = 14,
                Foreground = new SolidColorBrush(Color.FromRgb(98, 112, 94))
            });

            Grid main = new Grid();
            main.Margin = new Thickness(0, 20, 0, 0);
            main.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(2, GridUnitType.Star) });
            main.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1.1, GridUnitType.Star) });
            root.Children.Add(main);
            Grid.SetRow(main, 1);

            Grid left = new Grid();
            left.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1.1, GridUnitType.Star) });
            left.RowDefinitions.Add(new RowDefinition { Height = new GridLength(0.9, GridUnitType.Star) });
            main.Children.Add(left);
            Grid.SetColumn(left, 0);

            Border metricCard = MakeCard();
            left.Children.Add(metricCard);
            Grid.SetRow(metricCard, 0);
            UniformGrid metricGrid = new UniformGrid();
            metricGrid.Columns = 2;
            metricGrid.Rows = 3;
            metricCard.Child = metricGrid;
            _statusLabel = AddMetric(metricGrid, "系统状态");
            _todayUsageLabel = AddMetric(metricGrid, "今日使用");
            _sessionUsageLabel = AddMetric(metricGrid, "本次连续使用");
            _sessionRemainingLabel = AddMetric(metricGrid, "本轮剩余");
            _dailyRemainingLabel = AddMetric(metricGrid, "今日剩余");
            _bonusLabel = AddMetric(metricGrid, "今日恢复奖励");

            Border detailCard = MakeCard();
            detailCard.Margin = new Thickness(0, 16, 0, 0);
            left.Children.Add(detailCard);
            Grid.SetRow(detailCard, 1);
            StackPanel detailStack = new StackPanel();
            detailCard.Child = detailStack;
            detailStack.Children.Add(new TextBlock
            {
                Text = "当前规则",
                FontWeight = FontWeights.Bold,
                FontSize = 16,
                Foreground = new SolidColorBrush(Color.FromRgb(89, 62, 54))
            });
            _rulesText = new TextBlock
            {
                Margin = new Thickness(0, 10, 0, 12),
                FontSize = 14,
                TextWrapping = TextWrapping.Wrap,
                Foreground = new SolidColorBrush(Color.FromRgb(38, 70, 83))
            };
            detailStack.Children.Add(_rulesText);
            detailStack.Children.Add(new TextBlock
            {
                Text = "最近提示",
                FontWeight = FontWeights.Bold,
                FontSize = 16,
                Foreground = new SolidColorBrush(Color.FromRgb(89, 62, 54))
            });
            _lockText = new TextBlock
            {
                Margin = new Thickness(0, 10, 0, 0),
                FontSize = 14,
                TextWrapping = TextWrapping.Wrap,
                Foreground = new SolidColorBrush(Color.FromRgb(156, 102, 68))
            };
            detailStack.Children.Add(_lockText);

            Border sideCard = MakeCard();
            sideCard.Margin = new Thickness(16, 0, 0, 0);
            main.Children.Add(sideCard);
            Grid.SetColumn(sideCard, 1);
            Grid sideGrid = new Grid();
            sideGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            sideGrid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            sideGrid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
            sideCard.Child = sideGrid;

            StackPanel actions = new StackPanel();
            actions.Children.Add(new TextBlock
            {
                Text = "快捷操作",
                FontWeight = FontWeights.Bold,
                FontSize = 16,
                Foreground = new SolidColorBrush(Color.FromRgb(89, 62, 54))
            });
            Button parentButton = MakeButton("打开家长端");
            parentButton.Click += delegate { ProcessLauncher.LaunchMode("parent"); };
            actions.Children.Add(parentButton);
            Button manualLockButton = MakeButton("立即进入锁定");
            manualLockButton.Click += delegate
            {
                _engine.ManualLock();
                EnsureLockShell();
                Refresh();
            };
            actions.Children.Add(manualLockButton);
            Button watchdogButton = MakeButton("启动守护进程");
            watchdogButton.Click += delegate { ProcessLauncher.LaunchMode("watchdog"); };
            actions.Children.Add(watchdogButton);
            sideGrid.Children.Add(actions);
            Grid.SetRow(actions, 0);

            sideGrid.Children.Add(new TextBlock
            {
                Text = "最近事件",
                Margin = new Thickness(0, 16, 0, 8),
                FontWeight = FontWeights.Bold,
                FontSize = 16,
                Foreground = new SolidColorBrush(Color.FromRgb(89, 62, 54))
            });
            Grid.SetRow(sideGrid.Children[1], 1);

            _eventList = new ListBox
            {
                BorderThickness = new Thickness(0),
                Background = Brushes.Transparent,
                FontSize = 13
            };
            sideGrid.Children.Add(_eventList);
            Grid.SetRow(_eventList, 2);

            _timer = new DispatcherTimer();
            _timer.Interval = TimeSpan.FromSeconds(1);
            _timer.Tick += OnTick;
            _timer.Start();

            Closed += delegate
            {
                _timer.Stop();
                CloseLockShell();
            };

            Refresh();
        }

        private void OnTick(object sender, EventArgs e)
        {
            DateTime now = DateTime.Now;
            double deltaMinutes = (now - _lastTickLocal).TotalMinutes;
            _lastTickLocal = now;
            if (NativeMethods.GetIdleSeconds() < 120)
            {
                _engine.Tick(deltaMinutes);
            }
            else
            {
                _engine.Heartbeat();
            }

            if (_engine.Runtime.IsLocked)
            {
                EnsureLockShell();
            }
            else if (_lockShellOpen)
            {
                CloseLockShell();
            }

            Refresh();
        }

        private void Refresh()
        {
            _statusLabel.Content = _engine.GetStatusText();
            _todayUsageLabel.Content = _engine.GetTodayUsageText();
            _sessionUsageLabel.Content = _engine.GetCurrentSessionText();
            _sessionRemainingLabel.Content = _engine.GetSessionRemainingText();
            _dailyRemainingLabel.Content = _engine.GetDailyRemainingText();
            _bonusLabel.Content = _engine.GetQuizBonusText();
            _rulesText.Text = _engine.GetRulesSummary();
            _lockText.Text = _engine.GetLockMessage();
            AppSnapshot snapshot = _engine.GetSnapshot();
            _eventList.ItemsSource = snapshot.RecentEvents.Select(item => item.TimestampUtc + " · " + item.Category + " · " + item.Payload).ToList();
        }

        private void EnsureLockShell()
        {
            if (_lockShellOpen)
            {
                foreach (Window window in _lockWindows)
                {
                    LockScreenWindow lockWindow = window as LockScreenWindow;
                    if (lockWindow != null)
                    {
                        lockWindow.RefreshView();
                    }
                }
                return;
            }

            _lockWindows = new List<Window>();
            foreach (System.Windows.Forms.Screen screen in System.Windows.Forms.Screen.AllScreens)
            {
                LockScreenWindow lockWindow = new LockScreenWindow(_engine, screen.Bounds.Left, screen.Bounds.Top, screen.Bounds.Width, screen.Bounds.Height);
                lockWindow.Show();
                _lockWindows.Add(lockWindow);
            }
            _lockShellOpen = true;
        }

        private void CloseLockShell()
        {
            if (_lockWindows != null)
            {
                foreach (Window window in _lockWindows.ToList())
                {
                    window.Close();
                }
            }
            _lockWindows = new List<Window>();
            _lockShellOpen = false;
        }

        private static Border MakeCard()
        {
            return new Border
            {
                Background = new SolidColorBrush(Color.FromRgb(255, 253, 248)),
                CornerRadius = new CornerRadius(18),
                Padding = new Thickness(18)
            };
        }

        private static Label AddMetric(Panel parent, string title)
        {
            StackPanel panel = new StackPanel();
            panel.Margin = new Thickness(8);
            panel.Children.Add(new TextBlock
            {
                Text = title,
                FontWeight = FontWeights.Bold,
                FontSize = 14,
                Foreground = new SolidColorBrush(Color.FromRgb(90, 62, 54))
            });
            Label value = new Label
            {
                Margin = new Thickness(0, 10, 0, 0),
                FontSize = 22,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(11, 60, 73))
            };
            panel.Children.Add(value);
            parent.Children.Add(panel);
            return value;
        }

        private static Button MakeButton(string text)
        {
            return new Button
            {
                Content = text,
                Height = 38,
                Margin = new Thickness(0, 10, 0, 0),
                Background = new SolidColorBrush(Color.FromRgb(27, 67, 50)),
                Foreground = Brushes.White,
                BorderBrush = Brushes.Transparent
            };
        }
    }
}
