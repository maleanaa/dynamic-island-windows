import QtQuick
import "Designs.js" as Designs

// Einstellungs-Abschnitt: Akzent-Punkt + Monospace-Titel, feine Umrandung, dezente Fläche
Rectangle {
    id: card
    property string title: ""
    property string mono: "Consolas"
    property color fg: "white"
    property color line: "#222222"
    property color accent: "#D71921"
    property int order: 0
    property bool run: false
    property real ty: 0
    default property alias content: col.data

    width: parent ? parent.width : 400
    height: col.implicitHeight + 58
    radius: 20
    // Fläche passend zum Thema: dunkles Theme -> leichter Schleier, helles -> fast weiß
    color: Designs.lum(card.fg) > 0.4 ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.72)
    border.width: 1
    border.color: card.line
    transform: Translate { y: card.ty }

    onRunChanged: if (run) appear.restart()
    SequentialAnimation {
        id: appear
        PropertyAction { target: card; property: "opacity"; value: 0 }
        PropertyAction { target: card; property: "ty"; value: 18 }
        PauseAnimation { duration: 55 * card.order }
        ParallelAnimation {
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 300 }
            NumberAnimation { target: card; property: "ty"; to: 0; duration: 560; easing.type: Easing.OutCubic }
        }
    }

    Row {
        x: 20
        y: 18
        spacing: 8
        Rectangle { width: 6; height: 6; radius: 3; color: card.accent; anchors.verticalCenter: parent.verticalCenter }
        NLabel { mono: card.mono; text: card.title; color: card.fg; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
    }
    Column {
        id: col
        x: 20
        y: 42
        width: parent.width - 40
        spacing: 12
    }
}
