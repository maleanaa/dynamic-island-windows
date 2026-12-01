import QtQuick

// Fallblatt-Anzeige (Design "Fallblatt"): jede Ziffer auf eigener Klappe; ändert sie sich,
// klappt die obere Hälfte mit der alten Ziffer nach unten weg.
Item {
    id: ft
    property string text: ""
    property real pixelSize: 15
    property color color: "white"
    property color card: "#262626"
    property string family: ""
    property int weight: Font.Bold
    readonly property real cw: Math.round(pixelSize * 0.86)
    readonly property real ch: Math.round(pixelSize * 1.42)
    implicitWidth: row.implicitWidth
    implicitHeight: ch
    width: implicitWidth
    height: implicitHeight

    Row {
        id: row
        spacing: 2
        Repeater {
            model: ft.text.length
            delegate: Item {
                id: cell
                required property int index
                readonly property string c: ft.text.charAt(index)
                readonly property bool sep: c === ":" || c === " " || c === "."
                property string prev: ""
                Component.onCompleted: prev = c
                width: sep ? ft.pixelSize * 0.38 : ft.cw
                height: ft.ch
                onCChanged: { flapTxt.text = prev; flap.angle = 0; flipAnim.restart(); prev = c }

                Text {
                    visible: cell.sep
                    anchors.centerIn: parent
                    text: cell.c
                    color: ft.color
                    font.pixelSize: ft.pixelSize
                    font.weight: ft.weight
                    font.family: ft.family !== "" ? ft.family : Qt.application.font.family
                }
                Rectangle {
                    visible: !cell.sep
                    anchors.fill: parent
                    radius: 3
                    color: ft.card
                    Text {
                        anchors.centerIn: parent
                        text: cell.c
                        color: ft.color
                        font.pixelSize: ft.pixelSize
                        font.weight: ft.weight
                        font.family: ft.family !== "" ? ft.family : Qt.application.font.family
                    }
                    // Trennfuge der Klappe
                    Rectangle { y: parent.height / 2 - 0.5; width: parent.width; height: 1; color: Qt.rgba(0, 0, 0, 0.55) }
                }
                // obere Klappe mit der alten Ziffer, klappt nach unten weg
                Item {
                    id: flap
                    visible: !cell.sep && angle < 89
                    property real angle: 90
                    width: parent.width
                    height: parent.height / 2
                    clip: true
                    transform: Rotation { origin.x: flap.width / 2; origin.y: flap.height; axis { x: 1; y: 0; z: 0 } angle: -flap.angle }
                    Rectangle {
                        width: parent.width
                        height: ft.ch
                        radius: 3
                        color: Qt.lighter(ft.card, 1.15)
                        Text {
                            id: flapTxt
                            anchors.centerIn: parent
                            color: ft.color
                            font.pixelSize: ft.pixelSize
                            font.weight: ft.weight
                            font.family: ft.family !== "" ? ft.family : Qt.application.font.family
                        }
                    }
                }
                NumberAnimation { id: flipAnim; target: flap; property: "angle"; from: 0; to: 90; duration: 300; easing.type: Easing.InQuad }
            }
        }
    }
}
