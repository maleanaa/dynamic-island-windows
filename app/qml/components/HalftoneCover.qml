import QtQuick

// Album-Cover als Punktraster (Halftone) – typisch Nothing.
// Hell = großer Punkt. Beim Titelwechsel wachsen die Punkte von der Mitte nach außen.
Item {
    id: hc
    property url source: ""
    property color dotColor: "white"
    property color background: "#000000"
    property real radius: 18
    property int grid: 22
    property real progress: 1

    Rectangle {
        anchors.fill: parent
        radius: hc.radius
        color: hc.background
        border.width: 1
        border.color: Qt.rgba(hc.dotColor.r, hc.dotColor.g, hc.dotColor.b, 0.12)
    }

    Canvas {
        id: cv
        anchors.fill: parent
        anchors.margins: hc.width * 0.06
        property string src: hc.source.toString()
        property var lum: []

        onSrcChanged: {
            if (src === "") { lum = []; requestPaint(); return }
            if (isImageLoaded(src)) sample()
            else loadImage(src)
        }
        onImageLoaded: if (src !== "" && isImageLoaded(src)) sample()
        onWidthChanged: requestPaint()

        // Helligkeit pro Rasterzelle auslesen
        function sample() {
            var ctx = getContext("2d")
            var n = hc.grid
            ctx.clearRect(0, 0, width, height)
            ctx.drawImage(src, 0, 0, n, n)
            var d = ctx.getImageData(0, 0, n, n).data
            var out = []
            for (var i = 0; i < n * n; i++) {
                var r = d[i * 4], g = d[i * 4 + 1], b = d[i * 4 + 2]
                out.push((0.2126 * r + 0.7152 * g + 0.0722 * b) / 255)
            }
            lum = out
            reveal.restart()
        }

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var n = hc.grid
            var cell = width / n
            ctx.fillStyle = hc.dotColor
            var c = (n - 1) / 2
            var maxDist = Math.sqrt(2) * c
            for (var y = 0; y < n; y++) {
                for (var x = 0; x < n; x++) {
                    var l = lum.length ? lum[y * n + x] : 0.12
                    // Reveal: von der Mitte nach außen
                    var dist = Math.sqrt((x - c) * (x - c) + (y - c) * (y - c)) / maxDist
                    var t = Math.max(0, Math.min(1, (hc.progress * 1.4 - dist * 0.4) / 1.0))
                    var rr = cell * 0.5 * Math.max(0.12, Math.pow(l, 0.85)) * t
                    if (rr < 0.35) continue
                    ctx.beginPath()
                    ctx.arc(x * cell + cell / 2, y * cell + cell / 2, rr, 0, Math.PI * 2)
                    ctx.fill()
                }
            }
        }
    }

    NumberAnimation {
        id: reveal
        target: hc
        property: "progress"
        from: 0
        to: 1
        duration: 650
        easing.type: Easing.OutCubic
    }
    onProgressChanged: cv.requestPaint()
    onDotColorChanged: cv.requestPaint()
}
