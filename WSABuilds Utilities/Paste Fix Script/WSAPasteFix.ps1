# WSAPasteFix
# Version: 0.0.2a
#
#
# This file is part of the WSABuilds project.
#
# WSAPasteFix is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# WSAPasteFix is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with WSAPasteFix.  If not, see <https://www.gnu.org/licenses/>.
#
# Copyright (C) 2026 NotMe2007
#
#
# What it does:
#   Installs WSAPasteFix.apk into WSA and turns it on. The app is a small
#   Android accessibility service: when you press Ctrl+V, Ctrl+C or Ctrl+X in
#   an Android text box, it tells that text box to Paste, Copy or Cut, the same
#   as picking it from the text box's own menu. Nothing runs on the Windows
#   side; once installed it keeps working after WSA or Windows restarts.
#
# Why:
#   Android only runs Ctrl shortcuts (TextView.onKeyShortcut) when nothing else
#   took the key first. Apps built on a game engine, Roblox among them, take
#   every hardware key in Activity.onKeyDown and hand it to their engine, so
#   Ctrl+V never reaches the text box's paste code. The Windows clipboard does
#   sync to Android and the Paste key (KEYCODE_PASTE) works, so the fix is to
#   turn Ctrl+V into Paste before the app sees it. An accessibility service is
#   the one place a normal app can see key presses first, and it needs no
#   root, no Magisk module and no change to the WSA image.
#   See "Ctrl+V Paste Does Not Work.md" in Fix Guides/Post-Install Issues.
#
#   Version 0.0.1a was a Windows keyboard hook that typed the clipboard with
#   `adb shell input text`. -Install removes it if it is still set up.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File WSAPasteFix.ps1 -Install
#       Install the app into WSA and turn it on (WSA must be running)
#   powershell -ExecutionPolicy Bypass -File WSAPasteFix.ps1 -Uninstall
#       Turn it off and remove the app
#   powershell -ExecutionPolicy Bypass -File WSAPasteFix.ps1 -Build
#       Rebuild WSAPasteFix.apk from the WSAPasteFix folder (only needed if
#       you change the source; needs the Android SDK build-tools, an
#       android.jar and a JDK)
#
# Requirements:
#   - adb (winget install Google.PlatformTools)
#   - WSA Settings > Advanced settings > Developer mode enabled, and this PC
#     allowed on the "Allow USB debugging" popup

param(
    [switch]$Install,
    [switch]$Uninstall,
    [switch]$Build,
    [string]$Device = '127.0.0.1:58526',
    [string]$BuildTools,
    [string]$AndroidJar
)

$Package = 'com.wsabuilds.pastefix'
$Service = "$Package/.WSAPasteFixService"
$Apk = Join-Path $PSScriptRoot 'WSAPasteFix.apk'
$Source = Join-Path $PSScriptRoot 'WSAPasteFix'
$DataDir = Join-Path $env:LOCALAPPDATA 'WSAPasteFix'

Function Find-Adb {
    $Cmd = Get-Command adb.exe -ErrorAction SilentlyContinue
    If ($Cmd) { RETURN $Cmd.Source }
    ForEach ($C in @(
        "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe\platform-tools\adb.exe",
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe")) { If (Test-Path $C) { RETURN $C } }
    $Found = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter adb.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    If ($Found) { RETURN $Found.FullName }
    RETURN $null
}

Function Invoke-Adb {
    RETURN ((& $script:Adb -s $Device @args 2>&1) | Out-String).Trim()
}

# Version 0.0.1a ran WSAPasteFix.ps1 from a Startup shortcut as a keyboard
# hook. With both on, the hook would swallow Ctrl+V before Android saw it, so
# take the old one away.
Function Remove-OldHook {
    $Lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'WSAPasteFix.lnk'
    If (Test-Path $Lnk) {
        Remove-Item $Lnk
        Write-Output 'Removed the old WSAPasteFix keyboard hook from startup.'
    }
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $_.CommandLine -Like '*WSAPasteFix.ps1*' -And $_.CommandLine -NotMatch '-(Install|Uninstall|Build)' -And $_.ProcessId -Ne $PID } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

# enabled_accessibility_services is one ':'-separated list shared with other
# services (WSA has its own in it), so only our entry is added or removed.
Function Get-EnabledServices {
    $List = Invoke-Adb shell settings get secure enabled_accessibility_services
    If ($List -Eq 'null') { RETURN @() }
    RETURN @($List -Split ':' | Where-Object { $_ })
}

Function Set-EnabledServices([string[]]$List) {
    If ($List.Count -Eq 0) {
        Invoke-Adb shell settings delete secure enabled_accessibility_services | Out-Null
    } Else {
        Invoke-Adb shell settings put secure enabled_accessibility_services ($List -Join ':') | Out-Null
    }
}

If ($Build) {
    # Defaults to the newest build-tools and platform in ANDROID_HOME.
    $Sdk = If ($env:ANDROID_HOME) { $env:ANDROID_HOME } Else { "$env:LOCALAPPDATA\Android\Sdk" }
    If (-Not $BuildTools) { $BuildTools = (Get-ChildItem "$Sdk\build-tools" -Directory -ErrorAction SilentlyContinue | Sort-Object { [version]($_.Name -Replace '[^0-9.].*') } | Select-Object -Last 1).FullName }
    If (-Not $AndroidJar) { $AndroidJar = (Get-ChildItem "$Sdk\platforms\android-*\android.jar" -ErrorAction SilentlyContinue | Sort-Object { [int]($_.Directory.Name -Replace '\D') } | Select-Object -Last 1).FullName }
    If (-Not $BuildTools -Or -Not (Test-Path "$BuildTools\aapt2.exe") -Or -Not $AndroidJar -Or -Not (Test-Path $AndroidJar)) {
        Write-Error 'Android SDK build-tools or android.jar not found. Pass -BuildTools <build-tools folder> -AndroidJar <android.jar>.'
        exit 1
    }

    $Work = Join-Path $env:TEMP 'WSAPasteFix-build'
    If (Test-Path $Work) { Remove-Item $Work -Recurse -Force }
    New-Item -ItemType Directory "$Work\classes", "$Work\dex" | Out-Null

    & "$BuildTools\aapt2.exe" compile --dir "$Source\res" -o "$Work\res.zip"
    If ($LASTEXITCODE) { exit 1 }
    & "$BuildTools\aapt2.exe" link -I $AndroidJar --manifest "$Source\AndroidManifest.xml" -o "$Work\unsigned.apk" "$Work\res.zip"
    If ($LASTEXITCODE) { exit 1 }
    & javac -source 8 -target 8 -nowarn -bootclasspath $AndroidJar -d "$Work\classes" (Get-ChildItem "$Source\java" -Recurse -Filter *.java).FullName
    If ($LASTEXITCODE) { exit 1 }
    & java -cp "$BuildTools\lib\d8.jar" com.android.tools.r8.D8 --release --min-api 30 --lib $AndroidJar --output "$Work\dex" (Get-ChildItem "$Work\classes" -Recurse -Filter *.class).FullName
    If ($LASTEXITCODE) { exit 1 }
    Push-Location "$Work\dex"; & jar uf "$Work\unsigned.apk" classes.dex; Pop-Location
    & "$BuildTools\zipalign.exe" -f 4 "$Work\unsigned.apk" "$Work\aligned.apk"
    If ($LASTEXITCODE) { exit 1 }

    # Signed with a key made on first build and kept in %LOCALAPPDATA%, so
    # later builds can update the installed app in place.
    $KeyStore = Join-Path $DataDir 'WSAPasteFix.keystore'
    If (-Not (Test-Path $KeyStore)) {
        New-Item -ItemType Directory -Force $DataDir | Out-Null
        & keytool -genkeypair -keystore $KeyStore -storepass wsapastefix -keypass wsapastefix -alias wsapastefix -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=WSAPasteFix' 2>&1 | Out-Null
    }
    & java -jar "$BuildTools\lib\apksigner.jar" sign --ks $KeyStore --ks-pass pass:wsapastefix --out $Apk "$Work\aligned.apk"
    If ($LASTEXITCODE) { exit 1 }
    Remove-Item "$Apk.idsig" -ErrorAction SilentlyContinue
    Remove-Item $Work -Recurse -Force
    Write-Output "Built $Apk"
    exit 0
}

If (-Not ($Install -Or $Uninstall)) {
    Write-Output 'Run with -Install, -Uninstall or -Build. See the top of this file for details.'
    exit 0
}

$Adb = Find-Adb
If (-Not $Adb) {
    Write-Error 'adb was not found. Install it with:  winget install Google.PlatformTools'
    exit 1
}
& $Adb connect $Device | Out-Null
If ((Invoke-Adb get-state) -Ne 'device') {
    Write-Error "WSA is not reachable at $Device. Start WSA, turn on Developer mode in WSA Settings > Advanced settings, and allow this PC on the 'Allow USB debugging' popup."
    exit 1
}

If ($Uninstall) {
    Set-EnabledServices @(Get-EnabledServices | Where-Object { $_ -Ne $Service -And $_ -Ne "$Package/$Package.WSAPasteFixService" })
    Invoke-Adb uninstall $Package | Out-Null
    Remove-OldHook
    Write-Output 'WSAPasteFix removed from WSA.'
    exit 0
}

If ($Install) {
    Remove-OldHook

    $Result = Invoke-Adb install -r $Apk
    If ($Result -Match 'INSTALL_FAILED_UPDATE_INCOMPATIBLE') {
        # Installed copy was signed by another build: replace it.
        Invoke-Adb uninstall $Package | Out-Null
        $Result = Invoke-Adb install $Apk
    }
    If ($Result -NotMatch 'Success') {
        Write-Error "Installing WSAPasteFix.apk failed: $Result"
        exit 1
    }

    $List = Get-EnabledServices
    If ($List -NotContains $Service) { Set-EnabledServices ($List + $Service) }
    Invoke-Adb shell settings put secure accessibility_enabled 1 | Out-Null

    Start-Sleep -Seconds 2
    If ((Invoke-Adb shell dumpsys accessibility) -Match 'label=WSA Paste Fix') {
        Write-Output 'WSAPasteFix is installed and on. Ctrl+V, Ctrl+C and Ctrl+X now work in Android text boxes.'
        exit 0
    }
    Write-Error 'WSAPasteFix was installed but Android did not start it. Turn it on in Android Settings > Accessibility > WSA Paste Fix.'
    exit 1
}
