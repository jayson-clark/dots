import QtQuick
import Quickshell
import Quickshell.Macos

// Cmd+Space: type to find an application or a shell action, enter to run it.
// Takes the keyboard without activating Quickshell, so the frontmost app keeps
// its menu bar, as with Spotlight.
PanelWindow {
    id: launcher
    required property var modelData
    screen: modelData

    MacScreen {
        id: info
        screen: launcher.screen
    }

    readonly property bool inUse: Rift.available ? Rift.focusedDisplay === info.uuid : launcher.screen === Quickshell.screens[0]
    visible: ShellState.launcher && inUse

    implicitWidth: 680
    implicitHeight: box.implicitHeight
    anchors.top: true
    margins.top: Math.round(screen.height * 0.2)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    MacPanel.layer: MacPanelLayer.Overlay
    MacPanel.keyboardFocus: MacKeyboardFocus.Exclusive
    MacPanel.shadow: true

    readonly property var actions: [
        { name: "Lock screen", kind: "action", run: () => ShellState.locked = true },
        { name: "Sleep", kind: "action", run: () => Quickshell.execDetached(["pmset", "sleepnow"]) },
        { name: "Next art", kind: "action", run: () => Shortcuts.nextArt() },
        { name: "Reload shell", kind: "action", run: () => Quickshell.reload(true) }
    ]

    // Ranks by where the query matches: name start, word start, anywhere, keywords.
    function score(name: string, keywords, q: string): int {
        const n = name.toLowerCase();
        if (n.startsWith(q))
            return 4;
        if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
            return 3;
        if (n.includes(q))
            return 2;
        if ((keywords ?? []).some(k => k.toLowerCase().includes(q)))
            return 1;
        return 0;
    }

    readonly property var results: {
        const q = input.text.trim().toLowerCase();
        const apps = DesktopEntries.applications.values.map(a => ({ name: a.name, kind: "application", entry: a, keywords: a.keywords }));
        const all = apps.concat(actions);
        if (q.length === 0)
            return [];
        return all.map(r => ({ r, s: score(r.name, r.keywords, q) })).filter(x => x.s > 0).sort((a, b) => b.s - a.s || a.r.name.length - b.r.name.length).slice(0, 8).map(x => x.r);
    }
    property int selected: 0
    onResultsChanged: selected = 0

    function run(r): void {
        ShellState.launcher = false;
        if (!r)
            return;
        if (r.entry)
            r.entry.execute();
        else
            r.run();
    }

    onVisibleChanged: {
        if (visible) {
            input.text = "";
            // After the window has become key, or the request is lost.
            Qt.callLater(() => input.forceActiveFocus());
        }
    }

    Rectangle {
        id: box
        width: parent.width
        implicitHeight: content.implicitHeight + 40
        color: Theme.bg
        border.color: Theme.dim
        border.width: 1

        Column {
            id: content
            x: 24
            y: 20
            width: parent.width - 48

            TextInput {
                id: input
                focus: true
                width: parent.width
                color: Theme.fg
                font.family: Theme.sans
                font.pixelSize: 26
                font.weight: Font.Light
                selectionColor: Theme.dim
                cursorDelegate: Rectangle {
                    width: 2
                    color: Theme.fg
                }
                Text {
                    visible: !input.text
                    text: "Applications and actions"
                    color: Theme.faint
                    font: input.font
                }
                // Typed text arrives through the input method, after the key
                // event; keys not handled here must stay unaccepted to reach it.
                Keys.onPressed: event => {
                    event.accepted = false;
                    if (event.key === Qt.Key_Escape) {
                        ShellState.launcher = false;
                    } else if (event.key === Qt.Key_Down || (event.key === Qt.Key_N && event.modifiers & Qt.MetaModifier)) {
                        launcher.selected = Math.min(launcher.results.length - 1, launcher.selected + 1);
                    } else if (event.key === Qt.Key_Up || (event.key === Qt.Key_P && event.modifiers & Qt.MetaModifier)) {
                        launcher.selected = Math.max(0, launcher.selected - 1);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        launcher.run(launcher.results[launcher.selected]);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }

            Item {
                width: 1
                height: launcher.results.length > 0 ? 16 : 0
            }
            Rectangle {
                visible: launcher.results.length > 0
                width: parent.width
                height: 1
                color: Theme.faint
            }

            Repeater {
                model: launcher.results
                Item {
                    id: item
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: launcher.selected === index
                    width: content.width
                    height: 38
                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: -10
                        anchors.rightMargin: -10
                        color: item.isSelected ? Theme.fg : "transparent"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.name
                        color: item.isSelected ? Theme.bg : Theme.fg
                        font.family: Theme.sans
                        font.pixelSize: 15
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.kind + (item.isSelected ? "  ↩" : "")
                        color: item.isSelected ? Theme.bg : Theme.dim
                        font.family: Theme.sans
                        font.pixelSize: 12
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: launcher.run(item.modelData)
                    }
                }
            }
        }
    }
}
