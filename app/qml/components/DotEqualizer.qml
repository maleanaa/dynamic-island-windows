import QtQuick
import "Designs.js" as Designs

// Pegel als Punktsäulen (Nothing, 4 Säulen x 4 Punkte) oder als runde Balken (andere Designs)
Item {
    id: eq
    readonly property var ds: Designs.get(islandSettings.data.design)
    property bool active: false
    property color color: "white"
    property color topColor: "#D71921"
    property real dot: 2.6
    property int columns: 4
    property int rows: 4
    readonly property real step: dot * 1.55

    implicitWidth: columns * step - (step - dot)
    implicitHeight: rows * step - (step - dot)
    width: implicitWidth
    height: implicitHeight

    Row {
        spacing: eq.step - eq.dot
        Repeater {
            model: eq.columns
            Column {
                id: col
                required property int index
                property int level: 1
                spacing: eq.step - eq.dot
                Timer {
                    interval: 130 + col.index * 41
                    repeat: true
                    running: eq.active && eq.visible
                    onTriggered: col.level = 1 + Math.floor(Math.random() * eq.rows)
                }
                // Balken (alle Designs außer Nothing)
                Rectangle {
                    visible: !eq.ds.dots
                    width: eq.dot
                    height: eq.implicitHeight
                    color: "transparent"
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(eq.dot, parent.height * (eq.active ? col.level / eq.rows : 0.25))
                        radius: width / 2
                        color: eq.active && col.level === eq.rows ? eq.topColor : eq.color
                        Behavior on height { NumberAnimation { duration: 120 } }
                    }
                }
                Repeater {
                    model: eq.ds.dots ? eq.rows : 0
                    Rectangle {
                        required property int index
                        readonly property int fromBottom: eq.rows - index
                        readonly property bool on: eq.active ? fromBottom <= col.level : fromBottom === 1
                        width: eq.dot
                        height: eq.dot
                        radius: eq.dot / 2
                        color: on && fromBottom === col.level && eq.active ? eq.topColor : eq.color
                        opacity: on ? 1 : 0.15
                        Behavior on opacity { NumberAnimation { duration: 110 } }
                    }
                }
            }
        }
    }
}
