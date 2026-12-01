import QtQuick
import "Designs.js" as Designs
import "Icons.js" as Icons

// Icon im Stil des Designs: 9x9-Punkt-Glyphe (Nothing) oder Vektor-Icon (alle anderen Designs).
// Gleiche Eigenschaften wie DotGlyph, damit alle Stellen ohne Änderung funktionieren.
Item {
    id: di
    property string name: "close"
    property color color: "white"
    property real size: 18
    property real offOpacity: 0
    property bool animate: true

    readonly property var ds: Designs.get(islandSettings.data.design)
    readonly property bool dots: ds.dots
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

    DotGlyph {
        visible: di.dots
        name: di.dots ? di.name : "close"
        color: di.color
        size: di.size
        offOpacity: di.offOpacity
        animate: di.animate
    }
    Icon {
        visible: !di.dots && di.name !== "untis"
        anchors.fill: parent
        path: di.map[di.name] || ""
        color: di.color
        filled: di.solid
        stroke: di.size < 15 ? 2.2 : 1.9
    }
    Image {
        visible: !di.dots && di.name === "untis"
        anchors.fill: parent
        source: "untis.png"
        sourceSize: Qt.size(44, 44)
        smooth: true
        mipmap: true
    }
}
