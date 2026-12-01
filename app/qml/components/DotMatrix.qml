import QtQuick
import "DotFont.js" as F

// Punktmatrix-Text (5x7) im Stil von Nothing OS (reine Punkt-Darstellung; DotText wählt je nach Design).
// Bei Änderungen "rieseln" die Punkte um.
Item {
    id: dt
    property string text: ""
    property real dot: 3
    property real gap: Math.max(0.8, dot * 0.42)
    property color color: "white"
    property real offOpacity: 0          // >0: ausgeschaltete Punkte schwach sichtbar (LED-Optik)
    property bool animate: true
    property var highlight: []           // Zeichen-Indizes in Akzentfarbe (z.B. Doppelpunkt)
    property color highlightColor: "#D71921"

    readonly property var cols: F.layout(text)
    readonly property real step: dot + gap

    implicitWidth: {
        var w = 0
        for (var i = 0; i < cols.length; i++) w += cols[i].w * step
        return Math.max(0, w + Math.max(0, cols.length - 1) * step - gap)
    }
    implicitHeight: 7 * step - gap
    width: implicitWidth
    height: implicitHeight

    Row {
        spacing: dt.step
        Repeater {
            model: dt.cols.length
            delegate: Grid {
                id: chr
                required property int index
                readonly property var g: dt.cols[index] || { "w": 1, "rows": [".", ".", ".", ".", ".", ".", "."] }
                readonly property bool hi: dt.highlight.indexOf(index) >= 0
                columns: g.w
                spacing: dt.gap
                Repeater {
                    model: chr.g.w * 7
                    Rectangle {
                        required property int index
                        readonly property bool on: {
                            var row = chr.g.rows[Math.floor(index / chr.g.w)] || ""
                            return row.charAt(index % chr.g.w) === "#"
                        }
                        width: dt.dot
                        height: dt.dot
                        radius: dt.dot / 2
                        color: chr.hi ? dt.highlightColor : dt.color
                        opacity: on ? 1 : dt.offOpacity
                        Behavior on opacity {
                            enabled: dt.animate
                            SequentialAnimation {
                                PauseAnimation { duration: ((index * 53 + chr.index * 31) % 170) }
                                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
                            }
                        }
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                }
            }
        }
    }
}
