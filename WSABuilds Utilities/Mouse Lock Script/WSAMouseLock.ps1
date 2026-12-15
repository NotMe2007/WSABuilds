# WSAMouseLock
# Version: 0.0.1a
#
#
# This file is part of the WSABuilds project.
#
# WSAMouseLock is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# WSAMouseLock is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with WSAMouseLock.  If not, see <https://www.gnu.org/licenses/>.
#
# Copyright (C) 2026 NotMe2007
#
#
# What it does:
#   Runs in the background. While a chosen Android game is the window in front
#   and the mouse is over it, the Windows cursor is kept inside the window and
#   hidden, so only the game's own cursor shows. Pressing Win or Alt (Win+V,
#   Alt+Tab, ...) gives the normal cursor back until the game is clicked again.
#
# Why:
#   WSA does not lock the mouse for Android games. In games that draw their own
#   cursor (Roblox and other native game engines) two cursors show at once,
#   and turning the camera by dragging lets the Windows cursor run off the
#   window, which leaves the game stuck mid-drag. WSA can also drop the release
#   of the right mouse button, so the camera keeps turning after letting go. See the guide
#   "Mouse Leaves Game Window.md" in Fix Guides/Post-Install Issues.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File WSAMouseLock.ps1 -Install
#       Start it now and at every sign-in (Startup folder shortcut, no admin)
#   powershell -ExecutionPolicy Bypass -File WSAMouseLock.ps1 -Uninstall
#       Stop it, remove the startup shortcut and restore the normal cursors
#   powershell -ExecutionPolicy Bypass -File WSAMouseLock.ps1
#       Run it once without installing
#
#   -Apps com.example.game,com.other.game   Apps to lock to (default: Roblox)
#   -KeepCursor                             Lock the mouse but don't hide the Windows cursor
#   -NoRightClickFix                        Don't send the extra right click after letting go
#
# Requirements:
#   - Windows Subsystem for Android (no adb needed)

param(
    [switch]$Install,
    [switch]$Uninstall,
    [string[]]$Apps = @('com.roblox.client'),
    [switch]$KeepCursor,
    [switch]$NoRightClickFix
)

$StartupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'WSAMouseLock.lnk'
$PowerShellExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$RunArgs = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -Apps $($Apps -join ',')"
If ($KeepCursor) { $RunArgs += ' -KeepCursor' }
If ($NoRightClickFix) { $RunArgs += ' -NoRightClickFix' }

Function Stop-RunningCopy {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $_.CommandLine -Like '*WSAMouseLock.ps1*' -And $_.CommandLine -NotLike '*-Install*' -And $_.CommandLine -NotLike '*-Uninstall*' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

# Reloads the user's cursor scheme, in case a stopped copy left the cursor hidden
Function Restore-Cursors {
    Add-Type -Namespace WSABuilds -Name Cursor -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint p, System.IntPtr v, uint w); [DllImport("user32.dll")] public static extern bool ClipCursor(System.IntPtr r);'
    [void][WSABuilds.Cursor]::SystemParametersInfo(0x57, 0, [IntPtr]::Zero, 0)
    [void][WSABuilds.Cursor]::ClipCursor([IntPtr]::Zero)
}

If ($Uninstall) {
    Stop-RunningCopy
    Restore-Cursors
    Remove-Item $StartupLnk -ErrorAction SilentlyContinue
    Write-Output 'WSAMouseLock stopped and removed from startup.'
    exit 0
}

If ($Install) {
    Stop-RunningCopy
    Restore-Cursors
    $Shell = New-Object -ComObject WScript.Shell
    $Lnk = $Shell.CreateShortcut($StartupLnk)
    $Lnk.TargetPath = $PowerShellExe
    $Lnk.Arguments = $RunArgs
    $Lnk.WorkingDirectory = $PSScriptRoot
    $Lnk.Description = 'Keeps the mouse inside Windows Subsystem for Android games'
    $Lnk.Save()
    Start-Process $PowerShellExe -ArgumentList $RunArgs -WindowStyle Hidden
    Write-Output "WSAMouseLock is running and will start with Windows ($StartupLnk)."
    exit 0
}

# Run mode: only one copy at a time
$Created = $false
$Mutex = New-Object System.Threading.Mutex($true, 'Local\WSAMouseLock', [ref]$Created)
If (-Not $Created) { exit 0 }

# Log for troubleshooting: %LOCALAPPDATA%\WSAMouseLock\mouselock.log
$LogDir = Join-Path $env:LOCALAPPDATA 'WSAMouseLock'
New-Item -ItemType Directory -Force $LogDir | Out-Null
$Log = Join-Path $LogDir 'mouselock.log'
If ((Test-Path $Log) -And (Get-Item $Log).Length -Gt 1MB) { Remove-Item $Log }

$AppList = @($Apps | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
Add-Type -Path (Join-Path $PSScriptRoot 'WSAMouseLock.cs')
[WSAMouseLock]::Run('WsaClient', $AppList, -Not $KeepCursor, -Not $NoRightClickFix, $Log)
