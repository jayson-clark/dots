import QtQuick
import Quickshell
import Quickshell.Macos
import "art"
import "panels"

// What lies under the windows of each screen: the time, the panel on show, and
// generative art. Covered parts stop working; uncovered, it is the desk.
PanelWindow {
    id: desk
    required property var modelData
    screen: modelData

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    // Starts under the top line: both sit on the same layer, where macOS stacks
    // whichever was last brought forward on top, so overlapping would let a
    // click on the desk hide the line.
    margins.top: Theme.lineHeight
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    // Above desktop icons and widgets, below every window.
    MacPanel.layer: MacPanelLayer.Bottom
    MacPanel.keyboardFocus: focused ? MacKeyboardFocus.Exclusive : MacKeyboardFocus.None

    MacScreen {
        id: info
        screen: desk.screen
    }

    // Keyboard focus goes to the desk of the screen in use.
    readonly property bool inUse: Rift.available ? Rift.focusedDisplay === info.uuid : desk.screen === Quickshell.screens[0]
    readonly property bool focused: ShellState.deskFocus && inUse

    // Window frames on this screen, in the desk's coordinates.
    readonly property var frames: MacWindows.windows.values.map(w => w.geometry).filter(g => g.x < desk.screen.x + desk.screen.width && g.x + g.width > desk.screen.x && g.y < desk.screen.y + desk.screen.height && g.y + g.height > desk.screen.y).map(g => Qt.rect(g.x - desk.screen.x, g.y - desk.screen.y - Theme.lineHeight, g.width, g.height))

    // Share of a rect hidden by windows, sampled on a coarse grid.
    function coverage(r): real {
        let hidden = 0, total = 0;
        for (let y = r.y + r.height / 12; y < r.y + r.height; y += r.height / 6)
            for (let x = r.x + r.width / 12; x < r.x + r.width; x += r.width / 6) {
                total++;
                if (frames.some(f => x >= f.x && x < f.x + f.width && y >= f.y && y < f.y + f.height))
                    hidden++;
            }
        return total > 0 ? hidden / total : 0;
    }

    // Rift says at once when this screen's workspace has no windows, before the
    // frames above catch up; then nothing covers the desk.
    readonly property bool bare: Rift.available && Rift.desksOn(info.uuid).find(d => d.active)?.windows === 0

    readonly property bool artShown: (bare || coverage(Qt.rect(art.x, art.y, art.width, art.height)) < 0.97) && !MacSession.locked
    readonly property bool panelShown: (bare || coverage(Qt.rect(0, 0, 760, desk.height)) < 0.97) && !MacSession.locked

    onPanelShownChanged: Panels.report(desk.screen.name, panelShown)
    Component.onCompleted: Panels.report(desk.screen.name, panelShown)
    Component.onDestruction: Panels.report(desk.screen.name, false)

    Item {
        id: left
        x: 64
        y: 54
        width: Math.min(660, desk.width * 0.5 - 96)
        height: desk.height - y

        Text {
            id: clock
            text: Qt.formatTime(now.date, "HH:mm")
            color: Theme.fg
            font.family: Theme.sans
            font.pixelSize: 96
            font.weight: Font.Light
            font.letterSpacing: -2.5
        }
        Text {
            id: date
            anchors.top: clock.bottom
            anchors.topMargin: 4
            x: 4
            text: Qt.formatDate(now.date, "dddd d MMMM")
            color: Theme.dim
            font.family: Theme.sans
            font.pixelSize: Theme.text
        }

        Table {
            id: table
            anchors.top: date.bottom
            anchors.topMargin: 48
            width: parent.width
            panel: Panels.current
            focused: desk.focused
        }
    }

    Art {
        id: art
        x: left.x + left.width + 72
        y: 40
        width: desk.width - x - 40
        height: desk.height - y - 64
        piece: ShellState.art
        running: desk.artShown
        ink: Theme.dim
    }

    Text {
        anchors {
            right: art.right
            top: art.bottom
            topMargin: 18
        }
        text: art.current.name + (art.current.life ? " · generation " + art.generation : "") + "   " + Binds.of("nextArt") + " next"
        color: Theme.faint
        font.family: Theme.mono
        font.pixelSize: Theme.small
    }

    SystemClock {
        id: now
        precision: SystemClock.Minutes
    }

    // Row keys while the desk has the keyboard.
    Item {
        focus: desk.focused
        Keys.onPressed: event => {
            event.accepted = false;
            const rows = Panels.current.rows.length;
            const ctrl = event.modifiers & Qt.ControlModifier; // Qt maps Command to Control on macOS
            if (event.key === Qt.Key_Escape) {
                ShellState.deskFocus = false;
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) {
                table.selected = Math.min(rows - 1, table.selected + 1);
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) {
                table.selected = Math.max(0, table.selected - 1);
            } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                table.selected = Math.min(rows - 1, event.key - Qt.Key_1);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                Panels.current.act(Math.max(0, table.selected), ctrl ? "secondary" : "primary");
            } else if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
                Panels.current.act(table.selected, event.modifiers & Qt.ShiftModifier ? "clear" : "remove");
            } else if (event.key === Qt.Key_Tab) {
                Panels.cycle(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                table.selected = 0;
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    onFocusedChanged: if (focused) table.selected = Math.max(0, table.selected)
}
