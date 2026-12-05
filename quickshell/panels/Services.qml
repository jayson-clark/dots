import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Dev servers and containers that are up. One that disappears stays listed in
// red as stopped until it is dismissed, so a crash is not missed.
Panel {
    id: panel
    title: "Running"
    meta: {
        const up = list.filter(s => !s.gone);
        const procs = up.filter(s => s.kind === "process").length;
        const boxes = up.filter(s => s.kind === "docker").length;
        return procs + (procs === 1 ? " server" : " servers") + (boxes > 0 ? " · " + boxes + (boxes === 1 ? " container" : " containers") : "");
    }
    columns: [
        { label: "Port", width: 80 },
        { label: "Service", width: 150 },
        { label: "Project", width: 0 },
        { label: "Up", width: 90 },
        { label: "", width: 80 }
    ]
    empty: "No servers are running from your projects."
    hint: "↩ open in browser · ⌘↩ terminal in its folder · ⌫ stop, or dismiss a stopped one · esc done"

    // [{ key, kind, port, pid, name, cwd, up, gone }]
    property var list: []

    rows: list.map(s => ({
                cells: [
                    { text: ":" + s.port, mono: true },
                    s.name,
                    { text: s.kind === "docker" ? "docker" : s.cwd.replace(ShellState.home, "~"), dim: true },
                    { text: s.gone ? "—" : s.up, mono: true, dim: true },
                    s.gone ? { text: "STOPPED", alert: true } : ""
                ]
            }))

    function take(text: string): void {
        const fresh = text.split("\n").filter(l => l.length > 0).map(l => {
            const [kind, port, pid, name, cwd, up] = l.split("\t");
            return { key: kind + ":" + port + ":" + name, kind, port, pid, name, cwd, up, gone: false };
        });
        const keys = fresh.map(s => s.key);
        const gone = list.filter(s => !keys.includes(s.key)).map(s => Object.assign({}, s, { gone: true }));
        list = fresh.concat(gone);
    }

    function act(index: int, kind: string): void {
        const s = list[index];
        if (!s)
            return;
        if (kind === "remove") {
            if (s.gone)
                list = list.filter((_, i) => i !== index);
            else if (s.kind === "docker")
                Quickshell.execDetached(["docker", "stop", s.name]);
            else
                Quickshell.execDetached(["kill", s.pid]);
            scan.restart();
        } else if (kind === "primary" && !s.gone && s.port !== "-") {
            Quickshell.execDetached(["open", "http://localhost:" + s.port]);
        } else if (kind === "secondary" && s.cwd) {
            Quickshell.execDetached(["osascript", "-e", 'tell application "Terminal" to do script "cd " & quoted form of "' + s.cwd + '"', "-e", 'tell application "Terminal" to activate']);
        }
    }

    property Process probe: Process {
        command: ["/bin/sh", Qt.resolvedUrl("../scripts/services.sh").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: panel.take(text)
        }
    }

    property Timer scan: Timer {
        interval: 4000
        repeat: true
        triggeredOnStart: true
        running: panel.active
        onTriggered: panel.probe.running = true
    }
}
