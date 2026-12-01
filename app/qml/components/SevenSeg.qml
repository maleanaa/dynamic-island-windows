import QtQuick

// 7-Segment-Anzeige wie auf einem Taschenrechner-LCD (Design "LCD").
// Ziffern, Doppelpunkt, Punkt, Minus, Grad und Leerzeichen. Nicht leuchtende Segmente bleiben
// schwach sichtbar ("Geister-Segmente"), Segmente schalten mit kurzer LCD-Trägheit um.
Item {
    id: seg
    property string text: ""
    property real digitH: 18
    property color color: "#18210f"
    property real ghost: 0.10
    readonly property real dw: Math.round(digitH * 0.54)
    readonly property real th: Math.max(1.6, digitH * 0.12)
    readonly property real gapX: Math.max(2, digitH * 0.16)
    readonly property var map: ({ "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
                                  "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg",
                                  "-": "g", " ": "", "°": "abgf" })
    // true, wenn alle Zeichen darstellbar sind (sonst nimmt NumText normale Schrift)
    function supports(t) {
        for (var i = 0; i < t.length; i++) {
            var c = t.charAt(i)
            if (c !== ":" && c !== "." && map[c] === undefined) return false
        }
        return true
    }
    function cw(c) { return (c === ":" || c === ".") ? th * 1.6 : (c === "°" ? dw * 0.62 : dw) }

    implicitWidth: {
        var w = 0
        for (var i = 0; i < text.length; i++) w += cw(text.charAt(i))
        return w + Math.max(0, text.length - 1) * gapX + digitH * 0.1
    }
    implicitHeight: digitH
    width: implicitWidth
    height: implicitHeight

    Row {
        spacing: seg.gapX
        // leichte Schräglage wie bei echten LCD-Ziffern
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, -0.07, 0, 0.07 * seg.digitH, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
        }
        Repeater {
            model: seg.text.length
            delegate: Item {
                id: ch
                required property int index
                readonly property string c: seg.text.charAt(index)
                readonly property string on: seg.map[c] !== undefined ? seg.map[c] : ""
                readonly property bool punct: c === ":" || c === "."
                readonly property real w: seg.cw(c)
                width: w
                height: seg.digitH
                readonly property real h: c === "°" ? seg.digitH * 0.56 : seg.digitH

                // Doppelpunkt / Punkt
                Rectangle {
                    visible: ch.punct && ch.c === ":"
                    x: (ch.w - width) / 2; y: seg.digitH * 0.26
                    width: seg.th * 1.2; height: width; radius: width / 2; color: seg.color
                }
                Rectangle {
                    visible: ch.punct
                    x: (ch.w - width) / 2; y: seg.digitH * (ch.c === ":" ? 0.64 : 0.86)
                    width: seg.th * 1.2; height: width; radius: width / 2; color: seg.color
                }
                // Segmente a–g
                Repeater {
                    model: ch.punct ? 0 : 7
                    Rectangle {
                        required property int index
                        readonly property string id7: "abcdefg".charAt(index)
                        readonly property bool horiz: id7 === "a" || id7 === "d" || id7 === "g"
                        readonly property real cw2: ch.w
                        readonly property real t: seg.th
                        x: horiz ? t * 0.65 : ((id7 === "b" || id7 === "c") ? cw2 - t : 0)
                        y: id7 === "a" ? 0 : id7 === "d" ? ch.h - t : id7 === "g" ? ch.h / 2 - t / 2
                           : (id7 === "b" || id7 === "f") ? t * 0.65 : ch.h / 2 + t * 0.35
                        width: horiz ? cw2 - t * 1.3 : t
                        height: horiz ? t : ch.h / 2 - t
                        radius: t / 2
                        color: seg.color
                        opacity: ch.on.indexOf(id7) >= 0 ? 1 : seg.ghost
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                }
            }
        }
    }
}
