using System;
using System.Windows;
using System.Windows.Controls;

namespace StudentScreenManagerNativeProbe
{
    public static class Program
    {
        [STAThread]
        public static void Main()
        {
            var app = new Application();
            var window = new Window
            {
                Title = "WPF Probe",
                Width = 360,
                Height = 180,
                Content = new TextBlock
                {
                    Text = "WPF compile probe succeeded.",
                    FontSize = 20,
                    VerticalAlignment = VerticalAlignment.Center,
                    HorizontalAlignment = HorizontalAlignment.Center
                }
            };
            app.Run(window);
        }
    }
}
