import QtQuick
import "Designs.js" as Designs

// Cover in drei Stilen: Punktraster (Nothing), abgerundetes Foto, Schallplatte.
// Das Punktraster gibt es nur im Nothing-Design, sonst wird daraus das Foto.
Item {
    id: nc
    readonly property var ds: Designs.get(islandSettings.data.design)
    readonly property string eff: (!ds.dots && mode === "dots") ? "square" : mode
    property url source: ""
    property string mode: "dots"     // dots | square | vinyl
    property bool spinning: false
    property real radius: 16
    property color fg: "white"
    property color bg: "#000000"
    property color accent: "#D71921"

    HalftoneCover {
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: nc.eff === "dots" ? 1 : 0
        scale: nc.eff === "dots" ? 1 : 0.85
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.55 } }
        source: nc.source
        dotColor: nc.fg
        background: nc.bg
        radius: nc.radius
        grid: nc.width > 60 ? 22 : 11
    }
    CoverArt {
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: nc.eff !== "dots" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        source: nc.source
        vinyl: nc.eff === "vinyl"
        spinning: nc.spinning
        radius: nc.radius
        accent: nc.accent
    }
}
