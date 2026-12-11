# WSABuilds &nbsp; &nbsp; <img src="https://img.shields.io/github/downloads/MustardChef/WSABuilds/total?label=Total%20Downloads&style=for-the-badge"/> &nbsp; 


## Issue: "WsaClient.exe - System Error: The system detected an overrun of a stack-based buffer in this application"

<br />

### Preface:
##### This popup appears when WSA starts, or when an Android app (for example the Play Store) is opened, and WSA or the app then closes. Despite the wording, it does not mean that your PC has been attacked. It is the message Windows shows for any program that shuts itself down on purpose after a fatal error (exception code `0xc0000409`). Here that program is `WsaClient.exe`, which is part of WSA itself, not of WSABuilds.

##### Because many different errors end in the same popup, there is no single fix. The most common cause on newer PCs is the graphics setup: the **Vulkan driver** setting on Intel integrated GPUs ([#815](https://github.com/MustardChef/WSABuilds/issues/815), [#822](https://github.com/MustardChef/WSABuilds/issues/822)), laptops that have both an Intel and an Nvidia GPU ([#824](https://github.com/MustardChef/WSABuilds/issues/824)), and the graphics driver being updated or reset while WSA is running. Other known causes are a Windows time zone that Android does not recognise ([#819](https://github.com/MustardChef/WSABuilds/issues/819)) and broken Windows system files. Work through the steps below in order and test WSA after each one.

<br />
<br />

## Solution

**1.** Turn off WSA: open **Windows Subsystem for Android Settings** and click **Turn off**

<br />

**2.** Change the Vulkan driver: in **Windows Subsystem for Android Settings**, go to **Advanced settings**, expand **Experimental features** and find **Vulkan driver**. If it is set to **System Default**, change it to **D3D12**. If it is already **D3D12**, try **None** (the default). Then open the app again

<br />

**3.** Change the GPU used by WSA: in **Advanced settings**, expand **Graphics preference** and pick a different option: **High performance**, **Power saving** or **Specific GPU**. The GPU each option uses is shown under its name. If your PC has more than one GPU (for example a laptop with Intel graphics and an Nvidia GPU), try each GPU in turn, and try them with each Vulkan driver option from step 2

<br />

**4.** Update your graphics driver from your GPU maker (Intel, Nvidia or AMD) or your laptop maker, then restart your PC. If the popup appeared only once, right after a graphics driver update, restarting your PC is usually enough

<br />

**5.** Check your time zone: open PowerShell and run

```powershell
Get-TimeZone
```

If the `Id` is a new or unusual time zone (for example `British Columbia Standard Time`), turn off **Set time zone automatically** in Windows **Settings > Time & language > Date & time** and choose a time zone with the same offset that has existed for longer (for example `Yukon Standard Time` for British Columbia). Android cannot use a time zone it does not know, and WSA keeps crashing until it is changed

<br />

**6.** If only the Play Store crashes, clear the Google Play Services data as shown in the [Google Play Issues guide](https://github.com/MustardChef/WSABuilds/blob/master/Documentation/Fix%20Guides/Post-Install%20Issues/Google%20Play%20Issues.md)

<br />

**7.** Repair Windows system files: open Command Prompt as Administrator, run the commands below one at a time and restart your PC when they are finished

```cmd
sfc /scannow
```

```cmd
DISM /Online /Cleanup-Image /RestoreHealth
```

<br />

**8.** If WSA still crashes, follow the [WSA Stopped Working! guide](https://github.com/MustardChef/WSABuilds/blob/master/Documentation/Fix%20Guides/Post-Install%20Issues/WSA%20Stopped%20Working!.md), which also checks that Control Flow Guard is enabled

<br />

> [!TIP]
> When reporting this issue, please include the details of the crash. Open PowerShell and run the command below, then copy the output into your issue. The `Faulting module name` and `Fault offset` lines help to find the cause.
>
> ```powershell
> Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 50 | Where-Object Message -like '*WsaClient.exe*' | Select-Object -First 3 | Format-List TimeCreated, Message
> ```

<br />


<br />

---

## Have futher question or need help?

#### Join the Discord if you have any other questions or need help!

[<img src="https://invidget.switchblade.xyz/2thee7zzHZ" style="width: 400px;"/>](https://discord.gg/2thee7zzHZ)
