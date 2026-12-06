pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Macos

// Rift's desks, as its command line reports them. Rift announces every change
// on its event stream; each burst of events is answered with one query.
Singleton {
    id: rift

    // [{ name, index, active, focused, display, windows, focusedWindow }]
    property var desks: []
    property bool available: false

    readonly property var focusedDesk: desks.find(d => d.focused) ?? null
    readonly property string focusedDisplay: focusedDesk?.display ?? ""

    function desksOn(uuid: string): var {
        return desks.filter(d => d.display === uuid);
    }

    // Rift measures its outer gap from below the space macOS keeps for the menu
    // bar, which a notched screen keeps even while the menu bar hides. So each
    // top line gives the space its screen keeps, and the screen gets a top gap
    // that puts windows one gap below the line. Rift forgets these when it
    // restarts, so they are given again whenever it comes back.
    property var reserved: ({})

    function reserveTop(uuid: string, kept: real): void {
        reserved[uuid] = kept;
        setGaps(uuid);
    }

    function setGaps(uuid: string): void {
        const outer = {
            top: Math.max(0, Theme.lineHeight + Theme.gap - reserved[uuid]),
            left: Theme.gap,
            bottom: Theme.gap,
            right: Theme.gap
        };
        Quickshell.execDetached(["rift-cli", "execute", "config", "set", "settings.layout.gaps.per_display." + uuid + ".outer", JSON.stringify(outer)]);
    }

    function goTo(index: int): void {
        Quickshell.execDetached(["rift-cli", "execute", "workspace", "switch", String(index)]);
    }

    function take(list): void {
        desks = list.map(d => ({
                    name: d.name,
                    index: d.index,
                    active: d.is_active,
                    focused: d.is_focused,
                    display: d.display_uuid,
                    windows: d.window_count,
                    focusedWindow: (d.windows ?? []).find(w => w.is_focused) ?? null
                }));
        available = true;
        // Rift has moved the windows by the time it reports; read their frames
        // now rather than at MacWindows' next poll, so the desk does not lag.
        MacWindows.refresh();
    }

    property Process query: Process {
        command: ["rift-cli", "query", "workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    rift.take(JSON.parse(text));
                } catch (_) {}
            }
        }
        onExited: code => {
            if (code !== 0)
                rift.available = false;
        }
    }

    // Events arrive in bursts (a switch moves several windows); answer once.
    property Timer settle: Timer {
        interval: 40
        onTriggered: rift.query.running = true
    }

    property Process events: Process {
        command: ["rift-cli", "subscribe", "mach", "*"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("layout_changed") || line.includes("selection_changed"))
                    return;
                rift.settle.restart();
            }
        }
        // Without Rift the client exits at once; look again later.
        onExited: retry.restart()
    }

    property Timer retry: Timer {
        interval: 3000
        onTriggered: {
            rift.events.running = true;
            rift.query.running = true;
            for (const uuid in rift.reserved)
                rift.setGaps(uuid);
        }
    }

    Component.onCompleted: query.running = true
}
