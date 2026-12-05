import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Macos
import ".."

// The machine's load, and the processes most responsible for it.
Panel {
    id: panel
    title: "System"
    meta: "up " + duration(stats.uptime)
    columns: [
        { label: "", width: 140 },
        { label: "Now", width: 150 },
        { label: "Detail", width: 0 }
    ]
    hint: "esc done"

    function bytes(n: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1000 && i < units.length - 1) {
            n /= 1000;
            i++;
        }
        return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1)) + " " + units[i];
    }

    function duration(s: int): string {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return d > 0 ? d + "d " + h + "h" : (h > 0 ? h + "h " + m + "m" : m + "m");
    }

    property var top: []

    rows: {
        const memory = stats.memoryUsed / Math.max(1, stats.memoryTotal);
        const disk = stats.diskUsed / Math.max(1, stats.diskTotal);
        const list = [
            { cells: ["cpu", { text: Math.round(stats.cpu * 100) + "%", mono: true, alert: stats.cpu > 0.9 }, { text: "load " + stats.load.map(v => v.toFixed(2)).join("  ") + " on " + stats.cores + " cores", dim: true }] },
            { cells: ["memory", { text: Math.round(memory * 100) + "%", mono: true, alert: memory > 0.92 }, { text: bytes(stats.memoryUsed) + " of " + bytes(stats.memoryTotal) + (stats.swapUsed > 0 ? " · swap " + bytes(stats.swapUsed) : ""), dim: true }] },
            { cells: ["disk", { text: Math.round(disk * 100) + "%", mono: true, alert: disk > 0.92 }, { text: bytes(stats.diskTotal - stats.diskUsed) + " free of " + bytes(stats.diskTotal), dim: true }] },
            { cells: ["network", { text: "↓ " + bytes(stats.netIn) + "/s", mono: true }, { text: "↑ " + bytes(stats.netOut) + "/s", dim: true }] }
        ];
        if (MacPower.hasBattery)
            list.push({ cells: ["battery", { text: Math.round(MacPower.percentage * 100) + "%", mono: true, alert: MacPower.percentage < 0.1 && !MacPower.charging }, { text: MacPower.charging ? (MacPower.timeToFull > 0 ? "full in " + duration(MacPower.timeToFull) : "charging") : (MacPower.onBattery ? (MacPower.timeToEmpty > 0 ? duration(MacPower.timeToEmpty) + " left" : "on battery") : "on power"), dim: true }] });
        if (stats.thermal >= 2)
            list.push({ cells: ["thermal", { text: stats.thermal === 3 ? "critical" : "serious", alert: true }, { text: "the machine is slowing itself down", dim: true }] });
        for (const p of top)
            list.push({ cells: [{ text: p.name, dim: true }, { text: p.cpu + "%", mono: true, dim: true }, { text: bytes(p.rss * 1024), dim: true }] });
        return list;
    }

    property MacSystemStats stats: MacSystemStats {
        running: panel.active
        interval: 2000
    }

    property Process probe: Process {
        command: ["/bin/ps", "-Ao", "pcpu=,rss=,comm=", "-r"]
        stdout: StdioCollector {
            onStreamFinished: panel.top = text.split("\n").filter(l => l.trim()).slice(0, 4).map(l => {
                const m = l.trim().match(/^([\d.]+)\s+(\d+)\s+(.*)$/);
                return m ? { cpu: Math.round(+m[1]), rss: +m[2], name: m[3].split("/").pop() } : null;
            }).filter(p => p)
        }
    }

    property Timer scan: Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: panel.active
        onTriggered: panel.probe.running = true
    }
}
