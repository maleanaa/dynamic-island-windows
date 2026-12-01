import QtQuick

// Eine Seite im Tab-Karussell (Slide + Scale + Fade je nach Abstand)
Item {
    id: slot
    property int index: 0
    property real pos: 0
    readonly property real d: index - pos
    readonly property real ad: Math.min(1, Math.abs(d))

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    x: d * width * 0.9
    opacity: 1 - ad
    scale: 1 - ad * 0.12
    visible: Math.abs(d) < 0.999
}
