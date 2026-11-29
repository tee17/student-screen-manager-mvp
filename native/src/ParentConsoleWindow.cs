using System;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace StudentScreenManagerNative
{
    public class ParentConsoleWindow : Window
    {
        private readonly GuardianEngine _engine;
        private readonly TextBox _childNameBox;
        private readonly ComboBox _gradeBandCombo;
        private readonly TextBox _ageBox;
        private readonly TextBox _quietStartBox;
        private readonly TextBox _quietEndBox;
        private readonly PasswordBox _passwordBox;
        private readonly CheckBox _autoStartCheck;
        private readonly ListBox _reportList;
        private readonly Label _dailyLimitLabel;
        private readonly Label _sessionLimitLabel;
        private readonly Label _reminderLabel;
        private readonly Slider _dailySlider;
        private readonly Slider _sessionSlider;
        private readonly Slider _reminderSlider;

        public ParentConsoleWindow(GuardianEngine engine)
        {
            _engine = engine;
            Title = AppInfo.AppName + " · 家长端";
            Width = 1080;
            Height = 760;
            Background = new SolidColorBrush(Color.FromRgb(244, 239, 231));

            Grid root = new Grid();
            root.Margin = new Thickness(20);
            root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1.2, GridUnitType.Star) });
            root.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(0.8, GridUnitType.Star) });
            Content = root;

            Border leftCard = MakeCard();
            root.Children.Add(leftCard);
            Grid.SetColumn(leftCard, 0);
            ScrollViewer scroll = new ScrollViewer();
            scroll.VerticalScrollBarVisibility = ScrollBarVisibility.Auto;
            leftCard.Child = scroll;

            StackPanel form = new StackPanel();
            scroll.Content = form;

            form.Children.Add(MakeTitle("家长配置"));
            form.Children.Add(MakeFieldLabel("学生姓名"));
            _childNameBox = new TextBox { Height = 34, Text = _engine.Settings.ChildProfile.ChildName };
            form.Children.Add(_childNameBox);

            form.Children.Add(MakeFieldLabel("年龄"));
            _ageBox = new TextBox { Height = 34, Text = _engine.Settings.ChildProfile.Age.ToString() };
            form.Children.Add(_ageBox);

            form.Children.Add(MakeFieldLabel("年级带"));
            _gradeBandCombo = new ComboBox { Height = 34, ItemsSource = GradeBands.All, SelectedItem = _engine.Settings.ChildProfile.GradeBand };
            _gradeBandCombo.SelectionChanged += delegate
            {
                TimePolicy policy = PolicyCatalog.CreateTimePolicy(_gradeBandCombo.SelectedItem as string);
                _reminderSlider.Value = policy.ReminderMinutes;
                _sessionSlider.Value = policy.SessionLimitMinutes;
                _dailySlider.Value = policy.DailyLimitMinutes;
                RefreshSliderLabels();
            };
            form.Children.Add(_gradeBandCombo);

            form.Children.Add(MakeFieldLabel("提醒阈值（分钟）"));
            _reminderSlider = new Slider { Minimum = 10, Maximum = 60, Value = _engine.Settings.TimePolicy.ReminderMinutes, TickFrequency = 5, IsSnapToTickEnabled = true };
            _reminderLabel = new Label();
            form.Children.Add(_reminderSlider);
            form.Children.Add(_reminderLabel);

            form.Children.Add(MakeFieldLabel("单次锁定阈值（分钟）"));
            _sessionSlider = new Slider { Minimum = 15, Maximum = 80, Value = _engine.Settings.TimePolicy.SessionLimitMinutes, TickFrequency = 5, IsSnapToTickEnabled = true };
            _sessionLimitLabel = new Label();
            form.Children.Add(_sessionSlider);
            form.Children.Add(_sessionLimitLabel);

            form.Children.Add(MakeFieldLabel("每日上限（分钟）"));
            _dailySlider = new Slider { Minimum = 30, Maximum = 240, Value = _engine.Settings.TimePolicy.DailyLimitMinutes, TickFrequency = 5, IsSnapToTickEnabled = true };
            _dailyLimitLabel = new Label();
            form.Children.Add(_dailySlider);
            form.Children.Add(_dailyLimitLabel);

            _reminderSlider.ValueChanged += delegate { RefreshSliderLabels(); };
            _sessionSlider.ValueChanged += delegate { RefreshSliderLabels(); };
            _dailySlider.ValueChanged += delegate { RefreshSliderLabels(); };

            form.Children.Add(MakeFieldLabel("安静时段开始"));
            _quietStartBox = new TextBox { Height = 34, Text = _engine.Settings.TimePolicy.QuietHoursStart };
            form.Children.Add(_quietStartBox);
            form.Children.Add(MakeFieldLabel("安静时段结束"));
            _quietEndBox = new TextBox { Height = 34, Text = _engine.Settings.TimePolicy.QuietHoursEnd };
            form.Children.Add(_quietEndBox);

            form.Children.Add(MakeFieldLabel("家长密码"));
            _passwordBox = new PasswordBox { Height = 34 };
            form.Children.Add(_passwordBox);

            _autoStartCheck = new CheckBox
            {
                Margin = new Thickness(0, 14, 0, 0),
                Content = "开机自动启动 Guardian",
                IsChecked = StartupManager.IsAutoStartEnabled()
            };
            form.Children.Add(_autoStartCheck);

            Button saveButton = MakeButton("保存配置");
            saveButton.Click += OnSave;
            form.Children.Add(saveButton);

            Button forceUnlockButton = MakeButton("用当前密码立即放行 30 分钟");
            forceUnlockButton.Click += delegate
            {
                string message;
                if (_engine.ParentUnlock(_passwordBox.Password, out message))
                {
                    MessageBox.Show(message, AppInfo.AppName);
                }
                else
                {
                    MessageBox.Show(message, AppInfo.AppName);
                }
                RefreshReport();
            };
            form.Children.Add(forceUnlockButton);

            Button startGuardianButton = MakeButton("启动 Guardian");
            startGuardianButton.Click += delegate { ProcessLauncher.LaunchMode("guardian"); };
            form.Children.Add(startGuardianButton);

            Border rightCard = MakeCard();
            rightCard.Margin = new Thickness(16, 0, 0, 0);
            root.Children.Add(rightCard);
            Grid.SetColumn(rightCard, 1);
            StackPanel reportPanel = new StackPanel();
            rightCard.Child = reportPanel;
            reportPanel.Children.Add(MakeTitle("今日概览"));
            _reportList = new ListBox
            {
                BorderThickness = new Thickness(0),
                Background = Brushes.Transparent,
                FontSize = 14
            };
            reportPanel.Children.Add(_reportList);

            RefreshSliderLabels();
            RefreshReport();
        }

        private void OnSave(object sender, RoutedEventArgs e)
        {
            int age = 11;
            int.TryParse(_ageBox.Text, out age);
            AppSettings settings = _engine.Settings;
            settings.ChildProfile.ChildName = string.IsNullOrWhiteSpace(_childNameBox.Text) ? "学生" : _childNameBox.Text.Trim();
            settings.ChildProfile.Age = age;
            settings.ChildProfile.GradeBand = _gradeBandCombo.SelectedItem as string ?? GradeBands.PrimaryUpper;
            settings.TimePolicy.ReminderMinutes = (int)_reminderSlider.Value;
            settings.TimePolicy.SessionLimitMinutes = (int)_sessionSlider.Value;
            settings.TimePolicy.DailyLimitMinutes = (int)_dailySlider.Value;
            settings.TimePolicy.QuietHoursStart = _quietStartBox.Text.Trim();
            settings.TimePolicy.QuietHoursEnd = _quietEndBox.Text.Trim();
            settings.TimePolicy.AutoStartEnabled = _autoStartCheck.IsChecked == true;
            if (!string.IsNullOrWhiteSpace(_passwordBox.Password))
            {
                string salt = SecurityUtil.CreateSalt();
                settings.ParentPasswordSalt = salt;
                settings.ParentPasswordHash = SecurityUtil.HashPassword(_passwordBox.Password, salt);
            }
            settings.AllowedDifficulties = PolicyCatalog.GetAllowedDifficulties(settings.ChildProfile.GradeBand);
            _engine.UpdateSettings(settings);
            StartupManager.ApplyAutoStart(settings.TimePolicy.AutoStartEnabled);
            MessageBox.Show("配置已保存。", AppInfo.AppName);
            RefreshReport();
        }

        private void RefreshSliderLabels()
        {
            _reminderLabel.Content = ((int)_reminderSlider.Value) + " 分钟";
            _sessionLimitLabel.Content = ((int)_sessionSlider.Value) + " 分钟";
            _dailyLimitLabel.Content = ((int)_dailySlider.Value) + " 分钟";
        }

        private void RefreshReport()
        {
            AppSnapshot snapshot = _engine.GetSnapshot();
            _reportList.ItemsSource = new string[]
            {
                "学生：" + snapshot.Settings.ChildProfile.ChildName,
                "年级带：" + snapshot.Settings.ChildProfile.GradeBand,
                "今日使用：" + _engine.GetTodayUsageText(),
                "当前状态：" + _engine.GetStatusText(),
                "单次剩余：" + _engine.GetSessionRemainingText(),
                "今日剩余：" + _engine.GetDailyRemainingText(),
                "答题奖励：" + _engine.GetQuizBonusText(),
                "今日答题恢复次数：" + snapshot.Runtime.QuizUnlockSuccessCountToday,
                "自动启动：" + (StartupManager.IsAutoStartEnabled() ? "已开启" : "未开启"),
                "最近事件数：" + snapshot.RecentEvents.Count,
                "最近答题数：" + snapshot.RecentAttempts.Count
            };
        }

        private static Border MakeCard()
        {
            return new Border
            {
                Background = new SolidColorBrush(Color.FromRgb(255, 252, 247)),
                CornerRadius = new CornerRadius(18),
                Padding = new Thickness(20)
            };
        }

        private static TextBlock MakeTitle(string text)
        {
            return new TextBlock
            {
                Text = text,
                FontSize = 24,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(25, 62, 43))
            };
        }

        private static TextBlock MakeFieldLabel(string text)
        {
            return new TextBlock
            {
                Margin = new Thickness(0, 16, 0, 6),
                Text = text,
                FontSize = 14,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(89, 62, 54))
            };
        }

        private static Button MakeButton(string text)
        {
            return new Button
            {
                Content = text,
                Height = 38,
                Margin = new Thickness(0, 14, 0, 0),
                Background = new SolidColorBrush(Color.FromRgb(27, 67, 50)),
                Foreground = Brushes.White,
                BorderBrush = Brushes.Transparent
            };
        }
    }
}
