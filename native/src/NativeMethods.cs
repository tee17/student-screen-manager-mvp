using System;
using System.Runtime.InteropServices;

namespace StudentScreenManagerNative
{
    public static class NativeMethods
    {
        [StructLayout(LayoutKind.Sequential)]
        private struct LASTINPUTINFO
        {
            public uint cbSize;
            public uint dwTime;
        }

        [DllImport("user32.dll")]
        private static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);

        public static double GetIdleSeconds()
        {
            LASTINPUTINFO info = new LASTINPUTINFO();
            info.cbSize = (uint)Marshal.SizeOf(info);
            if (!GetLastInputInfo(ref info))
            {
                return 0;
            }

            uint tickCount = unchecked((uint)Environment.TickCount);
            return (tickCount - info.dwTime) / 1000.0;
        }
    }
}
