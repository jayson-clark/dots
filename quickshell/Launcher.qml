import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Macos

// Cmd+Space: one field for applications, files, repositories, settings, shell
// actions, sums and conversions, and the web. It hangs from the top line of the
// screen in use, and takes the keyboard without activating Quickshell, so the
// frontmost app keeps its menu bar.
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

    // Room around the box for its shadow, which falls only to the sides and
    // below: the system shadow would also rim the top, where the box joins the
    // line. Clicks there go through to what is underneath.
    readonly property int shade: 36

    implicitWidth: 720 + shade * 2
    implicitHeight: box.height + shade
    anchors.top: true
    margins.top: Theme.lineHeight
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {
        item: box
    }
    MacPanel.layer: MacPanelLayer.Overlay
    MacPanel.keyboardFocus: MacKeyboardFocus.Exclusive

    // Everything shown below the field, in reading order: the sum, then each
    // section's header and items. Only items and the sum can be selected.
    readonly property var rows: {
        const out = [];
        if (Search.calc)
            out.push({ type: "calc", calc: Search.calc });
        for (const section of Search.sections) {
            out.push({ type: "header", label: section.label });
            for (const item of section.items)
                out.push({ type: "item", item });
        }
        return out;
    }
    readonly property var selectable: rows.map((r, i) => r.type === "header" ? -1 : i).filter(i => i >= 0)
    property int selected: 0
    readonly property var current: {
        const row = rows[selectable[selected]];
        return row && row.type !== "header" ? row : null;
    }
    // Back to the top when the query changes; files arriving later keep the place.
    onSelectableChanged: selected = Math.min(selected, Math.max(0, selectable.length - 1))
    Connections {
        target: Search
        function onQueryChanged() {
            launcher.selected = 0;
        }
    }

    function move(step: int): void {
        selected = Math.max(0, Math.min(selectable.length - 1, selected + step));
    }

    // Tab goes to the first item of the next section, Shift+Tab to the previous.
    function jump(step: int): void {
        const heads = rows.map((r, i) => r.type === "header" ? i : -1).filter(i => i >= 0);
        const at = selectable[selected] ?? 0;
        const target = step > 0 ? heads.find(h => h > at) : heads.filter(h => h < at).slice(step > 0 ? 0 : -2)[0];
        const index = selectable.findIndex(i => i > (target ?? -1));
        if (target !== undefined && index >= 0)
            selected = index;
        else if (step < 0)
            selected = 0;
    }

    function run(row, alternate: bool): void {
        if (!row)
            return;
        if (row.type === "calc") {
            Quickshell.clipboardText = row.calc.copy;
        } else if (alternate) {
            if (!row.item.reveal)
                return;
            row.item.reveal();
        } else {
            row.item.run();
        }
        ShellState.launcher = false;
    }

    function hint(row): string {
        if (!row)
            return "esc  close";
        if (row.type === "calc")
            return "↩  copy result";
        const verbs = { app: "open", file: "open", repo: "terminal here", setting: "open pane", action: "run", web: "search" };
        return "↩  " + verbs[row.item.kind] + (row.item.reveal ? "      ⌘↩  show in Finder" : "") + "      ⇥  next section";
    }

    onVisibleChanged: {
        if (visible) {
            Search.open();
            input.text = "";
            // After the window has become key, or the request is lost.
            Qt.callLater(() => input.forceActiveFocus());
        }
    }

    RectangularShadow {
        anchors.fill: box
        offset.y: 10
        blur: 32
        spread: -4
        color: Qt.rgba(0, 0, 0, 0.55)
    }

    Rectangle {
        id: box
        x: launcher.shade
        width: 720
        height: body.height
        color: Theme.bg

        // Open at the top, where it joins the line.
        Rectangle {
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
            }
            width: 1
            color: Theme.faint
        }
        Rectangle {
            anchors {
                right: parent.right
                top: parent.top
                bottom: parent.bottom
            }
            width: 1
            color: Theme.faint
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.faint
        }

        Column {
            id: body
            width: parent.width

            Item {
                width: parent.width
                height: 58

                TextInput {
                    id: input
                    anchors {
                        left: parent.left
                        right: parent.right
                        leftMargin: 20
                        rightMargin: 20
                        verticalCenter: parent.verticalCenter
                    }
                    focus: true
                    clip: true
                    color: Theme.fg
                    font.family: Theme.sans
                    font.pixelSize: 22
                    font.weight: Font.Light
                    selectionColor: Theme.dim
                    selectedTextColor: Theme.fg
                    onTextChanged: Search.query = text
                    cursorDelegate: Rectangle {
                        width: 2
                        color: Theme.fg
                        visible: input.cursorVisible
                    }
                    Text {
                        visible: !input.text
                        text: "Apps, files, repos, settings, sums"
                        color: Theme.dim
                        font: input.font
                    }
                    // Typed text arrives through the input method, after the key
                    // event; keys not handled here must stay unaccepted to reach it.
                    // On macOS Qt reports Command as Control and Control as Meta.
                    Keys.onPressed: event => {
                        event.accepted = false;
                        const ctrl = event.modifiers & Qt.MetaModifier;
                        if (event.key === Qt.Key_Escape)
                            ShellState.launcher = false;
                        else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_N))
                            launcher.move(1);
                        else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_P))
                            launcher.move(-1);
                        else if (event.key === Qt.Key_Tab)
                            launcher.jump(1);
                        else if (event.key === Qt.Key_Backtab)
                            launcher.jump(-1);
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            launcher.run(launcher.current, event.modifiers & Qt.ControlModifier);
                        else
                            return;
                        event.accepted = true;
                    }
                }
            }

            Rectangle {
                visible: launcher.rows.length > 0
                width: parent.width
                height: 1
                color: Theme.faint
            }

            Repeater {
                model: launcher.rows

                Loader {
                    id: slot
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: launcher.selectable[launcher.selected] === index
                    width: body.width
                    sourceComponent: modelData.type === "calc" ? calcRow : modelData.type === "header" ? headerRow : itemRow
                }
            }

            Item {
                width: parent.width
                height: 30
                // With results, the last row's rule already closes the list.
                Rectangle {
                    visible: launcher.rows.length === 0
                    width: parent.width
                    height: 1
                    color: Theme.faint
                }
                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 20
                        verticalCenter: parent.verticalCenter
                    }
                    text: launcher.hint(launcher.current)
                    color: Theme.dim
                    font.family: Theme.sans
                    font.pixelSize: Theme.small
                }
            }
        }
    }

    // A sum or conversion: the answer as a figure, what was asked beneath it.
    Component {
        id: calcRow
        Item {
            readonly property var row: parent.modelData
            readonly property bool isSelected: parent.isSelected
            height: 86
            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 1
                anchors.rightMargin: 1
                anchors.bottomMargin: 1
                color: isSelected ? Theme.fg : "transparent"
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.faint
            }
            Text {
                id: figure
                x: 20
                y: 14
                width: parent.width - 40
                elide: Text.ElideRight
                text: row.calc.value
                color: isSelected ? Theme.bg : Theme.fg
                font.family: Theme.mono
                font.pixelSize: 32
                font.weight: Font.Light
                font.features: { "tnum": 1 }
            }
            Text {
                x: 21
                anchors.top: figure.bottom
                anchors.topMargin: 2
                text: "= " + row.calc.expression
                color: isSelected ? Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7) : Theme.dim
                font.family: Theme.mono
                font.pixelSize: Theme.small
            }
            MouseArea {
                anchors.fill: parent
                onClicked: launcher.run(row, false)
            }
        }
    }

    // A section's name, tracked small, as the desk's table headers are.
    Component {
        id: headerRow
        Item {
            height: 38
            Text {
                x: 20
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 7
                text: parent.parent.modelData.label
                color: Theme.dim
                font.family: Theme.sans
                font.pixelSize: Theme.small
                font.letterSpacing: 0.9
                font.capitalization: Font.AllUppercase
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.faint
            }
        }
    }

    // A result: icon, name, where it lives, ruled beneath; the selected one inverts.
    Component {
        id: itemRow
        Item {
            id: rowItem
            readonly property var item: parent.modelData.item
            readonly property bool isSelected: parent.isSelected
            readonly property int rowIndex: parent.index
            height: 36

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 1
                anchors.rightMargin: 1
                anchors.bottomMargin: 1
                color: rowItem.isSelected ? Theme.fg : "transparent"
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.faint
            }
            Image {
                id: icon
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                sourceSize: Qt.size(20, 20)
                source: rowItem.item.icon
                visible: rowItem.item.icon !== ""
                asynchronous: true
                smooth: true
                mipmap: true
            }
            Row {
                x: 52
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - 20
                spacing: 12
                Text {
                    id: name
                    width: Math.min(implicitWidth, parent.width * 0.6)
                    elide: Text.ElideRight
                    text: rowItem.item.name
                    color: rowItem.isSelected ? Theme.bg : Theme.fg
                    font.family: Theme.sans
                    font.pixelSize: 14
                }
                Text {
                    anchors.baseline: name.baseline
                    width: parent.width - name.width - parent.spacing
                    elide: Text.ElideMiddle
                    text: rowItem.item.detail
                    color: rowItem.isSelected ? Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.7) : Theme.dim
                    // Paths are data; key names and the like are words.
                    font.family: rowItem.item.detailMono ? Theme.mono : Theme.sans
                    font.pixelSize: rowItem.item.detailMono ? Theme.small : 12
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // Only a moving pointer selects, so one resting over the list
                // does not fight the arrow keys.
                onPositionChanged: launcher.selected = launcher.selectable.indexOf(rowItem.rowIndex)
                onClicked: mouse => launcher.run(parent.parent.modelData, mouse.modifiers & Qt.ControlModifier)
            }
        }
    }
}
