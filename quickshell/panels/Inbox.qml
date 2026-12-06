import QtQuick
import Quickshell
import ".."

// Notification Center's notifications as a log. New ones stay red until the
// inbox has been in view for a moment.
Panel {
    id: panel
    title: "Inbox"
    meta: !Notices.available ? "needs Full Disk Access" : (Notices.unseen.length > 0 ? Notices.unseen.length + " new" : Notices.all.length + " notices")
    columns: [
        { label: "Time", width: 70 },
        { label: "From", width: 120 },
        { label: "Message", width: 0 },
        { label: "", width: 60 }
    ]
    empty: Notices.available ? "No notifications." : "macOS only shares notifications with apps given Full Disk Access. Select this panel (" + Binds.of("deskFocus") + ") and press ↩ to open the setting."
    hint: "↩ open the app · ⌫ dismiss · ⇧⌫ clear all · esc done"

    readonly property var list: Notices.all.slice(0, 12)

    rows: list.map(n => ({
                cells: [
                    { text: Qt.formatTime(n.time, "HH:mm"), mono: true, dim: true },
                    n.appName,
                    { text: [n.title, n.subtitle, n.body].filter(s => s).join(" — ").replace(/\s+/g, " "), dim: true },
                    Notices.unseen.includes(n) ? { text: "NEW", alert: true } : ""
                ]
            }))

    function act(index: int, kind: string): void {
        if (!Notices.available) {
            Quickshell.execDetached(["open", "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"]);
            return;
        }
        const n = list[index];
        if (kind === "clear")
            Notices.clear();
        else if (!n)
            return;
        else if (kind === "remove")
            Notices.dismiss(n);
        else
            n.activate();
    }

    function looked(): void {
        Notices.markSeen(list);
    }
}
