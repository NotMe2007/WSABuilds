# WSABuilds &nbsp; &nbsp; <img src="https://img.shields.io/github/downloads/MustardChef/WSABuilds/total?label=Total%20Downloads&style=for-the-badge"/> &nbsp; 
<br/>


## Issue: Two Cursors Show In Games, And The Mouse Leaves The Game Window

### Preface: 
##### In some Android games (for example Roblox, and other games built on their own game engine) two cursors show at once: the Windows cursor, and the cursor the game draws itself. When you turn the camera by dragging, the Windows cursor can run off the edge of the window. The game then stops getting mouse movement and can be left stuck mid-drag. WSA can also miss the release of the right mouse button, so the camera keeps turning after you let go. This happens because WSA does not lock the mouse to the window for Android games.


## Solution:

#### Use WSAMouseLock, a small background script from [WSABuilds Utilities](https://github.com/MustardChef/WSABuilds/tree/master/WSABuilds%20Utilities/Mouse%20Lock%20Script). While the game is the window in front and the mouse is over it, the Windows cursor is kept inside the window and hidden, so only the game's cursor shows. When you let go of the right mouse button over the game, it sends a quick extra right click so the release is not lost. Every other window works as normal.

<br />

#### 1. ***Download the [Mouse Lock Script](https://github.com/MustardChef/WSABuilds/tree/master/WSABuilds%20Utilities/Mouse%20Lock%20Script) folder and keep it somewhere permanent (for example ``C:\WSA-Tools\Mouse Lock Script``)***

<br />

#### 2. ***Open PowerShell in that folder and run:***

```powershell
powershell -ExecutionPolicy Bypass -File .\WSAMouseLock.ps1 -Install
```

##### This starts it now and adds it to your Startup folder so it runs every time you sign in. No administrator rights or ADB are needed. It works with Roblox by default. For other games, add ``-Apps`` with the game's package name, for example ``-Apps com.roblox.client,com.example.game``.

<br />

#### 3. ***Open the game and move the mouse over it***

<br />

##### Notes:
- To get the normal cursor back, press the Windows key or Alt (this includes shortcuts such as Win+V for clipboard history, and Alt+Tab). Click back into the game to lock the mouse again.
- The mouse is only locked once it is over the game, so the title bar can still be used to move or close the window.
- To keep the Windows cursor visible and only lock the mouse, install with ``-KeepCursor``.
- If the extra right click causes problems in a game, install with ``-NoRightClickFix``.
- To remove it, run ``powershell -ExecutionPolicy Bypass -File .\WSAMouseLock.ps1 -Uninstall``. This also brings back the normal cursor if it was ever left hidden.
- A log is kept at ``%LOCALAPPDATA%\WSAMouseLock\mouselock.log`` if you need to report a problem.


<br />

---

## Have futher question or need help?

#### Join the Discord if you have any other questions or need help!

[<img src="https://invidget.switchblade.xyz/2thee7zzHZ" style="width: 400px;"/>](https://discord.gg/2thee7zzHZ)
