import QtQuick
import "Designs.js" as Designs

// Fortschritt als Punktreihe (Nothing) oder als runde Leiste (andere Designs). Optional antippbar zum Spulen.
Item {
    id: bar
    readonly property var ds: Designs.get(islandSettings.data.design)
    property real value: 0          // 0..1
    property int count: 40
    property real dot: 3.2
    property color color: "white"
    property color offColor: "#2a2a2a"
    property color headColor: "#D71921"
    property bool seekable: false
    signal seek(real fraction)

    // Audio-Reaktion: level = System-Pegel (0..1), wave = wandernde Welle
    property real level: 0
    property bool wave: false
    property real phase: 0
    NumberAnimation on phase {
        running: bar.wave && bar.visible
        from: 0; to: 1; duration: 1500; loops: Animation.Infinite
    }
    // vertikale Auslenkung des i-ten Elements (Punkte); amp folgt dem Musikpegel
    function waveY(i, lit) {
        if (!bar.wave) return 0
        var a = Math.min(1, bar.level * 1.7) * bar.dot * 1.6
        return -Math.sin(bar.phase * Math.PI * 2 * 1.6 - i * 0.62) * a * (lit ? 1 : 0.55)
    }

    readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)
    implicitHeight: dot * 3
    height: implicitHeight

    // Leiste (alle Designs außer Nothing)
    Item {
        anchors.fill: parent
        visible: !bar.ds.dots
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Math.max(3, bar.dot)
            radius: height / 2
            color: bar.offColor
            Rectangle {
                visible: !bar.wave
                width: parent.width * Math.max(0, Math.min(1, bar.value))
                height: parent.height
                radius: height / 2
                color: bar.color
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
        // Wellen-Fortschritt: Spline in offColor, gespielter Teil in color, Kopf in headColor
        Canvas {
            id: waveCv
            anchors.fill: parent
            visible: bar.wave
            property real lv: bar.level
            property real ph: bar.phase
            property real v: bar.value
            onLvChanged: requestPaint()
            onPhChanged: requestPaint()
            onVChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            function css(c) {
                return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
                    + Math.round(c.b * 255) + "," + c.a + ")"
            }
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var w = width, h = height
                if (w < 4 || h < 4) return
                var cy = h / 2
                var val = Math.max(0, Math.min(1, bar.value))
                var amp = Math.min(1, bar.level * 1.9) * h * 0.42
                var n = Math.max(30, Math.floor(w / 5))
                function wy(x) {
                    return cy - Math.sin(bar.phase * Math.PI * 2 * 1.6 - (x / w) * Math.PI * 3.0) * amp
                }
                ctx.lineWidth = 1.8
                ctx.lineJoin = "round"
                ctx.strokeStyle = css(bar.offColor)
                ctx.beginPath()
                for (var i = 0; i <= n; i++) {
                    var x = i / n * w, y = wy(x)
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.stroke()
                var vx = val * w
                ctx.strokeStyle = css(bar.color)
                ctx.beginPath()
                var hit = false
                for (i = 0; i <= n; i++) {
                    x = i / n * w
                    if (x > vx) break
                    y = wy(x)
                    if (!hit) { ctx.moveTo(x, y); hit = true }
                    else ctx.lineTo(x, y)
                }
                if (hit) { ctx.lineTo(vx, wy(vx)); ctx.stroke() }
                ctx.fillStyle = css(bar.headColor)
                ctx.beginPath()
                ctx.arc(vx, wy(vx), Math.max(2.5, bar.dot * 0.9), 0, Math.PI * 2)
                ctx.fill()
            }
        }
        Rectangle {
            visible: bar.value > 0.001 && !bar.wave
            width: Math.max(3, bar.dot) * 2.4
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width * Math.max(0, Math.min(1, bar.value)) - width / 2
            color: bar.headColor
            scale: seekHover.hovered ? 1.25 : 1
            Behavior on x { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 160 } }
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.ds.dots
        spacing: (bar.width - bar.count * bar.dot) / Math.max(1, bar.count - 1)
        Repeater {
            model: bar.ds.dots ? bar.count : 0
            Rectangle {
                required property int index
                readonly property bool on: index < bar.lit
                readonly property bool head: index === bar.lit - 1
                width: bar.dot
                height: bar.dot
                radius: bar.dot / 2
                y: bar.waveY(index, on)
                color: head ? bar.headColor : (on ? bar.color : bar.offColor)
                scale: head ? 1.5 : (seekHover.hovered && on ? 1.15 : 1)
                Behavior on color { ColorAnimation { duration: 180 } }
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }
    }
    HoverHandler { id: seekHover; enabled: bar.seekable; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        enabled: bar.seekable
        onTapped: (p) => bar.seek(Math.max(0, Math.min(1, p.position.x / bar.width)))
    }
}
