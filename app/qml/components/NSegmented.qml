import QtQuick

// Segment-Auswahl im Nothing-Stil: umrandete Kapsel, gewählte Option weiß gefüllt
Item {
    id: seg
    property var options: []          // [{ key, label }]
    property string current: ""
    property string mono: "Consolas"
    property color fg: "white"
    property color bg: "black"
    property color line: "#2a2a2a"
    signal picked(string key)

    readonly property int idx: {
        for (var i = 0; i < options.length; i++) if (options[i].key === current) return i
        return 0
    }
    implicitHeight: 38

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: "transparent"
        border.width: 1
        border.color: seg.line
    }
    Rectangle {
        id: knob
        y: 3
        height: parent.height - 6
        width: (seg.width - 6) / Math.max(1, seg.options.length)
        x: 3 + seg.idx * width
        radius: height / 2
        color: seg.fg
        Behavior on x { SpringAnimation { spring: 4.5; damping: 0.55; epsilon: 0.1 } }
    }
    Row {
        x: 3
        y: 3
        Repeater {
            model: seg.options
            Item {
                required property var modelData
                required property int index
                width: knob.width
                height: knob.height
                NLabel {
                    anchors.centerIn: parent
                    mono: seg.mono
                    text: modelData.label
                    color: index === seg.idx ? seg.bg : seg.fg
                    font.pixelSize: 10
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: seg.picked(modelData.key) }
            }
        }
    }
}
