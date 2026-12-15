// WSAMouseLock
// Version: 0.0.1a
//
//
// This file is part of the WSABuilds project.
//
// WSAMouseLock is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as
// published by the Free Software Foundation, either version 3 of the
// License, or (at your option) any later version.
//
// WSAMouseLock is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with WSAMouseLock.  If not, see <https://www.gnu.org/licenses/>.
//
// Copyright (C) 2026 NotMe2007
//
//
// How it works:
//   Every Android app window is owned by WsaClient.exe and its window class is
//   the app's package name (for example "com.roblox.client"). Every 10 ms this
//   checks the window in front. When it is one of the chosen apps and the
//   mouse is over it:
//     - ClipCursor keeps the Windows cursor inside the window, so dragging the
//       camera can't run off the edge and leave the game stuck mid-drag;
//     - the Windows arrow, I-beam and hand cursors are swapped for a blank
//       one, so only the cursor the game draws itself is visible.
//     - when the right mouse button is let go over the game, a quick extra
//       right click is sent, because WSA sometimes drops the release and the
//       game keeps turning the camera as if the button were still held.
//   All of this is undone as soon as another window comes to the front, and
//   when the program exits. Pressing Win or Alt (for example Win+V for the
//   clipboard) also frees the mouse until the game itself is clicked again.
//
// Compiled at runtime by WSAMouseLock.ps1 (Add-Type), no build step needed.

using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class WSAMouseLock
{
    [StructLayout(LayoutKind.Sequential)]
    struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct POINT { public int X, Y; }

    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr hWnd, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr hWnd, out RECT r);
    [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr hWnd, ref POINT p);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] static extern bool ClipCursor(ref RECT r);
    [DllImport("user32.dll", EntryPoint = "ClipCursor")] static extern bool ClipCursorNone(IntPtr r);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int vKey);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr hWnd);
    [DllImport("user32.dll")] static extern IntPtr CreateCursor(IntPtr hInst, int x, int y, int w, int h, byte[] and, byte[] xor);
    [DllImport("user32.dll")] static extern bool SetSystemCursor(IntPtr hCursor, uint id);
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, IntPtr pv, uint winIni);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(POINT p);
    [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr hWnd, uint flags);
    [DllImport("user32.dll")] static extern uint SendInput(uint n, INPUT[] inputs, int size);

    [StructLayout(LayoutKind.Sequential)]
    struct MOUSEINPUT { public int dx, dy; public uint mouseData, dwFlags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Sequential)]
    struct INPUT { public uint type; public MOUSEINPUT mi; }

    const int VK_MENU = 0x12;
    const int VK_LWIN = 0x5B, VK_RWIN = 0x5C, VK_LBUTTON = 0x01;
    const int VK_RBUTTON = 0x02;
    const uint MOUSEEVENTF_RIGHTDOWN = 0x0008, MOUSEEVENTF_RIGHTUP = 0x0010;

    // WSA sometimes drops the release of the right mouse button, so the game
    // keeps turning the camera as if it were still held. After a real release
    // over the game, a quick extra right click is sent: WSA ignores its press
    // (it already thinks the button is down) and passes on its release.
    static void NudgeRightRelease()
    {
        var down = new INPUT { type = 0, mi = new MOUSEINPUT { dwFlags = MOUSEEVENTF_RIGHTDOWN } };
        var up = new INPUT { type = 0, mi = new MOUSEINPUT { dwFlags = MOUSEEVENTF_RIGHTUP } };
        int size = Marshal.SizeOf(typeof(INPUT));
        SendInput(1, new[] { down }, size);
        Thread.Sleep(15);
        SendInput(1, new[] { up }, size);
    }
    const uint SPI_SETCURSORS = 0x0057;
    static readonly uint[] HiddenCursors = { 32512, 32513, 32649 }; // arrow, I-beam, hand

    static bool KeyDown(int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; }

    static bool locked;
    static bool hidden;

    static void Log(string log, string text)
    {
        try { System.IO.File.AppendAllText(log, DateTime.Now.ToString("s") + " " + text + Environment.NewLine); } catch { }
    }

    public static void Restore()
    {
        if (locked) { ClipCursorNone(IntPtr.Zero); locked = false; }
        if (hidden) { SystemParametersInfo(SPI_SETCURSORS, 0, IntPtr.Zero, 0); hidden = false; }
    }

    static void HideCursor()
    {
        if (hidden) return;
        var and = new byte[128]; var xor = new byte[128];
        for (int i = 0; i < and.Length; i++) and[i] = 0xFF; // fully transparent 32x32
        foreach (var id in HiddenCursors)
        {
            // SetSystemCursor takes ownership of the handle, so make one per cursor
            IntPtr blank = CreateCursor(IntPtr.Zero, 0, 0, 32, 32, and, xor);
            SetSystemCursor(blank, id);
        }
        hidden = true;
    }

    public static void Run(string wsaProcessName, string[] packages, bool hideCursor, bool fixRightClick, string log)
    {
        var apps = new HashSet<string>(packages, StringComparer.OrdinalIgnoreCase);
        AppDomain.CurrentDomain.ProcessExit += (s, e) => Restore();
        Log(log, "started, apps=" + string.Join(",", packages) + ", hideCursor=" + hideCursor + ", fixRightClick=" + fixRightClick);
        var cls = new StringBuilder(256);
        IntPtr lastLogged = IntPtr.Zero;
        uint lastPid = 0;
        string proc = "";
        RECT lastClip = new RECT();
        int lastClipTick = 0;
        bool rightWasDown = false;
        int ignoreRightUntil = 0;
        bool paused = false;

        try
        {
            while (true)
            {
                Thread.Sleep(10);
                IntPtr fg = GetForegroundWindow();
                bool want = false;
                bool isTarget = false;
                RECT clip = new RECT();

                if (fg != IntPtr.Zero && !IsIconic(fg))
                {
                    uint pid;
                    GetWindowThreadProcessId(fg, out pid);
                    if (pid != lastPid)
                    {
                        lastPid = pid; proc = "";
                        try { proc = System.Diagnostics.Process.GetProcessById((int)pid).ProcessName; } catch { }
                    }
                    cls.Clear();
                    GetClassName(fg, cls, cls.Capacity);
                    if (proc.Equals(wsaProcessName, StringComparison.OrdinalIgnoreCase) && apps.Contains(cls.ToString()))
                    {
                        isTarget = true;
                        RECT r; GetClientRect(fg, out r);
                        POINT tl = new POINT { X = r.Left, Y = r.Top };
                        POINT br = new POINT { X = r.Right, Y = r.Bottom };
                        ClientToScreen(fg, ref tl); ClientToScreen(fg, ref br);
                        POINT c; GetCursorPos(out c);
                        // Only grab the mouse once it is over the window, so the
                        // title bar can still be used to move or close it.
                        bool inside = c.X >= tl.X && c.X < br.X && c.Y >= tl.Y && c.Y < br.Y;

                        // Win or Alt (Win+V clipboard, emoji panel, Alt+Tab...) frees the
                        // mouse until the user clicks back into the game itself, not into
                        // a popup lying on top of it.
                        if (KeyDown(VK_LWIN) || KeyDown(VK_RWIN) || KeyDown(VK_MENU))
                        {
                            if (!paused) Log(log, "paused (Win/Alt)");
                            paused = true;
                        }
                        else if (paused && inside && (KeyDown(VK_LBUTTON) || KeyDown(VK_RBUTTON)) && GetAncestor(WindowFromPoint(c), 2) == fg)
                        {
                            paused = false;
                            Log(log, "resumed (clicked into game)");
                        }

                        if (!paused && (inside || locked))
                        {
                            want = true;
                            clip = new RECT { Left = tl.X, Top = tl.Y, Right = br.X, Bottom = br.Y };
                            if (fg != lastLogged) { Log(log, "locking to " + cls); lastLogged = fg; }
                        }
                    }
                }

                if (want)
                {
                    // Only re-clip when the window moved or resized, or the clip was lost
                    if (!locked || Environment.TickCount - lastClipTick > 500 || clip.Left != lastClip.Left || clip.Top != lastClip.Top || clip.Right != lastClip.Right || clip.Bottom != lastClip.Bottom)
                    {
                        ClipCursor(ref clip);
                        lastClip = clip;
                        lastClipTick = Environment.TickCount;
                    }
                    locked = true;
                    if (hideCursor) HideCursor();

                    bool rightDown = (GetAsyncKeyState(VK_RBUTTON) & 0x8000) != 0;
                    if (fixRightClick && rightWasDown && !rightDown && Environment.TickCount > ignoreRightUntil)
                    {
                        Thread.Sleep(30);
                        NudgeRightRelease();
                        ignoreRightUntil = Environment.TickCount + 150; // don't react to our own click
                        rightDown = false;
                    }
                    rightWasDown = rightDown;
                }
                else
                {
                    rightWasDown = false;
                    if (!isTarget) paused = false; // Alt+Tab away and back starts fresh
                    if (locked || hidden) { Restore(); lastLogged = IntPtr.Zero; }
                }
            }
        }
        finally { Restore(); }
    }
}
