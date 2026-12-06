pragma Singleton
import QtQuick

// The desk's tokens. Signal red is spent only on what needs you: a crash, an
// unseen notice, a failing build, the active desk.
QtObject {
    readonly property color bg: "#000000"
    readonly property color fg: "#e6e1d5"
    readonly property color dim: "#6f6b63"
    readonly property color faint: "#262521"
    readonly property color signal: "#ff4a2b"

    readonly property string sans: "Geist"
    readonly property string mono: "Geist Mono"

    readonly property int lineHeight: 34
    // Rift's gaps around and between windows; config/rift/config.toml agrees.
    readonly property int gap: 12
    readonly property int text: 13
    readonly property int small: 11
}
