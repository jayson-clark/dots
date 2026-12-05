import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Git repositories under the configured folders, like departures: what branch,
// what is uncommitted, how far from the remote, and whether CI passed.
Panel {
    id: panel
    title: "Repositories"
    meta: list.length + (list.length === 1 ? " repository" : " repositories")
    columns: [
        { label: "Repo", width: 160 },
        { label: "Branch", width: 130 },
        { label: "State", width: 0 },
        { label: "Last", width: 60 },
        { label: "", width: 60 }
    ]
    empty: "No repositories in " + ShellState.repoRoots.join(", ") + "."
    hint: "↩ terminal in the repo · ⌘↩ reveal in Finder · esc done"

    // [{ path, name, branch, changes, ahead, behind, last, ci }]
    property var list: []
    property int scans: 0

    function ago(epoch: int): string {
        const s = Date.now() / 1000 - epoch;
        if (epoch <= 0)
            return "—";
        if (s < 3600)
            return Math.max(1, Math.round(s / 60)) + "m";
        if (s < 86400)
            return Math.round(s / 3600) + "h";
        return Math.round(s / 86400) + "d";
    }

    function state(r): string {
        const parts = [];
        if (r.changes > 0)
            parts.push(r.changes + " changed");
        if (r.ahead > 0)
            parts.push(r.ahead + " ahead");
        if (r.behind > 0)
            parts.push(r.behind + " behind");
        if (r.ci.startsWith("completed failure"))
            parts.push("CI failed");
        else if (r.ci.startsWith("in_progress") || r.ci.startsWith("queued"))
            parts.push("CI running");
        return parts.length > 0 ? parts.join(" · ") : "clean";
    }

    rows: list.map(r => ({
                cells: [
                    r.name,
                    { text: r.branch, mono: true },
                    { text: state(r), dim: true },
                    { text: ago(r.last), mono: true, dim: true },
                    r.ci.startsWith("completed failure") ? { text: "FAIL", alert: true } : (r.behind > 0 ? { text: "PULL", alert: true } : "")
                ]
            }))

    function take(text: string): void {
        const old = list;
        list = text.split("\n").filter(l => l.length > 0).map(l => {
            const [path, branch, changes, ahead, behind, last, ci] = l.split("\t");
            // CI is only asked for every few scans; keep the last answer between.
            const previous = old.find(r => r.path === path);
            return { path, name: path.split("/").pop(), branch, changes: +changes, ahead: +ahead, behind: +behind, last: +last, ci: ci || previous?.ci || "" };
        }).sort((a, b) => b.last - a.last);
    }

    function act(index: int, kind: string): void {
        const r = list[index];
        if (!r)
            return;
        if (kind === "secondary")
            Quickshell.execDetached(["open", r.path]);
        else if (kind === "primary")
            Quickshell.execDetached(["osascript", "-e", 'tell application "Terminal" to do script "cd " & quoted form of "' + r.path + '"', "-e", 'tell application "Terminal" to activate']);
    }

    property Process probe: Process {
        stdout: StdioCollector {
            onStreamFinished: panel.take(text)
        }
    }

    property Timer scan: Timer {
        interval: 20000
        repeat: true
        triggeredOnStart: true
        running: panel.active
        onTriggered: {
            // CI status costs a network round trip per repository: every sixth scan.
            const ci = panel.scans++ % 6 === 0 ? ["--ci"] : [];
            panel.probe.command = ["/bin/sh", Qt.resolvedUrl("../scripts/repos.sh").toString().replace("file://", "")].concat(ci, ShellState.repoRoots.map(ShellState.expand));
            panel.probe.running = true;
        }
    }
}
