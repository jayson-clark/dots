import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Macos

// Caps / (Binds.shell.cheatsheet): every key of the setup on one card, over the screen in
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

    // Keys come from Binds: the shell's own, and Rift's as its config has them.
    // Keys that only work inside a surface (the launcher, the desk, resize
    // mode) belong to it and are written here.
    readonly property var columns: [
        [
            { title: "Windows", keys: [
                [Binds.riftExec("terminal.sh\\]"), "Terminal"],
                [Binds.rift("move_focus=left", "move_focus=down", "move_focus=up", "move_focus=right"), "Focus"],
                [Binds.rift("move_node=left", "move_node=down", "move_node=up", "move_node=right"), "Move window"],
                [Binds.rift("toggle_window_floating"), "Float / tile"],
                [Binds.rift("toggle_fullscreen_within_gaps"), "Fullscreen"],
                [Binds.rift("toggle_orientation"), "Flip the split"],
                [Binds.rift("ascend"), "Up to the parent"],
                [Binds.rift("descend"), "Down to a child"],
                ["Caps + drag", "Move or swap a window"]
            ] },
            { title: "Resize  ·  " + Binds.rift("binding_mode=resize"), keys: [
                ["H  L", "Narrower / wider"],
                ["K  J", "Shorter / taller"],
                ["Esc  ↩", "Done"]
            ] }
        ],
        [
            { title: "Workspaces", keys: [
                [Binds.span(Binds.rift("switch_to_workspace=0"), Binds.rift("switch_to_workspace=9")), "Go to workspace"],
                [Binds.span(Binds.rift("move_window_to_workspace=workspace=0,follow=true"), Binds.rift("move_window_to_workspace=workspace=9,follow=true")), "Send window there"],
                ["3 fingers", "Next / last workspace"],
                [Binds.riftExec("rex-session.sh"), "Rex window, session 1–10"],
                [Binds.rift("reload_config"), "Reload Rift"]
            ] },
            { title: "Launcher  ·  " + Binds.of("launcher"), keys: [
                ["↓ ↑  ⌃N ⌃P", "Next / previous"],
                ["⇥  ⇧⇥", "Next / previous section"],
                ["↩", "Open, or copy a sum"],
                ["⌘ ↩", "Show in Finder"]
            ] }
        ],
        [
            { title: "Shell", keys: [
                [Binds.of("lock"), "Lock"],
                [Binds.span(Binds.of("services"), Binds.of("system")), "Services, Inbox, Repos, System"],
                [Binds.of("deskFocus"), "Desk takes the keyboard"],
                [Binds.of("nextArt"), "Next art"],
                [Binds.of("cheatsheet"), "This sheet"],
                [Binds.riftExec("kickstart"), "Restart the shell"],
                [Binds.riftExec("darwin-rebuild"), "Rebuild the system"]
            ] },
            { title: "Desk  ·  " + Binds.of("deskFocus"), keys: [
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
                text: "Caps  hold Caps Lock (⌘⌃), tap it for Esc        " + Binds.of("cheatsheet") + "  or click to close"
                color: Theme.dim
                font.family: Theme.mono
                font.pixelSize: Theme.small
            }
        }
    }
}
