import QtQuick
import Quickshell
import Quickshell.Macos
import Quickshell.Networking

// The one line across the top of each screen: desks and the focused app on the
// left, what needs you and the time on the right. It sits under windows; Rift's
// outer gap keeps them clear of it. It steps aside while the menu bar shows.
PanelWindow {
    id: line
    required property var modelData
    screen: modelData
    visible: !info.menuBarShown

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.lineHeight
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    MacPanel.layer: MacPanelLayer.Bottom

    MacScreen {
        id: info
        screen: line.screen
    }

    // Keep content clear of the camera housing on notched screens.
    readonly property real leftLimit: info.hasNotch ? info.notch.x - 16 : width / 2
    readonly property real rightStart: info.hasNotch ? info.notch.x + info.notch.width + 16 : width / 2

    // Rift places windows one gap below the line on this screen.
    readonly property string reserve: info.uuid === "" ? "" : info.uuid + "@" + info.visibleArea.y
    onReserveChanged: tellRift()
    Component.onCompleted: tellRift()
    function tellRift(): void {
        if (reserve !== "")
            Rift.reserveTop(info.uuid, info.visibleArea.y);
    }

    readonly property var desks: Rift.desksOn(info.uuid)
    readonly property var front: MacApps.frontmost

    Row {
        id: left
        anchors {
            left: parent.left
            leftMargin: 20
            verticalCenter: parent.verticalCenter
        }
        spacing: 16

        Repeater {
            model: line.desks
            Item {
                id: desk
                required property var modelData
                width: label.implicitWidth
                height: Theme.lineHeight
                // Empty desks other than the visible one stay out of the way.
                visible: modelData.active || modelData.windows > 0
                Text {
                    id: label
                    anchors.verticalCenter: parent.verticalCenter
                    text: desk.modelData.name
                    color: desk.modelData.active ? Theme.fg : Theme.dim
                    font.family: Theme.mono
                    font.pixelSize: Theme.text
                }
                Rectangle {
                    visible: desk.modelData.active
                    anchors {
                        left: label.left
                        right: label.right
                        top: label.bottom
                        topMargin: 5
                        leftMargin: -2
                        rightMargin: -2
                    }
                    height: 1
                    color: desk.modelData.focused ? Theme.signal : Theme.dim
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Rift.goTo(desk.modelData.index)
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, line.leftLimit - x - left.x)
            elide: Text.ElideRight
            leftPadding: 10
            text: line.front ? line.front.name : ""
            color: Theme.fg
            font.family: Theme.sans
            font.pixelSize: Theme.text
        }
    }

    Row {
        anchors {
            right: parent.right
            rightMargin: 20
            verticalCenter: parent.verticalCenter
        }
        spacing: 18

        Text {
            visible: Notices.unseen.length > 0
            text: Notices.unseen.length + (Notices.unseen.length === 1 ? " notice" : " notices")
            color: Theme.signal
            font.family: Theme.sans
            font.pixelSize: Theme.text
        }

        Text {
            visible: MacPower.hasBattery
            text: Math.round(MacPower.percentage * 100) + "%" + (MacPower.charging ? " +" : "")
            color: MacPower.hasBattery && MacPower.percentage <= 0.1 && !MacPower.charging ? Theme.signal : Theme.dim
            font.family: Theme.mono
            font.pixelSize: Theme.text
        }

        Text {
            readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi && d.connected)
            readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected)
            text: wired ? "wired" : (wifi ? (wifi.networks.values.find(n => n.connected)?.name ?? "wi-fi") : "offline")
            color: wired || wifi ? Theme.dim : Theme.signal
            font.family: Theme.sans
            font.pixelSize: Theme.text
        }

        Text {
            id: clock
            text: Qt.formatDateTime(now.date, "ddd d MMM  HH:mm")
            color: Theme.fg
            font.family: Theme.mono
            font.pixelSize: Theme.text
        }
    }

    SystemClock {
        id: now
        precision: SystemClock.Minutes
    }
}
