import QtQuick

// A desk panel: a ranked table of things, and what can be done to them.
// `active` is true only while the panel shows on an uncovered desk, so panels
// gather data only then.
QtObject {
    property string title
    property string meta
    // [{ label, width }]: width in pixels, or 0 for the column that fills.
    property var columns: []
    // [{ cells: [string | { text, mono, dim, alert }], alert: bool }]
    property var rows: []
    property string hint
    // Shown in place of rows when there are none.
    property string empty: "Nothing here."
    property bool active: false

    // kind: "primary" (enter), "secondary" (cmd+enter), "remove" (backspace)
    function act(index: int, kind: string): void {}
    // Called after the panel has been in view for a moment.
    function looked(): void {}
}
