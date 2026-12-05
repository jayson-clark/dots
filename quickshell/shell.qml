import QtQuick
import Quickshell

// The desk shell: a top line and a desk on every screen, and a launcher.
ShellRoot {
    Variants {
        model: Quickshell.screens
        Desk {}
    }
    Variants {
        model: Quickshell.screens
        TopLine {}
    }
    Variants {
        model: Quickshell.screens
        Launcher {}
    }

    // Singletons are made on first use; these have work to do from the start.
    Component.onCompleted: {
        Shortcuts.artIds;
        Rift.available;
    }
}
