import QtQuick
import "DotIcons.js" as D

// 9x9-Punkt-Icon (reine Punkt-Darstellung; DotIcon wählt je nach Design).
// Beim Wechsel des Icons morphen die Punkte (z.B. Play <-> Pause).
Item {
    id: di
    property string name: "close"
    property color color: "white"
    property real size: 18
    property real offOpacity: 0
    property bool animate: true
    readonly property var bmp: D.bitmap(name)
    readonly property real step: size / 9
    readonly property real dot: step * 0.78

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Grid {
        columns: 9
        spacing: di.step - di.dot
        Repeater {
            model: 81
            Rectangle {
                required property int index
                readonly property bool on: (di.bmp[Math.floor(index / 9)] || "").charAt(index % 9) === "#"
                width: di.dot
                height: di.dot
                radius: di.dot / 2
                color: di.color
                opacity: on ? 1 : di.offOpacity
                scale: on ? 1 : 0.4
                Behavior on opacity {
                    enabled: di.animate
                    SequentialAnimation {
                        PauseAnimation { duration: (index * 37) % 120 }
                        NumberAnimation { duration: 140 }
                    }
                }
                Behavior on scale { enabled: di.animate; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 250 } }
            }
        }
    }
}
