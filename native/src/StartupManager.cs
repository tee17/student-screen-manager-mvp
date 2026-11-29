using Microsoft.Win32;

namespace StudentScreenManagerNative
{
    public static class StartupManager
    {
        public static void ApplyAutoStart(bool enabled)
        {
            using (RegistryKey key = AppInfo.OpenStartupRunKey(true))
            {
                if (key == null)
                {
                    return;
                }

                if (enabled)
                {
                    key.SetValue(AppInfo.StartupValueName, "\"" + AppInfo.ExecutablePath + "\" guardian");
                }
                else
                {
                    key.DeleteValue(AppInfo.StartupValueName, false);
                }
            }
        }

        public static bool IsAutoStartEnabled()
        {
            using (RegistryKey key = AppInfo.OpenStartupRunKey(false))
            {
                if (key == null)
                {
                    return false;
                }

                object value = key.GetValue(AppInfo.StartupValueName);
                return value != null;
            }
        }
    }
}
