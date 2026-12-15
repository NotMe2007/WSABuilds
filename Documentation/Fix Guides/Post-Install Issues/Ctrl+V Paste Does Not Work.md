# WSABuilds &nbsp; &nbsp; <img src="https://img.shields.io/github/downloads/MustardChef/WSABuilds/total?label=Total%20Downloads&style=for-the-badge"/> &nbsp; 
<br/>


## Issue: Ctrl+V Does Not Paste Into Some Android Apps

### Preface: 
##### Text copied on Windows can be pasted into an Android app with right-click > Paste, but pressing Ctrl+V does nothing. This happens in apps that draw their own UI with a game engine (for example Roblox, and script editors running inside it). The Windows clipboard does sync to Android correctly. The problem is that Android only runs Ctrl shortcuts such as Ctrl+V when the app has not already used the key, and these apps take every key press for their game engine first, so the text box's paste code never runs. Android's own Paste key does still work in them.

> [!NOTE]
> Normal Android text boxes (browsers, notes apps, etc.) are not affected. If Ctrl+V does not work anywhere, see [Keyboard Is Not Working](https://github.com/MustardChef/WSABuilds/blob/master/Documentation/Fix%20Guides/Post-Install%20Issues/Keyboard%20Is%20Not%20Working.md) first.


## Solution:

#### Install WSAPasteFix from [WSABuilds Utilities](https://github.com/MustardChef/WSABuilds/tree/master/WSABuilds%20Utilities/Paste%20Fix%20Script). It is a tiny Android app (an accessibility service) that runs inside WSA. When you press Ctrl+V, Ctrl+C or Ctrl+X in an Android text box, it tells that text box to Paste, Copy or Cut, exactly like picking it from the text box's own menu. Every other key goes to the app as normal. Nothing runs on the Windows side, and it keeps working after WSA or Windows restarts.

<br />

#### 1. ***Install ADB by opening PowerShell and running:***

```powershell
winget install Google.PlatformTools
```

<br />

#### 2. ***Open WSA Settings, go to Advanced settings and enable Developer mode. Make sure WSA is running (open any Android app)***

<br />

#### 3. ***Download the [Paste Fix Script](https://github.com/MustardChef/WSABuilds/tree/master/WSABuilds%20Utilities/Paste%20Fix%20Script) folder***

<br />

#### 4. ***Open PowerShell in that folder and run:***

```powershell
powershell -ExecutionPolicy Bypass -File .\WSAPasteFix.ps1 -Install
```

##### This installs WSAPasteFix.apk into WSA and turns it on. No administrator rights are needed. If WSA shows an "Allow USB debugging" popup, tick "Always allow from this computer", click Allow and run the command again.

<br />

#### 5. ***Click into the Android text box and press Ctrl+V***

<br />

##### Notes:
- The paste is done by the text box itself, so it is instant and keeps line breaks, tabs, emoji and every language.
- Ctrl+C and Ctrl+X only work when the app shows the selected text to Android. In apps that keep the selection inside their game engine, use the app's own copy option.
- You can see it, or turn it off, in Android Settings > Accessibility > WSA Paste Fix.
- To remove it, run ``powershell -ExecutionPolicy Bypass -File .\WSAPasteFix.ps1 -Uninstall``
- If you used the older WSAPasteFix (a Windows keyboard hook that typed the clipboard with adb), ``-Install`` removes it for you.


<br />

---

## Have futher question or need help?

#### Join the Discord if you have any other questions or need help!

[<img src="https://invidget.switchblade.xyz/2thee7zzHZ" style="width: 400px;"/>](https://discord.gg/2thee7zzHZ)
