import QtQuick

// Runder Button mit Punkt-Icon (Nothing-Stil): Hover-Ring, Press-Squish
Item {
    id: b
    property string icon: "play"
    property real size: 20
    property color color: "white"
    property color ring: color
    signal clicked()

    width: size + 22
    height: width

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: b.ring
        opacity: tap.pressed ? 0.6 : hover.hovered ? 0.35 : 0
        scale: hover.hovered ? 1 : 0.8
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.55 } }
    }
    DotIcon {
        anchors.centerIn: parent
        name: b.icon
        size: b.size
        color: b.color
        scale: tap.pressed ? 0.82 : 1
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.55 } }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }
}
