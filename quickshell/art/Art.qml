import QtQuick
import ".."

// Live generative art drawn in characters. A field shader runs once per
// character cell into a small texture; the ASCII pass then picks each cell's
// glyph from a density ramp. Runs only while `running`.
Item {
    id: art

    // Which piece to draw: one of Art.pieces' ids.
    property string piece: "waves"
    property bool running: true
    property color ink: Theme.fg
    property int fontSize: 11

    // The pieces, in the order the cycle shortcut walks them.
    readonly property var pieces: [
        { id: "waves", name: "interference", mode: 0, gamma: 1.4 },
        { id: "smoke", name: "smoke", mode: 1, gamma: 1.1 },
        { id: "pendulum", name: "harmonograph", mode: 2, gamma: 0.55 },
        { id: "life", name: "life", life: true, gamma: 1.0 }
    ]
    readonly property var current: pieces.find(p => p.id === piece) ?? pieces[0]

    // Eleven steps from empty to dense.
    readonly property string ramp: " .·:-=+*#%@"

    readonly property real cellWidth: Math.ceil(metrics.advanceWidth)
    readonly property real cellHeight: Math.ceil(fontSize * 1.18)
    readonly property int columns: Math.max(1, Math.floor(width / cellWidth))
    readonly property int rows: Math.max(1, Math.floor(height / cellHeight))

    property real time: 0
    property real seed: Math.random() * 100
    property int generation: 0

    TextMetrics {
        id: metrics
        font.family: Theme.mono
        font.pixelSize: art.fontSize
        text: "@"
    }

    // The glyph atlas: one row of cells, one glyph each, drawn once.
    Row {
        id: glyphs
        visible: false
        Repeater {
            model: art.ramp.length
            Text {
                required property int index
                width: art.cellWidth
                height: art.cellHeight
                text: art.ramp[index]
                color: "white"
                font.family: Theme.mono
                font.pixelSize: art.fontSize
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
    ShaderEffectSource {
        id: atlas
        sourceItem: glyphs
        hideSource: true
        live: false
        smooth: true
        width: 0
        height: 0
        Component.onCompleted: scheduleUpdate()
    }

    // Continuous fields.
    ShaderEffect {
        id: field
        visible: false
        width: art.columns
        height: art.rows
        property real time: art.time
        property real mode: art.current.mode ?? 0
        property real ratio: (art.columns * art.cellWidth) / Math.max(1, art.rows * art.cellHeight)
        property real seed: art.seed
        fragmentShader: Qt.resolvedUrl("field.frag.qsb")
    }
    ShaderEffectSource {
        id: fieldSource
        sourceItem: field
        hideSource: true
        smooth: false
        width: 0
        height: 0
        textureSize: Qt.size(art.columns, art.rows)
    }

    // Life: each generation reads the previous one from its own texture.
    ShaderEffect {
        id: life
        visible: false
        width: art.columns
        height: art.rows
        property vector2d grid: Qt.vector2d(art.columns, art.rows)
        property real reset: 1
        property real seed: art.seed
        property var previous: lifeSource
        fragmentShader: Qt.resolvedUrl("life.frag.qsb")
    }
    ShaderEffectSource {
        id: lifeSource
        sourceItem: life
        hideSource: true
        recursive: true
        live: false
        smooth: false
        width: 0
        height: 0
        textureSize: Qt.size(art.columns, art.rows)
    }

    ShaderEffect {
        anchors.fill: parent
        property vector2d grid: Qt.vector2d(art.columns, art.rows)
        property real glyphs: art.ramp.length
        property real gamma: art.current.gamma
        property real channel: art.current.life ? 1 : 0
        property color ink: art.ink
        property var field: art.current.life ? lifeSource : fieldSource
        property var atlas: atlas
        fragmentShader: Qt.resolvedUrl("ascii.frag.qsb")
    }

    // Twenty frames a second is plenty for something this slow, and cheap.
    Timer {
        running: art.running && !art.current.life && art.visible
        interval: 50
        repeat: true
        onTriggered: art.time += 0.05
    }

    Timer {
        running: art.running && !!art.current.life && art.visible
        interval: 140
        repeat: true
        onTriggered: {
            art.generation++;
            // A board left long enough settles into still lifes; begin again.
            const restart = art.generation % 900 === 0;
            if (restart)
                art.seed = Math.random() * 100;
            life.reset = restart ? 1 : 0;
            lifeSource.scheduleUpdate();
        }
    }

    function restartLife(): void {
        generation = 0;
        seed = Math.random() * 100;
        life.reset = 1;
        lifeSource.scheduleUpdate();
    }

    onPieceChanged: if (current.life) restartLife()
    onColumnsChanged: if (current.life) restartLife()
    onRowsChanged: if (current.life) restartLife()
    Component.onCompleted: if (current.life) restartLife()
}
