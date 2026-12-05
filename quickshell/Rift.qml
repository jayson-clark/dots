pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
        }
    }

    Component.onCompleted: query.running = true
}
