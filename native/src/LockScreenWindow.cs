using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

namespace StudentScreenManagerNative
{
    public class LockScreenWindow : Window
    {
        private readonly GuardianEngine _engine;
        private readonly ComboBox _subjectCombo;
        private readonly ComboBox _difficultyCombo;
        private readonly TextBlock _statusBlock;
        private readonly TextBlock _questionBlock;
        private readonly TextBlock _hintBlock;
        private readonly StackPanel _choicesPanel;
        private readonly PasswordBox _passwordBox;
        private readonly TextBlock _countdownBlock;
        private readonly Button _startRestButton;
        private readonly Button _startQuizButton;

        public LockScreenWindow(GuardianEngine engine, int left, int top, int width, int height)
        {
            _engine = engine;
            Left = left;
            Top = top;
            Width = width;
            Height = height;
            WindowStyle = WindowStyle.None;
            ResizeMode = ResizeMode.NoResize;
            WindowState = WindowState.Normal;
            Topmost = true;
            ShowInTaskbar = false;
            Background = new SolidColorBrush(Color.FromRgb(17, 24, 39));
            Focusable = true;
            PreviewKeyDown += OnPreviewKeyDown;

            Grid root = new Grid();
            root.Margin = new Thickness(36);
            root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
            Content = root;

            StackPanel titlePanel = new StackPanel();
            titlePanel.Children.Add(new TextBlock
            {
                Text = "先休息一下，再继续使用",
                FontSize = 36,
                FontWeight = FontWeights.Bold,
                Foreground = Brushes.White
            });
            titlePanel.Children.Add(new TextBlock
            {
                Margin = new Thickness(0, 10, 0, 0),
                Text = "你可以休息后自动恢复，也可以完成答题后获得奖励时长。",
                FontSize = 18,
                Foreground = new SolidColorBrush(Color.FromRgb(191, 219, 254))
            });
            root.Children.Add(titlePanel);
            Grid.SetRow(titlePanel, 0);

            Grid main = new Grid();
            main.Margin = new Thickness(0, 28, 0, 0);
            main.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1.2, GridUnitType.Star) });
            main.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            root.Children.Add(main);
            Grid.SetRow(main, 1);

            Border leftCard = MakeCard();
            main.Children.Add(leftCard);
            Grid.SetColumn(leftCard, 0);
            StackPanel leftStack = new StackPanel();
            leftCard.Child = leftStack;
            _statusBlock = new TextBlock
            {
                FontSize = 16,
                TextWrapping = TextWrapping.Wrap,
                Foreground = new SolidColorBrush(Color.FromRgb(75, 85, 99))
            };
            leftStack.Children.Add(_statusBlock);
            _countdownBlock = new TextBlock
            {
                Margin = new Thickness(0, 14, 0, 0),
                FontSize = 28,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(30, 64, 175))
            };
            leftStack.Children.Add(_countdownBlock);
            _questionBlock = new TextBlock
            {
                Margin = new Thickness(0, 24, 0, 0),
                FontSize = 20,
                FontWeight = FontWeights.Bold,
                TextWrapping = TextWrapping.Wrap,
                Foreground = new SolidColorBrush(Color.FromRgb(17, 24, 39))
            };
            leftStack.Children.Add(_questionBlock);
            _hintBlock = new TextBlock
            {
                Margin = new Thickness(0, 12, 0, 0),
                FontSize = 14,
                TextWrapping = TextWrapping.Wrap,
                Foreground = new SolidColorBrush(Color.FromRgb(180, 83, 9))
            };
            leftStack.Children.Add(_hintBlock);
            _choicesPanel = new StackPanel
            {
                Margin = new Thickness(0, 20, 0, 0)
            };
            leftStack.Children.Add(_choicesPanel);

            Border rightCard = MakeCard();
            rightCard.Margin = new Thickness(24, 0, 0, 0);
            main.Children.Add(rightCard);
            Grid.SetColumn(rightCard, 1);
            StackPanel rightStack = new StackPanel();
            rightCard.Child = rightStack;

            rightStack.Children.Add(MakeSectionTitle("恢复方式"));
            _startRestButton = MakeButton("休息 5 分钟后自动恢复");
            _startRestButton.Click += delegate
            {
                MessageBox.Show(_engine.StartRestUnlock(), AppInfo.AppName);
                RefreshView();
            };
            rightStack.Children.Add(_startRestButton);

            rightStack.Children.Add(MakeSectionTitle("答题恢复"));
            _subjectCombo = new ComboBox
            {
                Margin = new Thickness(0, 10, 0, 0),
                ItemsSource = Subjects.All,
                SelectedIndex = 0
            };
            rightStack.Children.Add(_subjectCombo);
            _difficultyCombo = new ComboBox
            {
                Margin = new Thickness(0, 10, 0, 0)
            };
            rightStack.Children.Add(_difficultyCombo);
            _startQuizButton = MakeButton("开始答题恢复");
            _startQuizButton.Click += delegate
            {
                string subject = _subjectCombo.SelectedItem as string;
                UnlockPackOption option = _difficultyCombo.SelectedItem as UnlockPackOption;
                if (option == null)
                {
                    return;
                }

                string error = _engine.StartQuiz(subject, option.Difficulty);
                if (!string.IsNullOrWhiteSpace(error))
                {
                    MessageBox.Show(error, AppInfo.AppName);
                }
                RefreshView();
            };
            rightStack.Children.Add(_startQuizButton);

            rightStack.Children.Add(MakeSectionTitle("家长放行"));
            _passwordBox = new PasswordBox
            {
                Margin = new Thickness(0, 10, 0, 0),
                Height = 34
            };
            rightStack.Children.Add(_passwordBox);
            Button parentUnlockButton = MakeButton("输入家长密码并放行");
            parentUnlockButton.Click += delegate
            {
                string message;
                if (_engine.ParentUnlock(_passwordBox.Password, out message))
                {
                    _passwordBox.Password = string.Empty;
                }
                MessageBox.Show(message, AppInfo.AppName);
                RefreshView();
            };
            rightStack.Children.Add(parentUnlockButton);

            Loaded += delegate { Focus(); RefreshView(); };
        }

        public void RefreshView()
        {
            _statusBlock.Text = _engine.GetLockMessage();
            _countdownBlock.Text = _engine.IsRestActive()
                ? "休息倒计时：" + Clock.SecondsToCountdown(_engine.GetRemainingRestSeconds())
                : (!string.IsNullOrWhiteSpace(_engine.GetRemainingCooldownText()) ? "答题冷却：" + _engine.GetRemainingCooldownText() : "今日剩余：" + _engine.GetDailyRemainingText());

            List<UnlockPackOption> options = _engine.GetAvailableUnlockPackOptions();
            _difficultyCombo.ItemsSource = options;
            if (options.Count > 0)
            {
                _difficultyCombo.SelectedIndex = 0;
            }

            _startRestButton.IsEnabled = _engine.CanStartRest();
            _startQuizButton.IsEnabled = !_engine.IsCooldownActive() && !_engine.IsRestActive();

            QuestionItem currentQuestion = _engine.GetCurrentQuizQuestion();
            _choicesPanel.Children.Clear();
            if (currentQuestion == null)
            {
                _questionBlock.Text = "选择一种恢复方式后，就可以继续使用电脑。";
                _hintBlock.Text = string.Empty;
                return;
            }

            _questionBlock.Text = currentQuestion.Prompt;
            UnlockPackOption selected = _difficultyCombo.SelectedItem as UnlockPackOption;
            bool showHint = selected != null && selected.HintsEnabled;
            _hintBlock.Text = showHint && !string.IsNullOrWhiteSpace(currentQuestion.Hint) ? "提示：" + currentQuestion.Hint : string.Empty;

            for (int i = 0; i < currentQuestion.Options.Length; i += 1)
            {
                int answerIndex = i;
                Button choice = new Button
                {
                    Content = currentQuestion.Options[i],
                    Margin = new Thickness(0, 0, 0, 10),
                    Height = 44,
                    Background = new SolidColorBrush(Color.FromRgb(224, 231, 255)),
                    BorderBrush = Brushes.Transparent
                };
                choice.Click += delegate
                {
                    QuizAnswerResult result = _engine.SubmitQuizAnswer(answerIndex);
                    MessageBox.Show(result.Message, AppInfo.AppName);
                    RefreshView();
                };
                _choicesPanel.Children.Add(choice);
            }
        }

        protected override void OnClosing(System.ComponentModel.CancelEventArgs e)
        {
            if (_engine.Runtime.IsLocked)
            {
                e.Cancel = true;
                Hide();
                Show();
                Activate();
                return;
            }

            base.OnClosing(e);
        }

        private void OnPreviewKeyDown(object sender, KeyEventArgs e)
        {
            if ((Keyboard.Modifiers & ModifierKeys.Alt) == ModifierKeys.Alt && e.SystemKey == Key.F4)
            {
                e.Handled = true;
            }
        }

        private static Border MakeCard()
        {
            return new Border
            {
                Background = new SolidColorBrush(Color.FromRgb(255, 255, 255)),
                CornerRadius = new CornerRadius(22),
                Padding = new Thickness(24)
            };
        }

        private static TextBlock MakeSectionTitle(string text)
        {
            return new TextBlock
            {
                Margin = new Thickness(0, 18, 0, 0),
                Text = text,
                FontSize = 16,
                FontWeight = FontWeights.Bold,
                Foreground = new SolidColorBrush(Color.FromRgb(17, 24, 39))
            };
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
