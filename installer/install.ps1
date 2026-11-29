param(
    [string]$PayloadZip = "payload.zip",
    [string]$InstallDir = ""
)

$ErrorActionPreference = "Stop"

$appName = "学生电脑屏幕管理软件"
$appVersion = "1.0.0"
$publisher = "OpenAI Codex"
$exeName = "StudentScreenManager.exe"
$appDirName = "StudentScreenManagerMVP"
$uninstallKey = "StudentScreenManagerMVP"

if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    $InstallDir = Join-Path $env:LOCALAPPDATA $appDirName
}

$sourceDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$payloadPath = Join-Path $sourceDir $PayloadZip
$targetAppDir = Join-Path $InstallDir "app"
$desktopShortcut = Join-Path ([Environment]::GetFolderPath("Desktop")) "$appName.lnk"
$startMenuDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
$startMenuShortcut = Join-Path $startMenuDir "$appName.lnk"
$uninstallScript = Join-Path $InstallDir "uninstall.ps1"
$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$uninstallKey"

New-Item -ItemType Directory -Force -Path $targetAppDir | Out-Null
if (-not (Test-Path $payloadPath)) {
    throw "未找到安装载荷：$payloadPath"
}

Get-ChildItem -LiteralPath $targetAppDir -Force -ErrorAction SilentlyContinue | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
Expand-Archive -LiteralPath $payloadPath -DestinationPath $targetAppDir -Force

$shell = New-Object -ComObject WScript.Shell
$desktopLink = $shell.CreateShortcut($desktopShortcut)
$desktopLink.TargetPath = Join-Path $targetAppDir $exeName
$desktopLink.WorkingDirectory = $targetAppDir
$desktopLink.Save()

$menuLink = $shell.CreateShortcut($startMenuShortcut)
$menuLink.TargetPath = Join-Path $targetAppDir $exeName
$menuLink.WorkingDirectory = $targetAppDir
$menuLink.Save()

$uninstallContent = @"
`$ErrorActionPreference = 'Stop'
`$installDir = '$InstallDir'
`$desktopShortcut = '$desktopShortcut'
`$startMenuShortcut = '$startMenuShortcut'
`$regPath = '$regPath'
if (Test-Path `$desktopShortcut) { Remove-Item -LiteralPath `$desktopShortcut -Force }
if (Test-Path `$startMenuShortcut) { Remove-Item -LiteralPath `$startMenuShortcut -Force }
if (Test-Path `$regPath) { Remove-Item -Path `$regPath -Recurse -Force }
if (Test-Path `$installDir) { Remove-Item -LiteralPath `$installDir -Recurse -Force }
"@
Set-Content -LiteralPath $uninstallScript -Value $uninstallContent -Encoding UTF8

New-Item -Path $regPath -Force | Out-Null
Set-ItemProperty -Path $regPath -Name "DisplayName" -Value $appName
Set-ItemProperty -Path $regPath -Name "DisplayVersion" -Value $appVersion
Set-ItemProperty -Path $regPath -Name "Publisher" -Value $publisher
Set-ItemProperty -Path $regPath -Name "InstallLocation" -Value $InstallDir
Set-ItemProperty -Path $regPath -Name "DisplayIcon" -Value (Join-Path $targetAppDir $exeName)
Set-ItemProperty -Path $regPath -Name "UninstallString" -Value "powershell.exe -ExecutionPolicy Bypass -File `"$uninstallScript`""

Write-Host "安装完成：$InstallDir"
