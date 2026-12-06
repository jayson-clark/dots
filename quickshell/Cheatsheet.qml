import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Macos

// Caps+/ (Cmd+Ctrl+/): every key of the setup on one card, over the screen in
// use. It takes no keyboard, so the keys it lists can be tried while it is up;
// the same key or a click puts it away.
PanelWindow {
    id: sheet
    required property var modelData
    screen: modelData

    MacScreen {
        id: info
        screen: sheet.screen
    }

    readonly property bool inUse: Rift.available ? Rift.focusedDisplay === info.uuid : sheet.screen === Quickshell.screens[0]
    visible: ShellState.cheatsheet && inUse

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Only the card takes clicks; around it they reach the windows.
    mask: Region {
        item: card
    }
    MacPanel.layer: MacPanelLayer.Overlay
    MacPanel.keyboardFocus: MacKeyboardFocus.None

    // Caps is Caps Lock held, which Karabiner makes Cmd+Ctrl.
    readonly property var columns: [
        [
            { title: "Windows", keys: [
                ["⌘ ↩", "Terminal"],
                ["⌘ H J K L", "Focus"],
                ["⌘⇧ H J K L", "Move window"],
                ["⌘⇧ Space", "Float / tile"],
                ["Caps F", "Fullscreen"],
                ["Caps B", "Flip the split"],
                ["Caps A", "Up to the parent"],
                ["Caps ⇧ A", "Down to a child"],
                ["Caps + drag", "Move or swap a window"]
            ] },
            { title: "Resize  ·  Caps R", keys: [
                ["H  L", "Narrower / wider"],
                ["K  J", "Shorter / taller"],
                ["Esc  ↩", "Done"]
            ] }
        ],
        [
            { title: "Workspaces", keys: [
                ["⌘ 1–0", "Go to workspace"],
                ["⌘⇧ 1–0", "Send window there"],
                ["3 fingers", "Next / last workspace"],
                ["⌘⇧ C", "Reload Rift"]
            ] },
            { title: "Launcher  ·  ⌘ Space", keys: [
                ["↓ ↑  ⌃N ⌃P", "Next / previous"],
                ["⇥  ⇧⇥", "Next / previous section"],
                ["↩", "Open, or copy a sum"],
                ["⌘ ↩", "Show in Finder"]
            ] }
        ],
        [
            { title: "Shell", keys: [
                ["⌘ Esc", "Lock"],
                ["Caps 1–4", "Services, Inbox, Repos, System"],
                ["Caps D", "Desk takes the keyboard"],
                ["Caps .", "Next art"],
                ["Caps /", "This sheet"],
                ["Caps S", "Restart the shell"],
                ["Caps ⇧ S", "Rebuild the system"]
            ] },
            { title: "Desk  ·  Caps D", keys: [
                ["J K  1–9", "Pick a row"],
                ["↩  ⌘ ↩", "Act / other act"],
                ["⌫  ⇧⌫", "Remove / clear all"],
                ["⇥  ⇧⇥", "Next / previous panel"],
                ["Esc", "Give the keyboard back"]
            ] }
        ]
    ]

    RectangularShadow {
        anchors.fill: card
        offset.y: 10
        blur: 32
        spread: -4
        color: Qt.rgba(0, 0, 0, 0.55)
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: body.width + 64
        height: body.height + 56
        color: Theme.bg
        border.width: 1
        border.color: Theme.faint

        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.cheatsheet = false
        }

        Column {
            id: body
            anchors.centerIn: parent
            spacing: 24

            Row {
                spacing: 48

                Repeater {
                    model: sheet.columns

                    Column {
                        required property var modelData
                        spacing: 22

                        Repeater {
                            model: parent.modelData

                            Column {
                                required property var modelData
                                spacing: 7

                                Text {
                                    text: modelData.title.toUpperCase()
                                    color: Theme.dim
                                    font.family: Theme.mono
                                    font.pixelSize: Theme.small
                                    font.letterSpacing: 1
                                    bottomPadding: 3
                                }

                                Repeater {
                                    model: parent.modelData.keys

                                    Row {
                                        required property var modelData
                                        spacing: 14

                                        Text {
                                            width: 124
                                            text: modelData[0]
                                            color: Theme.fg
                                            font.family: Theme.mono
                                            font.pixelSize: Theme.text
                                        }
                                        Text {
                                            text: modelData[1]
                                            color: Theme.fg
                                            font.family: Theme.sans
                                            font.pixelSize: Theme.text
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.faint
            }

            Text {
                text: "Caps  hold Caps Lock (⌘⌃), tap it for Esc        Caps /  or click to close"
                color: Theme.dim
                font.family: Theme.mono
                font.pixelSize: Theme.small
            }
        }
    }
}
