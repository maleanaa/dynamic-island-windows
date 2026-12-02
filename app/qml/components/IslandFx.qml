import QtQuick

// Besondere Effekte einzelner Designs. Liegt im Island-Körper hinter dem Inhalt (dezent, damit
// alles lesbar bleibt). kind: clay | sweep | bevel | vapor | scanlines | hud | wood | chalk |
// halftone | weather | indy
Item {
    id: fx
    property string kind: ""
    property color fg: "white"
    property color accent: "#ffcc00"
    property int weatherCode: 0
    property bool isDay: true
    property bool running: true
    // Vaporwave-Sonne (Farben folgen dem Cover)
    property color sunTop: "#ffd86b"
    property color sunBottom: "#ff4fa3"
    // IndyBot: zweite Markenfarbe (Blau) und Logo als Wasserzeichen (aufgeklappt)
    property color accent2: "#009ac0"
    property string logoMark: ""
    // Glass-Designs: Farbfelder (aus dem Design-Flow bzw. Cover), Intensität, Audio-Pegel
    property var blobs: []
    property real strength: 0.7
    property bool pulse: false
    property real level: 0
    property var bands: [0, 0, 0]
    clip: true
    visible: kind !== ""

    // ------------------------------------------------------------ IndyBot: Leiste unten, links Orange,
    // rechts Blau wie das Logo; die Hälften leuchten abwechselnd ("der Roboter denkt")
    Item {
        id: indyFx
        anchors.fill: parent
        visible: fx.kind === "indy"
        readonly property real half: Math.min(64, fx.width * 0.2)
        property real pulse: 0
        SequentialAnimation on pulse {
            running: fx.kind === "indy" && fx.running
            loops: Animation.Infinite
            NumberAnimation { from: 0; to: 1; duration: 1600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1; to: 0; duration: 1600; easing.type: Easing.InOutSine }
        }
        Image {
            readonly property real sz: Math.min(fx.height * 0.62, 150)
            visible: fx.logoMark !== "" && fx.height > 120
            x: fx.width - sz - 16
            y: fx.height - sz - 12
            width: sz
            height: sz
            source: visible ? fx.logoMark : ""
            sourceSize: Qt.size(300, 300)
            smooth: true
            mipmap: true
            opacity: 0.08
            rotation: -8
        }
        Rectangle {
            x: fx.width / 2 - indyFx.half - 2
            y: fx.height - 5
            width: indyFx.half
            height: 2.5
            radius: 1.25
            color: fx.accent
            opacity: 0.45 + 0.55 * indyFx.pulse
        }
        Rectangle {
            x: fx.width / 2 + 2
            y: fx.height - 5
            width: indyFx.half
            height: 2.5
            radius: 1.25
            color: fx.accent2
            opacity: 1 - 0.55 * indyFx.pulse
        }
    }

    // ------------------------------------------------------------ Clay: Knete mit wanderndem Licht.
    // Tag/Nacht färbt das Licht (warm vs. kühl), Regen/Schnee mattert und bremst es,
    // Sturm lässt es unruhiger laufen. Die Polster atmen sichtbar mit dem Audio-Pegel
    // (Squash & Stretch: in die Breite, abgeflacht in die Höhe).
    Item {
        id: clayFx
        anchors.fill: parent
        visible: fx.kind === "clay"

        readonly property bool wet: (fx.weatherCode >= 51 && fx.weatherCode <= 67)
            || fx.weatherCode === 80 || fx.weatherCode === 81 || fx.weatherCode === 82
        readonly property bool snowy: (fx.weatherCode >= 71 && fx.weatherCode <= 77)
            || fx.weatherCode === 85 || fx.weatherCode === 86
        readonly property bool stormy: fx.weatherCode >= 95 && fx.weatherCode <= 99
        // Nässe mattert das Licht, Sturm treibt es schneller
        readonly property real dimF: wet ? 0.55 : (snowy ? 0.7 : (stormy ? 0.85 : 1.0))
        readonly property real slowF: (wet || snowy) ? 1.7 : (stormy ? 0.8 : 1.0)
        readonly property color blobCol: fx.isDay ? "#fff3df" : "#d7e2ff"

        // Grund: Licht von oben, weicher Schatten unten (wie eine Knetefläche).
        // Nachts liegt das Licht tiefer und kühler, der Schatten wird intensiver.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, fx.isDay ? 0.42 : 0.20) }
                GradientStop { position: 0.38; color: Qt.rgba(1, 1, 1, 0.0) }
                GradientStop { position: 0.72; color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(0.2, 0.1, 0.45, fx.isDay ? 0.20 : 0.32) }
            }
        }

        // Zwei weiche Lichtkissen, die langsam diagonal über die Fläche ziehen.
        // ihre Helligkeit atmet zusätzlich leise mit dem Audio-Pegel (fx.pulse/level)
        Repeater {
            model: 2
            delegate: Rectangle {
                id: blob
                required property int index
                property real t: 0
                // Audio-Pegel 0..1 (nur wenn fx.pulse aktiv); Bass treibt den Squash extra
                readonly property real beat: fx.pulse ? fx.level : 0
                readonly property real bass: fx.pulse && fx.bands.length > 0 ? fx.bands[0] : 0
                width: fx.width * (index === 0 ? 1.2 : 0.85)
                height: fx.height * 2.6
                radius: width / 2
                color: clayFx.blobCol
                opacity: ((index === 0 ? 0.10 : 0.07)
                          + (fx.pulse ? fx.level * (index === 0 ? 0.10 : 0.06) : 0)) * clayFx.dimF
                rotation: 22
                // Knet-Squash: bei Pegel wird das Polster in die Breite gedrückt und flacher
                transform: Scale {
                    origin.x: blob.width / 2
                    origin.y: blob.height / 2
                    xScale: 1 + blob.beat * 0.10 + blob.bass * 0.07
                    yScale: 1 - blob.beat * 0.08 - blob.bass * 0.06
                }
                x: -width * 0.8 + t * (fx.width * 2.0)
                y: -fx.height * 0.8 + t * (fx.height * 0.5)
                SequentialAnimation on t {
                    loops: Animation.Infinite
                    running: fx.running && fx.visible
                    NumberAnimation { from: 0; to: 1; duration: (index === 0 ? 11500 : 15000) * clayFx.slowF; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1; to: 0; duration: (index === 0 ? 11500 : 15000) * clayFx.slowF; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // ------------------------------------------------------------ Chrome: wandernder Lichtstreif
    Item {
        anchors.fill: parent
        visible: fx.kind === "sweep"
        Rectangle {
            id: streak
            width: 46
            height: parent.height * 2
            y: -parent.height / 2
            rotation: 22
            x: -80
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.55) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0) }
            }
            SequentialAnimation on x {
                running: fx.kind === "sweep" && fx.running
                loops: Animation.Infinite
                NumberAnimation { from: -80; to: fx.width + 80; duration: 1400; easing.type: Easing.InOutQuad }
                PauseAnimation { duration: 3600 }
            }
        }
    }

    // ------------------------------------------------------------ Retro 98: 3D-Kanten
    Item {
        anchors.fill: parent
        visible: fx.kind === "bevel"
        Rectangle { x: 1; y: 1; width: parent.width - 2; height: 2; color: "#ffffff" }
        Rectangle { x: 1; y: 1; width: 2; height: parent.height - 2; color: "#ffffff" }
        Rectangle { x: 1; y: parent.height - 3; width: parent.width - 2; height: 2; color: "#404040" }
        Rectangle { x: parent.width - 3; y: 1; width: 2; height: parent.height - 2; color: "#404040" }
    }

    // ------------------------------------------------------------ Vaporwave: Sonne + Gitter
    Item {
        anchors.fill: parent
        visible: fx.kind === "vapor"
        opacity: 0.55
        Rectangle {
            id: sun
            width: Math.min(fx.height * 1.3, 120)
            height: width
            radius: width / 2
            x: fx.width - width * 0.85
            y: fx.height - height * 0.62
            gradient: Gradient {
                GradientStop { position: 0; color: fx.sunTop }
                GradientStop { position: 1; color: fx.sunBottom }
            }
            // Streifen durch die untere Sonnenhälfte
            Repeater {
                model: 5
                Rectangle {
                    required property int index
                    width: sun.width
                    height: 1.5 + index * 0.9
                    y: sun.height * (0.52 + index * 0.085)
                    color: "#2b0f4c"
                }
            }
        }
        Canvas {
            id: grid
            anchors.fill: parent
            property real phase: 0
            NumberAnimation on phase {
                running: fx.kind === "vapor" && fx.running
                from: 0; to: 1; duration: 2200; loops: Animation.Infinite
            }
            onPhaseChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d")
                c.reset()
                if (fx.kind !== "vapor") return
                var h0 = height * 0.55, w = width, cx = w / 2
                c.strokeStyle = Qt.rgba(fx.accent.r, fx.accent.g, fx.accent.b, 0.7)
                c.lineWidth = 1
                for (var i = 0; i < 7; i++) {
                    var t = (i + phase) / 7
                    var y = h0 + (height - h0) * t * t
                    c.beginPath(); c.moveTo(0, y); c.lineTo(w, y); c.stroke()
                }
                for (var k = -8; k <= 8; k++) {
                    c.beginPath(); c.moveTo(cx + k * 8, h0); c.lineTo(cx + k * 60, height); c.stroke()
                }
            }
        }
    }

    // ------------------------------------------------------------ 8-Bit: Röhren-Zeilen
    Column {
        anchors.fill: parent
        visible: fx.kind === "scanlines"
        spacing: 2
        Repeater {
            model: fx.kind === "scanlines" ? Math.ceil(fx.height / 3) : 0
            Rectangle { width: fx.width; height: 1; color: Qt.rgba(0, 0, 0, 0.22) }
        }
    }

    // ------------------------------------------------------------ HUD: Eckwinkel + Scan-Strahl
    Item {
        anchors.fill: parent
        visible: fx.kind === "hud"
        Repeater {
            model: 4
            Item {
                required property int index
                readonly property bool isRight: index === 1 || index === 2
                readonly property bool isBottom: index >= 2
                x: isRight ? fx.width - 16 : 6
                y: isBottom ? fx.height - 16 : 6
                width: 10; height: 10
                Rectangle { y: parent.isBottom ? 9 : 0; width: 10; height: 1.5; color: fx.accent }
                Rectangle { x: parent.isRight ? 8.5 : 0; width: 1.5; height: 10; color: fx.accent }
            }
        }
        Rectangle {
            width: fx.width
            height: 14
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(fx.accent.r, fx.accent.g, fx.accent.b, 0) }
                GradientStop { position: 0.9; color: Qt.rgba(fx.accent.r, fx.accent.g, fx.accent.b, 0.22) }
                GradientStop { position: 1; color: Qt.rgba(fx.accent.r, fx.accent.g, fx.accent.b, 0.6) }
            }
            SequentialAnimation on y {
                running: fx.kind === "hud" && fx.running
                loops: Animation.Infinite
                NumberAnimation { from: -14; to: fx.height; duration: 2400; easing.type: Easing.InOutSine }
                PauseAnimation { duration: 1800 }
            }
        }
    }

    // ------------------------------------------------------------ Holz, Kreide, Comic: gezeichnete Struktur
    Canvas {
        id: tex
        anchors.fill: parent
        visible: fx.kind === "wood" || fx.kind === "chalk" || fx.kind === "halftone"
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections { target: fx; function onKindChanged() { tex.requestPaint() } }
        // feste Zufallsfolge, damit die Struktur beim Neuzeichnen gleich bleibt
        function rnd(s) { var x = Math.sin(s * 12.9898) * 43758.5453; return x - Math.floor(x) }
        onPaint: {
            var c = getContext("2d")
            c.reset()
            var w = width, h = height, i
            if (fx.kind === "wood") {
                for (i = 0; i < Math.ceil(h / 4); i++) {
                    var y0 = i * 4 + rnd(i) * 3
                    c.strokeStyle = Qt.rgba(0.12, 0.06, 0.02, 0.10 + rnd(i + 7) * 0.16)
                    c.lineWidth = 0.6 + rnd(i + 3) * 1.4
                    c.beginPath(); c.moveTo(0, y0)
                    for (var x = 0; x <= w; x += 24)
                        c.lineTo(x, y0 + Math.sin(x / (60 + rnd(i) * 80) + i) * (1.5 + rnd(i + 1) * 2.5))
                    c.stroke()
                }
            } else if (fx.kind === "chalk") {
                for (i = 0; i < Math.floor(w * h / 70); i++) {
                    c.fillStyle = Qt.rgba(1, 1, 1, 0.03 + rnd(i) * 0.08)
                    c.fillRect(rnd(i + 0.5) * w, rnd(i + 0.25) * h, 1 + rnd(i + 2) * 1.5, 1)
                }
                for (i = 0; i < 4; i++) {         // verwischte Kreidereste
                    c.fillStyle = Qt.rgba(1, 1, 1, 0.035)
                    c.fillRect(rnd(i + 9) * w * 0.7, rnd(i + 4) * h, 30 + rnd(i) * 70, 5 + rnd(i + 1) * 8)
                }
            } else if (fx.kind === "halftone") {
                var step = 7
                for (var gy = 0; gy < h + step; gy += step)
                    for (var gx = 0; gx < w + step; gx += step) {
                        var r = 0.4 + 2.3 * Math.min(1, (gx / w) * 0.6 + (gy / h) * 0.6)
                        c.fillStyle = Qt.rgba(fx.accent.r, fx.accent.g, fx.accent.b, 0.14)
                        c.beginPath(); c.arc(gx + ((gy / step) % 2) * step / 2, gy, r, 0, Math.PI * 2); c.fill()
                    }
            }
        }
    }

    // ------------------------------------------------------------ Himmel: Live-Wetter
    Item {
        id: sky
        anchors.fill: parent
        visible: fx.kind === "weather"
        readonly property int c: fx.weatherCode
        readonly property bool rain: (c >= 51 && c <= 67) || (c >= 80 && c <= 82) || c >= 95
        readonly property bool snow: (c >= 71 && c <= 77) || c === 85 || c === 86
        readonly property bool clear: c <= 1
        readonly property bool cloudy: (c >= 2 && c <= 3) || c === 45 || c === 48
        readonly property bool on: fx.kind === "weather" && fx.running

        // Sonne mit drehenden Strahlen
        Item {
            visible: sky.clear && fx.isDay
            width: 70; height: 70
            x: fx.width - 52; y: -26
            Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: Qt.rgba(1, 0.85, 0.35, 0.55) }
            Item {
                anchors.fill: parent
                RotationAnimation on rotation { running: sky.on && sky.clear; from: 0; to: 360; duration: 24000; loops: Animation.Infinite }
                Repeater {
                    model: 8
                    Rectangle {
                        required property int index
                        x: 34; y: 2; width: 2; height: 14; radius: 1
                        color: Qt.rgba(1, 0.85, 0.35, 0.45)
                        transform: Rotation { origin.x: 1; origin.y: 33; angle: index * 45 }
                    }
                }
            }
        }
        // Sterne (klare Nacht)
        Repeater {
            model: sky.clear && !fx.isDay ? 12 : 0
            Rectangle {
                required property int index
                x: (index * 97 % 100) / 100 * fx.width
                y: (index * 53 % 100) / 100 * fx.height
                width: 2; height: 2; radius: 1
                color: "white"
                SequentialAnimation on opacity {
                    running: sky.on; loops: Animation.Infinite
                    NumberAnimation { to: 0.15; duration: 900 + index * 130 }
                    NumberAnimation { to: 0.8; duration: 900 + index * 110 }
                }
            }
        }
        // Wolken
        Repeater {
            model: sky.cloudy ? 3 : 0
            Rectangle {
                required property int index
                width: 70 + index * 30; height: 18 + index * 6; radius: height / 2
                y: fx.height * (0.15 + index * 0.28)
                color: Qt.rgba(1, 1, 1, 0.08)
                NumberAnimation on x {
                    running: sky.on; loops: Animation.Infinite
                    from: -160; to: fx.width + 20; duration: 26000 + index * 9000
                }
            }
        }
        // Regen / Schnee
        Repeater {
            model: sky.rain ? 16 : (sky.snow ? 18 : 0)
            Rectangle {
                required property int index
                readonly property real sx: ((index * 61) % 100) / 100 * fx.width
                width: sky.snow ? 3 : 1.4
                height: sky.snow ? 3 : 10
                radius: sky.snow ? 1.5 : 0.7
                rotation: sky.snow ? 0 : 14
                color: Qt.rgba(0.8, 0.9, 1, sky.snow ? 0.55 : 0.35)
                x: sx
                NumberAnimation on y {
                    running: sky.on; loops: Animation.Infinite
                    from: -12 - (index % 5) * 9; to: fx.height + 12
                    duration: (sky.snow ? 4200 : 900) + (index % 7) * (sky.snow ? 380 : 90)
                }
            }
        }
        // Gewitter: gelegentlicher Blitz
        Rectangle {
            anchors.fill: parent
            color: "white"
            opacity: 0
            visible: sky.c >= 95
            SequentialAnimation on opacity {
                running: sky.on && sky.c >= 95; loops: Animation.Infinite
                PauseAnimation { duration: 5200 }
                NumberAnimation { to: 0.35; duration: 60 }
                NumberAnimation { to: 0; duration: 140 }
                NumberAnimation { to: 0.25; duration: 50 }
                NumberAnimation { to: 0; duration: 220 }
            }
        }
    }

    // ------------------------------------------------------------ Glass: flüssige Farbfelder + Specular-Schein
    // Weiche, langsam treibende Lichtfelder in den Designfarben, ein diagonaler Glanzstreifen
    // und ein dezenter Puls, der bei laufender Musik etwas stärker atmet. Alles sehr niedrig
    // Deckkraft, damit Inhalt und Lesbarkeit unberührt bleiben.
    Canvas {
        id: glassCv
        anchors.fill: parent
        visible: fx.kind === "glass"
        property real phase: 0
        property real lv: fx.level
        NumberAnimation on phase {
            running: fx.kind === "glass" && fx.running && fx.visible
            from: 0; to: 1; duration: 16000; loops: Animation.Infinite
        }
        onPhaseChanged: requestPaint()
        onLvChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()
        Connections { target: fx; function onBlobsChanged() { glassCv.requestPaint() }
                      function onStrengthChanged() { glassCv.requestPaint() }
                      function onPulseChanged() { glassCv.requestPaint() } }
        function col(i, dflt) {
            var c = (fx.blobs && fx.blobs.length) ? fx.blobs[i % fx.blobs.length] : dflt
            var s = String(c || "")
            if (s.length === 9) s = "#" + s.substr(3)
            if (s.length !== 7) s = dflt
            return [parseInt(s.substr(1, 2), 16) / 255, parseInt(s.substr(3, 2), 16) / 255,
                    parseInt(s.substr(5, 2), 16) / 255]
        }
        onPaint: {
            var c = getContext("2d")
            c.reset()
            if (fx.kind !== "glass" || width <= 0 || height <= 0) return
            var w = width, h = height, i, x, y
            var s = Math.max(0, Math.min(1, fx.strength))
            // Puls folgt dem echten Audio-Pegel (0 = leise, 1 = laut)
            var amp = fx.pulse ? (0.62 + Math.min(1, fx.level * 1.8) * 0.85) : 1.0
            var cols = []
            for (i = 0; i < 3; i++) cols.push(col(i, i === 0 ? "#7c6cff" : (i === 1 ? "#38bdf8" : "#f472b6")))
            // Farbfelder (additive Licht auf der Glasfläche)
            c.globalCompositeOperation = "lighter"
            for (i = 0; i < 3; i++) {
                var sp = 0.6 + i * 0.23, off = i * 0.37
                x = w * (0.5 + 0.40 * Math.sin((phase * sp + off) * Math.PI * 2))
                y = h * (0.45 + 0.38 * Math.cos((phase * (sp * 0.8) + off * 1.3) * Math.PI * 2))
                var r = Math.max(w, h) * (0.55 + i * 0.12)
                var g = c.createRadialGradient(x, y, 0, x, y, r)
                var a = (0.16 - i * 0.03) * s * amp
                g.addColorStop(0, "rgba(" + Math.round(cols[i][0] * 255) + "," + Math.round(cols[i][1] * 255) + "," + Math.round(cols[i][2] * 255) + "," + a + ")")
                g.addColorStop(1, "rgba(0,0,0,0)")
                c.fillStyle = g
                c.fillRect(0, 0, w, h)
            }
            c.globalCompositeOperation = "source-over"
            // Specular-Schein: diagonales, langsam wanderndes Band
            var sx = -w * 0.4 + ((phase * 1.7) % 1.0) * w * 1.8
            var sheen = c.createLinearGradient(sx - w * 0.18, 0, sx + w * 0.18, h)
            sheen.addColorStop(0, "rgba(255,255,255,0)")
            sheen.addColorStop(0.5, "rgba(255,255,255," + (0.10 * s) + ")")
            sheen.addColorStop(1, "rgba(255,255,255,0)")
            c.fillStyle = sheen
            c.save()
            c.translate(w / 2, h / 2); c.rotate(-0.5); c.translate(-w / 2, -h / 2)
            c.fillRect(0, -h, w, h * 3)
            c.restore()
            // Helle Kante oben (Licht fangt die Glasoberkante)
            var top = c.createLinearGradient(0, 0, 0, Math.min(6, h * 0.2))
            top.addColorStop(0, "rgba(255,255,255," + (0.16 * s) + ")")
            top.addColorStop(1, "rgba(255,255,255,0)")
            c.fillStyle = top
            c.fillRect(0, 0, w, Math.min(6, h * 0.2))
        }
    }
}
