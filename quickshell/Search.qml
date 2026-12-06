pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Macos
import "Calc.js" as Calc

// What the launcher finds for a query: a sum or conversion, then applications,
// settings, repositories, actions and files in fixed sections, so things stay
// where the hand expects them, and the web last.
Singleton {
    id: search

    property string query: ""
    readonly property string q: query.trim().toLowerCase()

    readonly property var calc: Calc.evaluate(query)

    // Ranks by where the query matches: name start, word start, anywhere, keywords.
    // Punctuation is ignored at the start, so "wifi" finds Wi-Fi.
    function score(name: string, keywords, q: string): int {
        const n = name.toLowerCase();
        const bare = s => s.replace(/[^a-z0-9]/g, "");
        if (n.startsWith(q) || (bare(q).length > 0 && bare(n).startsWith(bare(q))))
            return 4;
        if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
            return 3;
        if (n.includes(q))
            return 2;
        if ((keywords ?? []).some(k => k.toLowerCase().includes(q)))
            return 1;
        return 0;
    }

    function rank(items, limit: int): var {
        return items.map(r => ({ r, s: score(r.name, r.keywords, q) })).filter(x => x.s > 0).sort((a, b) => b.s - a.s || a.r.name.length - b.r.name.length).slice(0, limit).map(x => x.r);
    }

    function tilde(path: string): string {
        return path.startsWith(ShellState.home) ? "~" + path.slice(ShellState.home.length) : path;
    }

    // Icons come from Finder; a path that would break the image URL goes without.
    function fileIcon(path: string): string {
        return /[#?]/.test(path) ? "" : Quickshell.iconPath(path);
    }

    function terminalAt(path: string): void {
        const script = 'tell application "Terminal" to do script "cd " & quoted form of (system attribute "QS_DIR")';
        Quickshell.execDetached({
            command: ["osascript", "-e", script, "-e", 'tell application "Terminal" to activate'],
            environment: { QS_DIR: path }
        });
    }

    // Shell actions carry the shell's icon, and their key where they have one.
    readonly property var actions: [
        { name: "Lock screen", detail: "⌘ Esc", keywords: ["lock"], run: () => MacSession.lock() },
        { name: "Sleep", keywords: ["suspend"], run: () => Quickshell.execDetached(["pmset", "sleepnow"]) },
        { name: "Next art", detail: "⌃⌘ Period", keywords: ["wallpaper", "desk"], run: () => Shortcuts.nextArt() },
        { name: "Reload shell", keywords: ["quickshell", "restart"], run: () => Quickshell.reload(true) }
    ].map(a => Object.assign({ kind: "action", detail: "", icon: Quickshell.iconPath(ShellState.home + "/Applications/Quickshell.app") }, a))

    // System Settings panes; their bundle names are internal, so named here.
    readonly property var settings: [
        ["Wi-Fi", "com.apple.wifi-settings-extension", ["wireless", "network"]],
        ["Bluetooth", "com.apple.BluetoothSettings", []],
        ["Network", "com.apple.Network-Settings.extension", ["ethernet", "proxy", "dns", "firewall"]],
        ["VPN", "com.apple.NetworkExtensionSettingsUI.NESettingsUIExtension", []],
        ["Battery", "com.apple.Battery-Settings.extension", ["power", "energy"]],
        ["General", "com.apple.systempreferences.GeneralSettings", []],
        ["About This Mac", "com.apple.SystemProfiler.AboutExtension", ["serial", "version", "model"]],
        ["Software Update", "com.apple.Software-Update-Settings.extension", ["upgrade"]],
        ["Storage", "com.apple.settings.Storage", ["disk", "space"]],
        ["AirDrop & Handoff", "com.apple.AirDrop-Handoff-Settings.extension", ["continuity"]],
        ["Login Items & Extensions", "com.apple.LoginItems-Settings.extension", ["startup", "launch"]],
        ["Language & Region", "com.apple.Localization-Settings.extension", ["locale"]],
        ["Date & Time", "com.apple.Date-Time-Settings.extension", ["clock", "timezone"]],
        ["Sharing", "com.apple.Sharing-Settings.extension", ["ssh", "remote login", "screen sharing", "file sharing"]],
        ["Time Machine", "com.apple.Time-Machine-Settings.extension", ["backup"]],
        ["Transfer or Reset", "com.apple.Transfer-Reset-Settings.extension", ["erase"]],
        ["Startup Disk", "com.apple.Startup-Disk-Settings.extension", ["boot"]],
        ["Accessibility", "com.apple.Accessibility-Settings.extension", ["zoom", "voiceover"]],
        ["Appearance", "com.apple.Appearance-Settings.extension", ["dark mode", "accent"]],
        ["Control Center", "com.apple.ControlCenter-Settings.extension", ["menu bar"]],
        ["Desktop & Dock", "com.apple.Desktop-Settings.extension", ["dock", "mission control", "hot corners", "stage manager"]],
        ["Displays", "com.apple.Displays-Settings.extension", ["monitor", "resolution", "night shift", "brightness"]],
        ["Wallpaper", "com.apple.Wallpaper-Settings.extension", ["background"]],
        ["Notifications", "com.apple.Notifications-Settings.extension", ["alerts"]],
        ["Sound", "com.apple.Sound-Settings.extension", ["audio", "volume", "output", "input"]],
        ["Focus", "com.apple.Focus-Settings.extension", ["do not disturb"]],
        ["Screen Time", "com.apple.Screen-Time-Settings.extension", []],
        ["Lock Screen", "com.apple.Lock-Screen-Settings.extension", ["screen saver", "password"]],
        ["Privacy & Security", "com.apple.settings.PrivacySecurity.extension", ["permissions", "accessibility", "full disk access", "screen recording", "filevault"]],
        ["Touch ID & Password", "com.apple.Touch-ID-Settings.extension", ["fingerprint"]],
        ["Users & Groups", "com.apple.Users-Groups-Settings.extension", ["accounts"]],
        ["Internet Accounts", "com.apple.Internet-Accounts-Settings.extension", ["mail", "calendar"]],
        ["Keyboard", "com.apple.Keyboard-Settings.extension", ["shortcuts", "input sources", "dictation"]],
        ["Trackpad", "com.apple.Trackpad-Settings.extension", ["gestures", "scrolling"]],
        ["Mouse", "com.apple.Mouse-Settings.extension", ["scrolling"]],
        ["Printers & Scanners", "com.apple.Print-Scan-Settings.extension", ["printer"]],
        ["Spotlight", "com.apple.Spotlight-Settings.extension", []],
        ["Siri", "com.apple.Siri-Settings.extension", ["apple intelligence"]]
    ].map(([name, id, keywords]) => ({
        kind: "setting",
        name,
        keywords,
        detail: "",
        icon: Quickshell.iconPath("/System/Applications/System Settings.app"),
        run: () => Quickshell.execDetached(["open", "x-apple.systempreferences:" + id])
    }))

    // Repositories under the desk's repo folders, found each time the launcher opens.
    property var repos: []
    property Process repoScan: Process {
        stdout: StdioCollector {
            onStreamFinished: search.repos = text.split("\n").filter(l => l.length > 0).map(git => {
                const path = git.slice(0, -"/.git".length);
                return {
                    kind: "repo",
                    name: path.slice(path.lastIndexOf("/") + 1),
                    detail: search.tilde(path.slice(0, path.lastIndexOf("/"))),
                    detailMono: true,
                    path,
                    icon: search.fileIcon(path),
                    run: () => search.terminalAt(path),
                    reveal: () => Quickshell.execDetached(["open", "-R", path])
                };
            })
        }
    }

    // Files and folders in the home folder, from the Spotlight index.
    property var files: []
    property string filesFor: ""
    property Process fileFind: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                if (search.filesFor !== search.q)
                    return;
                // Applications and repositories have their own sections.
                const repoPaths = search.repos.map(r => r.path);
                const found = text.split("\n").filter(p => p.length > 0 && !/\.app(\/|$)/.test(p) && !repoPaths.includes(p)).map(path => {
                    const slash = path.lastIndexOf("/");
                    return {
                        kind: "file",
                        name: path.slice(slash + 1),
                        detail: search.tilde(path.slice(0, slash)),
                        detailMono: true,
                        path,
                        depth: path.split("/").length,
                        icon: search.fileIcon(path),
                        run: () => Quickshell.execDetached(["open", path]),
                        reveal: () => Quickshell.execDetached(["open", "-R", path])
                    };
                });
                // Closest to home first among equally good names.
                search.files = found.map(r => ({ r, s: search.score(r.name, [], search.q) })).filter(x => x.s >= 2).sort((a, b) => b.s - a.s || a.r.depth - b.r.depth || a.r.name.length - b.r.name.length).slice(0, 5).map(x => x.r);
            }
        }
    }
    property Timer fileDelay: Timer {
        interval: 120
        onTriggered: {
            search.fileFind.running = false;
            if (search.q.length < 2) {
                search.files = [];
                return;
            }
            search.filesFor = search.q;
            // Hidden folders, Library, dependencies and build output are noise here.
            search.fileFind.command = ["/bin/sh", "-c", 'mdfind -onlyin "$HOME" -name "$1" 2>/dev/null | grep -v -E "/Library/|/\\.|/node_modules/|/target/|/build/|/dist/|CMakeFiles|_autogen/|\\.(o|d|pyc)$" | head -n 80', "sh", search.q];
            search.fileFind.running = true;
        }
    }
    onQChanged: {
        if (files.length > 0 && !files.some(f => score(f.name, [], q) >= 2))
            files = [];
        fileDelay.restart();
    }

    // The default browser, for the web row's icon.
    property string browser: ""
    property Process browserFind: Process {
        running: true
        command: ["osascript", "-l", "JavaScript", "-e", 'ObjC.import("AppKit"); $.NSWorkspace.sharedWorkspace.URLForApplicationToOpenURL($.NSURL.URLWithString("https://example.com")).path.js']
        stdout: StdioCollector {
            onStreamFinished: search.browser = text.trim()
        }
    }

    readonly property var web: ({
            kind: "web",
            name: "Search the web for “" + query.trim() + "”",
            detail: "",
            icon: browser ? Quickshell.iconPath(browser) : "",
            run: () => Quickshell.execDetached(["open", "https://www.google.com/search?q=" + encodeURIComponent(query.trim())])
        })

    // Sections in a fixed order; empty ones are left out.
    readonly property var sections: {
        if (q.length === 0)
            return [];
        const apps = DesktopEntries.applications.values.map(a => ({
                    kind: "app",
                    name: a.name,
                    keywords: a.keywords,
                    detail: "",
                    icon: Quickshell.iconPath(a.icon),
                    path: a.icon,
                    run: () => a.execute(),
                    reveal: a.icon.startsWith("/") ? () => Quickshell.execDetached(["open", "-R", a.icon]) : null
                }));
        return [
            { label: "Applications", items: rank(apps, 5) },
            { label: "Settings", items: rank(settings, 3) },
            { label: "Repositories", items: rank(repos, 3) },
            { label: "Actions", items: rank(actions, 3) },
            { label: "Files", items: files },
            { label: "Web", items: [web] }
        ].filter(s => s.items.length > 0);
    }

    function open(): void {
        query = "";
        files = [];
        repoScan.command = ["/bin/sh", "-c", 'for root in "$@"; do [ -d "$root" ] && find "$root" -mindepth 1 -maxdepth 3 -name .git -prune 2>/dev/null; done | sort -u', "sh"].concat(ShellState.repoRoots.map(ShellState.expand));
        repoScan.running = true;
    }
}
