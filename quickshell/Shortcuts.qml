pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Macos

// The shell's own keys. Rift has Cmd with letters and digits; the shell takes
// Cmd+Space, Cmd+Escape, and Cmd+Ctrl with digits, D, the period and the slash.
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
        sequence: "Cmd+Space"
        onReleased: {
            ShellState.deskFocus = false;
            ShellState.launcher = !ShellState.launcher;
        }
    }
    GlobalShortcut {
        sequence: "Cmd+Escape"
        onReleased: {
            ShellState.launcher = false;
            ShellState.deskFocus = false;
            MacSession.lock();
        }
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+D"
        onPressed: {
            ShellState.launcher = false;
            ShellState.deskFocus = !ShellState.deskFocus;
        }
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+."
        onPressed: keys.nextArt()
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+/"
        onPressed: ShellState.cheatsheet = !ShellState.cheatsheet
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+1"
        onPressed: Panels.show("services")
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+2"
        onPressed: Panels.show("inbox")
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+3"
        onPressed: Panels.show("repos")
    }
    GlobalShortcut {
        sequence: "Cmd+Ctrl+4"
        onPressed: Panels.show("system")
    }
}
