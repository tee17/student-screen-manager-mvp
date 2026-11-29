@echo off
setlocal

set CSC=C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe
set ROOT=%~dp0
set SRC=%ROOT%src
set OUT=%ROOT%bin
set SQLITE_NATIVE_DLL=%USERPROFILE%\.nuget\packages\sqlitepclraw.lib.e_sqlite3\2.1.6\runtimes\win-x64\native\e_sqlite3.dll

if not exist "%OUT%" mkdir "%OUT%"

"%CSC%" /nologo /target:winexe /out:"%OUT%\StudentScreenManagerNative.exe" /langversion:default ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF\PresentationCore.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF\PresentationFramework.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF\WindowsBase.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF\UIAutomationTypes.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Xaml.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Web.Extensions.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Data.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Core.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.dll" ^
 /reference:"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\System.Windows.Forms.dll" ^
 "%SRC%\*.cs"

copy /Y "%SQLITE_NATIVE_DLL%" "%OUT%" >nul

endlocal
