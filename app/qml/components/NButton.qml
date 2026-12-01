import QtQuick

// Pillen-Schaltfläche im Nothing-Stil: "solid" (weiß/schwarz gefüllt), "outline" oder "danger" (rot)
Rectangle {
    id: b
    property string text: ""
    property string kind: "outline"
    property string mono: "Consolas"
    property color fg: "white"
    property color bg: "black"
    property color line: "#222222"
    property color accent: "#D71921"
    property bool enabledState: true
    signal clicked()

    readonly property color tone: kind === "danger" ? accent : fg
    width: lbl.implicitWidth + 30
    height: 36
    radius: 18
    opacity: enabledState ? 1 : 0.4
    color: kind === "solid" ? (tap.pressed ? Qt.darker(fg, 1.3) : fg)
                            : (tap.pressed && enabledState ? tone : "transparent")
    border.width: 1
    border.color: kind === "solid" ? fg : (hover.hovered && enabledState ? tone : (kind === "danger" ? accent : line))
    scale: tap.pressed && enabledState ? 0.95 : 1
    Behavior on scale { SpringAnimation { spring: 6; damping: 0.55 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }
    Behavior on opacity { NumberAnimation { duration: 200 } }

    NLabel {
        id: lbl
        anchors.centerIn: parent
        mono: b.mono
        text: b.text
        color: b.kind === "solid" ? b.bg : (tap.pressed && b.enabledState ? (b.kind === "danger" ? "white" : b.bg) : b.tone)
    }
    HoverHandler { id: hover; cursorShape: b.enabledState ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler { id: tap; onTapped: if (b.enabledState) b.clicked() }
}
