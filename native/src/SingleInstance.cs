using System;
using System.Threading;

namespace StudentScreenManagerNative
{
    public sealed class SingleInstance : IDisposable
    {
        private readonly Mutex _mutex;
        public bool IsOwner { get; private set; }

        public SingleInstance(string name)
        {
            bool createdNew;
            _mutex = new Mutex(true, name, out createdNew);
            IsOwner = createdNew;
        }

        public void Dispose()
        {
            if (IsOwner)
            {
                _mutex.ReleaseMutex();
            }

            _mutex.Dispose();
        }
    }
}
