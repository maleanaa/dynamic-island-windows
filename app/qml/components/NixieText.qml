import QtQuick
import QtQuick.Effects

// Glimmröhren-Ziffern (Design "Nixie"): orange glühende Ziffer, dahinter schwach die übrigen
// Kathoden ("8"), jede Ziffer in einer dunklen Glasröhre.
Item {
    id: nx
    property string text: ""
    property real pixelSize: 15
    property color glow: "#ff8a2a"
    property string family: ""
    readonly property real tw: Math.round(pixelSize * 0.82)
    readonly property real th: Math.round(pixelSize * 1.45)
    implicitWidth: row.implicitWidth
    implicitHeight: th
    width: implicitWidth
    height: implicitHeight

    Row {
        id: row
        spacing: 2
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#ff5a00"
            shadowOpacity: 0.85
            shadowBlur: 0.55
            shadowVerticalOffset: 0
        }
        Repeater {
            model: nx.text.length
            delegate: Item {
                id: tube
                required property int index
                readonly property string c: nx.text.charAt(index)
                readonly property bool sep: c === ":" || c === " " || c === "."
                width: sep ? nx.pixelSize * 0.34 : nx.tw
                height: nx.th
                Rectangle {
                    visible: !tube.sep
                    anchors.fill: parent
                    radius: width / 2.4
                    color: Qt.rgba(0.35, 0.16, 0.04, 0.22)
                    border.width: 1
                    border.color: Qt.rgba(1, 0.6, 0.3, 0.18)
                }
                Text {
                    visible: !tube.sep
                    anchors.centerIn: parent
                    text: "8"
                    color: Qt.rgba(nx.glow.r, nx.glow.g, nx.glow.b, 0.10)
                    font.pixelSize: nx.pixelSize * 1.05
                    font.family: nx.family !== "" ? nx.family : Qt.application.font.family
                }
                Text {
                    anchors.centerIn: parent
                    text: tube.c
                    color: nx.glow
                    font.pixelSize: nx.pixelSize * 1.05
                    font.family: nx.family !== "" ? nx.family : Qt.application.font.family
                }
            }
        }
    }
}
