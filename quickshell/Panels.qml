pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Macos
import "panels"

// The desk's panels, one instance each however many screens show them. The one
// on show is active (gathering data) only while some desk is uncovered.
Singleton {
    id: panels

    readonly property var list: [services, inbox, repos, system]
    readonly property var ids: ["services", "inbox", "repos", "system"]
    readonly property var current: list[Math.max(0, ids.indexOf(ShellState.panel))]

    // Screens whose desk is at least partly uncovered.
    property var showing: ({})
    readonly property bool seen: Object.values(showing).some(v => v)

    function report(screen: string, uncovered: bool): void {
        if ((showing[screen] ?? false) === uncovered)
            return;
        const next = Object.assign({}, showing);
        next[screen] = uncovered;
        showing = next;
    }

    function show(id: string): void {
        if (ids.includes(id))
            ShellState.panel = id;
    }

    function cycle(step: int): void {
        const at = ids.indexOf(ShellState.panel);
        ShellState.panel = ids[(at + step + ids.length) % ids.length];
    }

    Services {
        id: services
        active: panels.current === this && panels.seen
    }
    Inbox {
        id: inbox
        active: panels.current === this && panels.seen
    }
    Repos {
        id: repos
        active: panels.current === this && panels.seen
    }
    System {
        id: system
        active: panels.current === this && panels.seen
    }

    // A panel in view for a moment has been looked at.
    Timer {
        running: panels.seen && !MacSession.locked
        interval: 2000
        onTriggered: panels.current.looked()
    }
    Connections {
        target: ShellState
        function onPanelChanged() {
            if (panels.seen)
                look.restart();
        }
    }
    Timer {
        id: look
        interval: 2000
        onTriggered: panels.current.looked()
    }
}
