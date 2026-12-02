import QtQuick
import "Designs.js" as Designs

// Zahlen/Text in der Schrift des Designs (Clay: immer Text).
// Die historischen Spezial-Renderer (Punkt-Matrix, 7-Segment, Analog, Flip,
// Nixie, Glitch) wurden mit den anderen Designs entfernt.
// Alle alten Eigenschaften bleiben als no-op erhalten, damit Aufrufer unverändert funktionieren.
Item {
    id: dt
    property string text: ""
    property real dot: 3
    property real gap: Math.max(0.8, dot * 0.42)
    property color color: "white"
    property real offOpacity: 0
    property bool animate: true
    property var highlight: []
    property color highlightColor: "#D71921"
    property bool cursor: false

    readonly property var ds: Designs.get(islandSettings.data.design)
    // Schriftgröße passend zur Höhe der früheren Punkt-Matrix
    readonly property real fontPx: Math.max(8, Math.round(7 * (dot + gap) - gap))

    function pickFont(chain) {
        var list = Array.isArray(chain) ? chain : (chain ? [chain] : [])
        var have = Qt.fontFamilies()
        for (var i = 0; i < list.length; i++)
            if (have.indexOf(list[i]) >= 0) return list[i]
        return Qt.application.font.family
    }
    readonly property string fam: pickFont(ds.numFont.length ? ds.numFont : ds.font)

    implicitWidth: txt.implicitWidth
    implicitHeight: txt.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Text {
        id: txt
        anchors.verticalCenter: parent.verticalCenter
        text: dt.text
        color: dt.color
        font.pixelSize: dt.fontPx
        font.weight: dt.ds.numWeight
        font.family: dt.fam
        textFormat: Text.PlainText
    }
}
