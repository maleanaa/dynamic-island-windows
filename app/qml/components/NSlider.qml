import QtQuick

// Regler als Punktreihe (Nothing-Stil), ziehbar
Item {
    id: s
    property string label: ""
    property string mono: "Consolas"
    property real from: 0
    property real to: 1
    property real value: 0.5
    property real step: 0.01
    property string valueText: Math.round(value * 100) + "%"
    property color fg: "white"
    property color dim: "#262626"
    property color accent: "#D71921"
    signal moved(real v)

    height: 44
    readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))

    NLabel { anchors.verticalCenter: parent.verticalCenter; mono: s.mono; text: s.label; color: s.fg; font.pixelSize: 10 }
    DotText {
        id: val
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: s.valueText
        dot: 1.8
        color: s.fg
        animate: false
    }
    DotBar {
        id: bar
        anchors.right: val.left
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 130 - val.width
        count: Math.max(10, Math.floor(width / 9))
        dot: 3.4
        value: s.frac
        color: s.fg
        offColor: s.dim
        headColor: s.accent
    }
    MouseArea {
        anchors.fill: bar
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function setFrom(mx) {
            var f = Math.max(0, Math.min(1, (mx - 8) / bar.width))
            var v = s.from + f * (s.to - s.from)
            v = Math.round(v / s.step) * s.step
            s.moved(Math.round(v * 1000) / 1000)
        }
        onPressed: (m) => setFrom(m.x)
        onPositionChanged: (m) => { if (pressed) setFrom(m.x) }
    }
}
