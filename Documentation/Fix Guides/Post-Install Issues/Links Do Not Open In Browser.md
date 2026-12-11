# WSABuilds &nbsp; &nbsp; <img src="https://img.shields.io/github/downloads/MustardChef/WSABuilds/total?label=Total%20Downloads&style=for-the-badge"/> &nbsp; 


## Issue: Links or "Sign in" buttons in Windows apps do nothing, or open in WSA instead of your browser

<br />

### Preface:
##### When an Android app is installed in WSA, WSA registers the websites that app says it can open (its "supported links") as App URI Handlers in Windows. Windows then sends links for those websites to WSA instead of your default browser. If the Android app cannot handle that link, nothing opens at all.

##### A common example is signing in to a Google account from a Windows app such as Google Quick Share: once Google apps are installed in WSA (GApps builds), Windows sends the `google.com` sign-in page to WSA, so no browser window appears. Apps such as WhatsApp Desktop, VS Code and Slack can be affected the same way. This is a [bug](https://github.com/microsoft/WSA/issues/361) in WSA itself, not in WSABuilds.

##### The handlers are stored in the registry under:

```
HKEY_CURRENT_USER\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MicrosoftCorporationII.WindowsSubsystemForAndroid_8wekyb3d8bbwe\AppUriHandlers
```

##### Each subkey is named after a website (for example `google.com`). Removing a subkey makes Windows stop sending that website to WSA.

<br />
<br />

## Solution
 
**1.** Turn off WSA: open **Windows Subsystem for Android Settings** and click **Turn off**

<br />

**2.** Open Command Prompt and back up the key, so you can undo the change later by double-clicking the backup file

```cmd
reg export "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MicrosoftCorporationII.WindowsSubsystemForAndroid_8wekyb3d8bbwe\AppUriHandlers" "%USERPROFILE%\Desktop\WSA-AppUriHandlers-Backup.reg"
```

<br />

**3.** List the websites WSA has claimed

```cmd
reg query "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MicrosoftCorporationII.WindowsSubsystemForAndroid_8wekyb3d8bbwe\AppUriHandlers"
```

<br />

**4.** Delete the subkey of the website that does not open (replace `google.com` with the name shown in step 3)

```cmd
reg delete "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MicrosoftCorporationII.WindowsSubsystemForAndroid_8wekyb3d8bbwe\AppUriHandlers\google.com" /f
```

> [!TIP]
> If many websites are affected, you can delete the whole `AppUriHandlers` key instead. Links will then always open in your browser, and no link will open in WSA.
>
> ```cmd
> reg delete "HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MicrosoftCorporationII.WindowsSubsystemForAndroid_8wekyb3d8bbwe\AppUriHandlers" /f
> ```

<br />

**5.** Restart your PC (or sign out and back in)

<br />

**6.** Click the link or "Sign in" button again. If Windows asks which app to use, choose your browser. The first attempt can open an odd page or XML file; try once more and it should open normally

<br />

> [!NOTE]
> WSA may add the handlers again when you install or update an Android app that supports those links. If the problem comes back, repeat these steps.

<br />


<br />

---

## Have futher question or need help?

#### Join the Discord if you have any other questions or need help!

[<img src="https://invidget.switchblade.xyz/2thee7zzHZ" style="width: 400px;"/>](https://discord.gg/2thee7zzHZ)
