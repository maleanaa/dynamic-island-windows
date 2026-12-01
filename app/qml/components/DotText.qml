import QtQuick
import "Designs.js" as Designs

// Zahlen/Text im Stil des Designs: Punkt-Matrix (Nothing), 7-Segment (LCD), Zeiger-Uhr (Braun,
// nur Uhrzeiten) oder die Schrift des Designs. Gleiche Eigenschaften wie DotMatrix, damit alle
// Stellen ohne Änderung funktionieren. "cursor: true" markiert Uhrzeiten.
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
    // Schriftgröße passend zur Höhe der Punkt-Matrix
    readonly property real fontPx: Math.max(8, Math.round(7 * (dot + gap) - gap))
    readonly property var hm: {
        var m = String(text).match(/^(\d{1,2}):(\d{2})/)
        return m ? [parseInt(m[1]), parseInt(m[2])] : null
    }
    readonly property string mode: ds.dots ? "dots"
        : (ds.clockStyle === "seg7" && seg.supports(text)) ? "seg7"
        : (ds.clockStyle === "analog" && cursor && hm !== null) ? "analog"
        : (ds.clockStyle === "flip" && /^[0-9: ]+$/.test(text)) ? "flip"
        : (ds.clockStyle === "nixie" && /^[0-9:°. %-]+$/.test(text)) ? "nixie"
        : ds.clockStyle === "glitch" ? "glitch" : "text"
    // Sekunden für den Zeiger: die Uhr-Stellen setzen "highlight" jede Sekunde neu
    readonly property int secs: mode === "analog" && highlight ? new Date().getSeconds() : -1

    function pickFont(chain) {
        var list = Array.isArray(chain) ? chain : (chain ? [chain] : [])
        var have = Qt.fontFamilies()
        for (var i = 0; i < list.length; i++)
            if (have.indexOf(list[i]) >= 0) return list[i]
        return Qt.application.font.family
    }
    readonly property string fam: pickFont(ds.numFont.length ? ds.numFont : ds.font)

    readonly property real coreW: mode === "dots" ? matrix.implicitWidth : mode === "seg7" ? seg.implicitWidth
        : mode === "analog" ? clock.size : mode === "flip" ? flipT.implicitWidth : mode === "nixie" ? nixT.implicitWidth
        : mode === "glitch" ? glT.implicitWidth : txt.implicitWidth
    implicitWidth: coreW + (mode === "text" && ds.cursor && cursor ? fontPx * 0.55 + 3 : 0)
    implicitHeight: mode === "dots" ? matrix.implicitHeight : mode === "seg7" ? seg.implicitHeight
        : mode === "analog" ? clock.size : mode === "flip" ? flipT.implicitHeight : mode === "nixie" ? nixT.implicitHeight
        : mode === "glitch" ? glT.implicitHeight : txt.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Item {
        id: fx
        anchors.fill: parent

        DotMatrix {
            id: matrix
            visible: dt.mode === "dots"
            text: dt.mode === "dots" ? dt.text : ""
            dot: dt.dot
            gap: dt.gap
            color: dt.color
            offOpacity: dt.offOpacity
            animate: dt.animate
            highlight: dt.highlight
            highlightColor: dt.highlightColor
        }
        SevenSeg {
            id: seg
            visible: dt.mode === "seg7"
            anchors.verticalCenter: parent.verticalCenter
            text: dt.mode === "seg7" ? dt.text : ""
            digitH: Math.round(dt.fontPx * 0.92)
            color: dt.color
        }
        AnalogClock {
            id: clock
            visible: dt.mode === "analog"
            anchors.verticalCenter: parent.verticalCenter
            size: Math.round(dt.fontPx * 1.25)
            hours: dt.hm ? dt.hm[0] : 0
            minutes: dt.hm ? dt.hm[1] : 0
            seconds: dt.secs
            color: dt.color
            accent: dt.highlightColor
        }
        FlipText {
            id: flipT
            visible: dt.mode === "flip"
            anchors.verticalCenter: parent.verticalCenter
            text: dt.mode === "flip" ? dt.text : ""
            pixelSize: Math.round(dt.fontPx * 0.8)
            color: dt.color
            weight: dt.ds.numWeight
            family: dt.fam
        }
        NixieText {
            id: nixT
            visible: dt.mode === "nixie"
            anchors.verticalCenter: parent.verticalCenter
            text: dt.mode === "nixie" ? dt.text : ""
            pixelSize: Math.round(dt.fontPx * 0.8)
            glow: dt.ds.accent !== "" && dt.ds.accent !== "dynamic" ? dt.ds.accent : dt.highlightColor
            family: dt.fam
        }
        GlitchText {
            id: glT
            visible: dt.mode === "glitch"
            anchors.verticalCenter: parent.verticalCenter
            text: dt.mode === "glitch" ? dt.text : ""
            pixelSize: dt.fontPx
            color: dt.color
            weight: dt.ds.numWeight
            family: dt.fam
        }
        Text {
            id: txt
            visible: dt.mode === "text"
            anchors.verticalCenter: parent.verticalCenter
            text: dt.text
            color: dt.color
            font.pixelSize: dt.fontPx
            font.weight: dt.ds.numWeight
            font.family: dt.fam
            textFormat: Text.PlainText
        }
        Rectangle {
            visible: dt.mode === "text" && dt.ds.cursor && dt.cursor
            x: txt.implicitWidth + 3
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(4, dt.fontPx * 0.52)
            height: dt.fontPx * 0.9
            color: dt.color
            opacity: dt.highlight.length > 0 ? 0.95 : 0.12
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        // Neon: Uhr flackert ab und zu wie eine Leuchtröhre
        Timer {
            running: dt.ds.flicker && dt.cursor && dt.visible
            repeat: true
            interval: 4200 + Math.floor(Math.random() * 5000)
            onTriggered: { interval = 4200 + Math.floor(Math.random() * 5000); flick.restart() }
        }
        SequentialAnimation {
            id: flick
            NumberAnimation { target: fx; property: "opacity"; to: 0.25; duration: 40 }
            NumberAnimation { target: fx; property: "opacity"; to: 1; duration: 60 }
            PauseAnimation { duration: 70 }
            NumberAnimation { target: fx; property: "opacity"; to: 0.5; duration: 40 }
            NumberAnimation { target: fx; property: "opacity"; to: 1; duration: 120 }
        }
    }
}
