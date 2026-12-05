pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Macos

// Notifications for the inbox: Notification Center's, minus those dismissed
// here, with what has not been looked at yet counted as unseen.
Singleton {
    id: notices

    readonly property bool available: MacNotifications.available
    readonly property var all: MacNotifications.notifications.values.filter(n => !ShellState.dismissed.includes(n.id))
    readonly property var unseen: all.filter(n => !ShellState.seen.includes(n.id))

    function markSeen(list): void {
        const ids = list.map(n => n.id).filter(id => !ShellState.seen.includes(id));
        if (ids.length > 0)
            ShellState.seen = ShellState.seen.concat(ids).slice(-500);
    }

    function dismiss(note): void {
        ShellState.dismissed = ShellState.dismissed.concat([note.id]).slice(-500);
    }

    function clear(): void {
        ShellState.dismissed = ShellState.dismissed.concat(all.map(n => n.id)).slice(-500);
    }
}
