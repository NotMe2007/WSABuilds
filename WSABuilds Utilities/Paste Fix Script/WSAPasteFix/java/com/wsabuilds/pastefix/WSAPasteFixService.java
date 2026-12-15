// WSAPasteFix
// Version: 0.0.2a
//
//
// This file is part of the WSABuilds project.
//
// WSAPasteFix is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as
// published by the Free Software Foundation, either version 3 of the
// License, or (at your option) any later version.
//
// WSAPasteFix is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with WSAPasteFix.  If not, see <https://www.gnu.org/licenses/>.
//
// Copyright (C) 2026 NotMe2007

package com.wsabuilds.pastefix;

import android.accessibilityservice.AccessibilityService;
import android.view.KeyEvent;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo;
import android.view.accessibility.AccessibilityNodeInfo.AccessibilityAction;

/*
 * Turns Ctrl+V / Ctrl+C / Ctrl+X into the text box's own Paste / Copy / Cut.
 *
 * Why: Android runs Ctrl shortcuts (TextView.onKeyShortcut) only when nothing
 * else took the key first. Some apps, Roblox among them, take every hardware
 * key in Activity.onKeyDown and pass it to their own engine, so Ctrl+V never
 * reaches the text box's paste code. An accessibility service sees key
 * presses before the app does, so it can ask the focused text box to paste
 * itself, the same as choosing Paste from its menu.
 *
 * Only plain Ctrl+V/C/X are taken, and only while an editable text box that
 * offers that action has focus. Every other key, and these keys anywhere
 * else, go to the app untouched.
 */
public class WSAPasteFixService extends AccessibilityService {

    // Key code whose press we took, so its release is taken too.
    private int mHeldKey = KeyEvent.KEYCODE_UNKNOWN;

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        int key = event.getKeyCode();

        if (event.getAction() == KeyEvent.ACTION_UP) {
            if (key == mHeldKey) {
                mHeldKey = KeyEvent.KEYCODE_UNKNOWN;
                return true;
            }
            return false;
        }
        if (event.getAction() != KeyEvent.ACTION_DOWN) {
            return false;
        }
        if (key == mHeldKey) {
            return true; // key repeat while held: don't paste again
        }

        int meta = event.getMetaState() & (KeyEvent.META_CTRL_ON | KeyEvent.META_ALT_ON
                | KeyEvent.META_SHIFT_ON | KeyEvent.META_META_ON);
        if (meta != KeyEvent.META_CTRL_ON) {
            return false;
        }

        AccessibilityAction action;
        switch (key) {
            case KeyEvent.KEYCODE_V: action = AccessibilityAction.ACTION_PASTE; break;
            case KeyEvent.KEYCODE_C: action = AccessibilityAction.ACTION_COPY; break;
            case KeyEvent.KEYCODE_X: action = AccessibilityAction.ACTION_CUT; break;
            default: return false;
        }

        AccessibilityNodeInfo box = findFocus(AccessibilityNodeInfo.FOCUS_INPUT);
        if (box == null) {
            return false;
        }
        boolean done = box.isEditable()
                && box.getActionList().contains(action)
                && box.performAction(action.getId());
        if (done) {
            mHeldKey = key;
        }
        return done;
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
    }

    @Override
    public void onInterrupt() {
    }
}
