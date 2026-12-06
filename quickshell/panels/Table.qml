import QtQuick
import ".."

// The desk's table: tracked small headers, hairline rows, tabular figures. A
// row that needs you carries signal red; the selected row inverts.
Item {
    id: table
    required property var panel
    property int selected: -1
    property bool focused: false

    implicitHeight: body.implicitHeight

    function columnWidths(): var {
        const fixed = panel.columns.reduce((sum, c) => sum + (c.width || 0), 0);
        return panel.columns.map(c => c.width || Math.max(80, width - fixed));
    }

    Column {
        id: body
        width: parent.width

        Item {
            width: parent.width
            height: 30
            Text {
                text: table.panel.title
                color: Theme.fg
                font.family: Theme.sans
                font.pixelSize: 15
            }
            Text {
                anchors.right: parent.right
                anchors.baseline: parent.children[0].baseline
                text: table.panel.meta
                color: Theme.dim
                font.family: Theme.sans
                font.pixelSize: 12
            }
        }

        Item {
            width: parent.width
            height: 26
            Row {
                Repeater {
                    model: table.panel.columns
                    Text {
                        required property var modelData
                        required property int index
                        width: table.columnWidths()[index]
                        text: modelData.label
                        color: Theme.dim
                        font.family: Theme.sans
                        font.pixelSize: 11
                        font.letterSpacing: 0.9
                        font.capitalization: Font.AllUppercase
                    }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.faint
            }
        }

        Repeater {
            model: table.panel.rows
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool isSelected: table.focused && table.selected === index
                width: body.width
                height: 40

                Rectangle {
                    anchors.fill: parent
                    anchors.bottomMargin: 1
                    color: row.isSelected ? Theme.fg : "transparent"
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: row.modelData.cells
                        Text {
                            required property var modelData
                            required property int index
                            readonly property var cell: typeof modelData === "string" ? { text: modelData } : modelData
                            width: table.columnWidths()[index]
                            rightPadding: 12
                            elide: Text.ElideRight
                            text: cell.text ?? ""
                            color: row.isSelected ? Theme.bg : (cell.alert ? Theme.signal : (cell.dim ? Theme.dim : Theme.fg))
                            font.family: cell.mono ? Theme.mono : Theme.sans
                            font.pixelSize: Theme.text
                        }
                    }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.faint
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: table.panel.act(row.index, "primary")
                }
            }
        }

        Text {
            visible: table.panel.rows.length === 0
            topPadding: 14
            text: table.panel.empty
            color: Theme.dim
            font.family: Theme.sans
            font.pixelSize: Theme.text
        }

        Text {
            topPadding: 16
            width: parent.width
            wrapMode: Text.Wrap
            text: table.focused ? table.panel.hint : Binds.of("deskFocus") + " select rows · " + Binds.span(Binds.of("services"), Binds.of("system")) + " switch panel"
            color: Theme.dim
            font.family: Theme.sans
            font.pixelSize: 12
        }
    }
}
