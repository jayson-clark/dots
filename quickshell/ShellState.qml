pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the shell is showing, kept across restarts.
Singleton {
    id: state

    // The desk panel on show, and the art piece behind it.
    property alias panel: saved.panel
    property alias art: saved.art

    // Keyboard focus is in the desk panel (rows can be picked and acted on).
    property bool deskFocus: false
    property bool launcher: false
    property bool cheatsheet: false

    // Notification ids already seen in the inbox, and ones dismissed from it.
    property alias seen: saved.seen
    property alias dismissed: saved.dismissed

    // Folders searched for git repositories.
    property alias repoRoots: saved.repoRoots

    readonly property string home: Quickshell.env("HOME")

    FileView {
        path: Quickshell.statePath("state.json")
        watchChanges: false
        printErrors: false
        // Written back whenever the adapter changes.
        onAdapterUpdated: writeAdapter()
        onLoadFailed: writeAdapter()

        JsonAdapter {
            id: saved
            property string panel: "services"
            property string art: "waves"
            property var seen: []
            property var dismissed: []
            property var repoRoots: ["~/code", "~/src", "~/dev", "~/Documents"]
        }
    }

    function expand(path: string): string {
        return path.startsWith("~") ? home + path.slice(1) : path;
    }
}
