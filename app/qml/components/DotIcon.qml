import QtQuick
import "Designs.js" as Designs
import "Icons.js" as Icons

// Icon im Clay-Stil: Vektor-Icon (Punkt-Glyphen wurden mit den anderen Designs entfernt).
// Gleiche Eigenschaften wie bisher, damit alle Stellen ohne Änderung funktionieren.
Item {
    id: di
    property string name: "close"
    property color color: "white"
    property real size: 18
    property real offOpacity: 0
    property bool animate: true

    readonly property var ds: Designs.get(islandSettings.data.design)
    // Punkt-Glyphe -> Vektor-Pfad (gefüllt: Play/Pause/Skip/Blitz)
    readonly property var map: ({
        "sun": Icons.sun, "moon": Icons.moon, "cloud": Icons.cloud, "partly": Icons.cloudSun, "partlyN": Icons.cloudMoon,
        "rain": Icons.rain, "drizzle": Icons.drizzle, "snow": Icons.snow, "thunder": Icons.thunder, "fog": Icons.fog,
        "music": Icons.music, "bell": Icons.bell, "system": Icons.monitor, "clip": Icons.clipboard, "phone": Icons.phone,
        "play": Icons.play, "pause": Icons.pause, "next": Icons.next, "prev": Icons.prev, "heart": Icons.heart,
        "close": Icons.close, "check": Icons.check, "drop": Icons.drop, "wind": Icons.wind, "temp": Icons.thermo,
        "ring": Icons.ring, "image": Icons.image, "text": Icons.textLines, "bolt": Icons.bolt, "power": Icons.power,
        "timer": Icons.timer
    })
    readonly property bool solid: name === "play" || name === "pause" || name === "next" || name === "prev" || name === "bolt"

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Icon {
        visible: di.name !== "untis"
        anchors.fill: parent
        path: di.map[di.name] || ""
        color: di.color
        filled: di.solid
        stroke: di.size < 15 ? 2.2 : 1.9
    }
    Image {
        visible: di.name === "untis"
        anchors.fill: parent
        source: "untis.png"
        sourceSize: Qt.size(44, 44)
        smooth: true
        mipmap: true
    }
}
