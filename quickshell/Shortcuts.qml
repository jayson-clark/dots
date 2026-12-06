pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Macos

// What the shell's own keys do. Which keys they are is in Binds.qml. Rift has
// Cmd with letters and digits; the shell takes Cmd+Space, Cmd+Escape, and
// Cmd+Ctrl with digits, D, the period and the slash.
Singleton {
    id: keys

    readonly property var artIds: ["waves", "smoke", "pendulum", "life"]

    function nextArt(): void {
        const at = artIds.indexOf(ShellState.art);
        ShellState.art = artIds[(at + 1) % artIds.length];
    }

    // Surfaces that take typing open on release: opened on press, the key's
    // release lands in the new text field and stalls macOS text input.
    GlobalShortcut {
        sequence: Binds.shell.launcher
        onReleased: {
            ShellState.deskFocus = false;
            ShellState.launcher = !ShellState.launcher;
        }
    }
    GlobalShortcut {
        sequence: Binds.shell.lock
        onReleased: {
            ShellState.launcher = false;
            ShellState.deskFocus = false;
            MacSession.lock();
        }
    }
    GlobalShortcut {
        sequence: Binds.shell.deskFocus
        onPressed: {
            ShellState.launcher = false;
            ShellState.deskFocus = !ShellState.deskFocus;
        }
    }
    GlobalShortcut {
        sequence: Binds.shell.nextArt
        onPressed: keys.nextArt()
    }
    GlobalShortcut {
        sequence: Binds.shell.cheatsheet
        onPressed: ShellState.cheatsheet = !ShellState.cheatsheet
    }
    GlobalShortcut {
        sequence: Binds.shell.services
        onPressed: Panels.show("services")
    }
    GlobalShortcut {
        sequence: Binds.shell.inbox
        onPressed: Panels.show("inbox")
    }
    GlobalShortcut {
        sequence: Binds.shell.repos
        onPressed: Panels.show("repos")
    }
    GlobalShortcut {
        sequence: Binds.shell.system
        onPressed: Panels.show("system")
    }
}
