import QtQuick

// Uhr und Zahlen im Stil des Designs:
//   text    normale Schrift (Familie/Stärke aus dem Design)
//   dots    Punkt-Matrix (Nothing)
//   seg7    7-Segment-LCD (LCD) – nur Ziffern und Satzzeichen, sonst Schrift
//   analog  Zeiger-Uhr (Braun) – nur für Uhrzeiten, sonst Schrift
//   flip    Fallblatt-Klappen (nur Ziffern/Doppelpunkt)
//   nixie   Glimmröhren (nur Ziffern/Satzzeichen)
//   glitch  Text mit RGB-Glitch (Cyberpunk)
// Dazu optional: blinkender Block-Cursor, Neon-Flackern.
Item {
    id: nt
    property string text: ""
    property color color: "white"
    property real pixelSize: 15
    property int weight: Font.Bold
    property string family: ""                  // "" = Systemschrift
    property bool dots: false
    property string style: "text"
    property real dot: Math.max(1.4, pixelSize / 7.4)
    property bool cursor: false
    property bool tick: false                   // Sekundentakt von außen: Doppelpunkt/Cursor blinken
    property color accentColor: "#D71921"
    property bool animate: true
    property int seconds: -1                    // analog: Sekundenzeiger
    property bool flicker: false                // Neon: flackert ab und zu

    readonly property var hm: {
        var m = String(text).match(/^(\d{1,2}):(\d{2})/)
        return m ? [parseInt(m[1]), parseInt(m[2])] : null
    }
    readonly property string mode: (dots || style === "dots") ? "dots"
        : (style === "seg7" && seg.supports(text)) ? "seg7"
        : (style === "analog" && hm !== null) ? "analog"
        : (style === "flip" && /^[0-9: ]+$/.test(text)) ? "flip"
        : (style === "nixie" && /^[0-9:°. -]+$/.test(text)) ? "nixie"
        : style === "glitch" ? "glitch" : "text"

    readonly property real coreW: mode === "dots" ? matrix.implicitWidth : mode === "seg7" ? seg.implicitWidth
        : mode === "analog" ? clock.size : mode === "flip" ? flipT.implicitWidth : mode === "nixie" ? nixT.implicitWidth
        : mode === "glitch" ? glT.implicitWidth : txt.implicitWidth
    implicitWidth: coreW + (cursor ? cur.width + 3 : 0)
    implicitHeight: mode === "dots" ? matrix.implicitHeight : mode === "seg7" ? seg.implicitHeight
        : mode === "analog" ? clock.size : mode === "flip" ? flipT.implicitHeight : mode === "nixie" ? nixT.implicitHeight
        : mode === "glitch" ? glT.implicitHeight : txt.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Item {
        id: fx
        anchors.fill: parent

        Text {
            id: txt
            visible: nt.mode === "text"
            anchors.verticalCenter: parent.verticalCenter
            text: nt.text
            color: nt.color
            font.pixelSize: nt.pixelSize
            font.weight: nt.weight
            font.family: nt.family !== "" ? nt.family : Qt.application.font.family
        }
        DotMatrix {
            id: matrix
            visible: nt.mode === "dots"
            anchors.verticalCenter: parent.verticalCenter
            text: nt.mode === "dots" ? nt.text : ""
            dot: nt.dot
            color: nt.color
            animate: nt.animate
            highlight: nt.tick ? [2] : []
            highlightColor: nt.accentColor
        }
        SevenSeg {
            id: seg
            visible: nt.mode === "seg7"
            anchors.verticalCenter: parent.verticalCenter
            text: nt.mode === "seg7" ? nt.text : ""
            digitH: Math.round(nt.pixelSize * 1.12)
            color: nt.color
        }
        AnalogClock {
            id: clock
            visible: nt.mode === "analog"
            anchors.verticalCenter: parent.verticalCenter
            size: Math.round(nt.pixelSize * 1.75)
            hours: nt.hm ? nt.hm[0] : 0
            minutes: nt.hm ? nt.hm[1] : 0
            seconds: nt.seconds
            color: nt.color
            accent: nt.accentColor
        }
        FlipText {
            id: flipT
            visible: nt.mode === "flip"
            anchors.verticalCenter: parent.verticalCenter
            text: nt.mode === "flip" ? nt.text : ""
            pixelSize: nt.pixelSize
            color: nt.color
            weight: nt.weight
            family: nt.family
        }
        NixieText {
            id: nixT
            visible: nt.mode === "nixie"
            anchors.verticalCenter: parent.verticalCenter
            text: nt.mode === "nixie" ? nt.text : ""
            pixelSize: nt.pixelSize
            glow: nt.accentColor
            family: nt.family
        }
        GlitchText {
            id: glT
            visible: nt.mode === "glitch"
            anchors.verticalCenter: parent.verticalCenter
            text: nt.mode === "glitch" ? nt.text : ""
            pixelSize: nt.pixelSize
            color: nt.color
            weight: nt.weight
            family: nt.family
        }
        Rectangle {
            id: cur
            visible: nt.cursor
            x: nt.coreW + 3
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(4, Math.round(nt.pixelSize * 0.52))
            height: Math.round(nt.pixelSize * 0.95)
            color: nt.color
            opacity: nt.tick ? 0.95 : 0.12
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        // Neon: Leuchtröhre flackert alle paar Sekunden kurz
        Timer {
            running: nt.flicker && nt.visible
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
