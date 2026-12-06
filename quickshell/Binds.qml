pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every global key, and how it is written on screen. The shell's own keys are
// listed here and bound by Shortcuts.qml; Rift's are read from its config, so
// the cheatsheet shows what Rift really has. Anything that names a key asks
// here instead of spelling it out.
Singleton {
    id: binds

    // The shell's keys, as Qt sequences.
    readonly property var shell: ({
            launcher: "Cmd+Space",
            lock: "Cmd+Escape",
            deskFocus: "Cmd+Ctrl+D",
            nextArt: "Cmd+Ctrl+.",
            cheatsheet: "Cmd+Ctrl+/",
            services: "Cmd+Ctrl+1",
            inbox: "Cmd+Ctrl+2",
            repos: "Cmd+Ctrl+3",
            system: "Cmd+Ctrl+4"
        })

    // How a chord is written: ⌘ ⌃ ⌥ ⇧ for modifiers, and Caps for ⌘⌃, which is
    // Caps Lock held (Karabiner); with ⌥ as well it is ⌘ + Caps Lock. Takes Qt
    // ("Cmd+Ctrl+D") and Rift ("Meta + Ctrl + D", "hold + D") spellings alike.
    function label(chord: string): string {
        if (!chord)
            return "";
        const parts = chord.split("+").map(p => p.trim()).reduce((all, p) => all.concat(combos[p] ?? [p]), []);
        const key = parts.pop();
        const has = m => parts.includes(m);
        const cmd = has("Cmd") || has("Meta"), ctrl = has("Ctrl"), alt = has("Alt") || has("Option"), shift = has("Shift");
        const name = keyNames[key] ?? key;
        if (cmd && ctrl)
            return (alt ? "⌘ Caps " : "Caps ") + (shift ? "⇧ " : "") + name;
        return (cmd ? "⌘" : "") + (ctrl ? "⌃" : "") + (alt ? "⌥" : "") + (shift ? "⇧" : "") + " " + name;
    }

    readonly property var keyNames: ({
            Escape: "Esc",
            Enter: "↩",
            Return: "↩",
            Tab: "⇥",
            Backspace: "⌫",
            Left: "←",
            Right: "→",
            Up: "↑",
            Down: "↓"
        })

    // A shell key, written out.
    function of(id: string): string {
        return label(shell[id]);
    }

    // Rift's chord for an action, as its config writes it with braces, quotes
    // and spaces dropped: "move_focus=left", "toggle_window_floating",
    // "binding_mode=resize". Several actions give one label sharing their
    // modifiers ("⌘ H J K L"). An exec action is found by part of its command;
    // when several keys run it, they are written as a range ("⌘ Caps 1–0").
    function rift(...actions): string {
        return join(actions.map(a => label(riftKeys.find(k => k.action === a)?.chord ?? "")));
    }
    function riftExec(part: string): string {
        const found = riftKeys.filter(k => k.action.startsWith("exec=") && k.action.includes(part)).map(k => label(k.chord));
        return found.length > 1 ? span(found[0], found[found.length - 1]) : (found[0] ?? "");
    }

    // "⌘ H", "⌘ J" → "⌘ H J"; and the first and last of a row of keys → "⌘ 1–0".
    function join(labels): string {
        const found = labels.filter(l => l);
        if (found.length === 0)
            return "";
        const cut = l => l.lastIndexOf(" ");
        return found[0] + found.slice(1).map(l => " " + l.slice(cut(l) + 1)).join("");
    }
    function span(first: string, last: string): string {
        if (!first || !last)
            return first || last;
        return first + "–" + last.slice(last.lastIndexOf(" ") + 1);
    }

    // Rift's config, as Rift reads it.
    property var combos: ({})
    property var riftKeys: []

    function parseRift(text: string): void {
        const found = {}, keys = [];
        let section = "";
        for (const raw of text.split("\n")) {
            const line = raw.trim();
            if (line.startsWith("[")) {
                section = line;
                continue;
            }
            let m;
            if (section === "[modifier_combinations]" && (m = line.match(/^(\w+)\s*=\s*"([^"]+)"/)))
                found[m[1]] = m[2].split("+").map(p => p.trim());
            else if (section === "[keys]" && (m = line.match(/^"([^"]+)"\s*=\s*(.+)$/)))
                keys.push({
                    chord: m[1],
                    action: m[2].replace(/[{}"\s]/g, "")
                });
        }
        combos = found;
        riftKeys = keys;
    }

    property FileView riftConfig: FileView {
        path: Quickshell.env("HOME") + "/.config/rift/config.toml"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: binds.parseRift(text())
    }
}
