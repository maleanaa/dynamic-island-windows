import QtQuick

// Schalter im Nothing-Stil: Umriss + Punkt, an = rot gefüllt
Item {
    id: t
    property bool checked: false
    property color fg: "white"
    property color line: "#2a2a2a"
    property color accent: "#D71921"
    signal toggled(bool value)
    width: 50
    height: 28

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: t.checked ? t.accent : "transparent"
        border.width: 1
        border.color: t.checked ? t.accent : t.line
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    Rectangle {
        width: tap.pressed ? 24 : 18
        height: 18
        radius: 9
        y: 5
        x: t.checked ? t.width - width - 5 : 5
        color: t.checked ? "white" : t.fg
        Behavior on x { SpringAnimation { spring: 5; damping: 0.55 } }
        Behavior on width { NumberAnimation { duration: 140 } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: t.toggled(!t.checked) }
}
