import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// Island-Fläche im Nothing-Stil: tiefschwarz (oder hell), feine 1-px-Kante,
// als schwebende Pille oder als "Notch" an der oberen Kante.
Item {
    id: bg
    property bool notch: false
    property real cx: width / 2
    property real topY: 0
    property real w: 200
    property real h: 38
    property real rf: 14
    property real rb: 19
    property color fill: "#000000"
    property color edge: "#262626"
    property real fillOpacity: 1
    // Design: Kantenbreite, Verlauf, Glanzlicht, Schattenart (soft | hard | glow | none)
    property real edgeW: 1
    property string gradTop: ""
    property string gradBottom: ""
    property bool gloss: false
    property string shadowMode: "soft"
    // Form der Ecken: round | pixel (Treppen, 8-Bit) | chamfer (abgeschrägt, Cyberpunk/HUD)
    property string shape: "round"
    readonly property bool shaped: shape !== "round"
    function polyPts(x0, y0, w, h, c, pixel) {
        var x1 = x0 + w, y1 = y0 + h, q = c / 2, P = []
        function p(x, y) { P.push(Qt.point(x, y)) }
        if (!pixel) {
            p(x0 + c, y0); p(x1 - c, y0); p(x1, y0 + c); p(x1, y1 - c); p(x1 - c, y1)
            p(x0 + c, y1); p(x0, y1 - c); p(x0, y0 + c); p(x0 + c, y0)
        } else {
            p(x0 + c, y0); p(x1 - c, y0); p(x1 - c, y0 + q); p(x1 - q, y0 + q); p(x1 - q, y0 + c); p(x1, y0 + c)
            p(x1, y1 - c); p(x1 - q, y1 - c); p(x1 - q, y1 - q); p(x1 - c, y1 - q); p(x1 - c, y1)
            p(x0 + c, y1); p(x0 + c, y1 - q); p(x0 + q, y1 - q); p(x0 + q, y1 - c); p(x0, y1 - c)
            p(x0, y0 + c); p(x0 + q, y0 + c); p(x0 + q, y0 + q); p(x0 + c, y0 + q); p(x0 + c, y0)
        }
        return P
    }
    property color shadowColor: "#000000"
    property real glowBoost: 1.0
    readonly property bool hasGrad: (gradTop !== "" && gradBottom !== "") || flowing
    // IndyBot: Fläche links/rechts hart geteilt wie das Logo (gradTop links, gradBottom rechts)
    property bool split: false
    readonly property bool splitOn: split && !flowing && gradTop !== "" && gradBottom !== ""
    readonly property bool horiz: flowing || splitOn
    readonly property real p1: splitOn ? 0.4985 : 0.25
    readonly property real p3: splitOn ? 0.5015 : 0.75
    readonly property bool hard: shadowMode === "hard"
    readonly property bool glow: shadowMode === "glow"
    // Aurora: Verlauf wandert langsam zwischen (gradTop, gradBottom) und (gradAlt1, gradAlt2)
    property bool animGrad: false
    property string gradAlt1: ""
    property string gradAlt2: ""
    property real flow: 0
    SequentialAnimation on flow {
        running: bg.animGrad && bg.visible
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 9000; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: 9000; easing.type: Easing.InOutSine }
    }
    property color gTop0: gradTop !== "" ? gradTop : fill
    property color gBot0: gradBottom !== "" ? gradBottom : fill
    // Wechselt das Cover, gleiten die Farben weich hinüber statt zu springen
    Behavior on gTop0 { ColorAnimation { duration: 650; easing.type: Easing.InOutQuad } }
    Behavior on gBot0 { ColorAnimation { duration: 650; easing.type: Easing.InOutQuad } }
    Behavior on edge { ColorAnimation { duration: 650 } }
    Behavior on shadowColor { ColorAnimation { duration: 650 } }
    readonly property color gAlt1: gradAlt1 !== "" ? gradAlt1 : gTop0
    readonly property color gAlt2: gradAlt2 !== "" ? gradAlt2 : gBot0
    readonly property real fl: animGrad ? flow : 0
    readonly property color gTop: Qt.rgba(gTop0.r + (gAlt1.r - gTop0.r) * fl, gTop0.g + (gAlt1.g - gTop0.g) * fl, gTop0.b + (gAlt1.b - gTop0.b) * fl, 1)
    readonly property color gBot: Qt.rgba(gBot0.r + (gAlt2.r - gBot0.r) * fl, gBot0.g + (gAlt2.g - gBot0.g) * fl, gBot0.b + (gAlt2.b - gBot0.b) * fl, 1)

    // Cover-Fluss (Aurora): leuchtet in den fünf Hauptfarben des Covers, die langsam seitlich
    // durchwandern und weich ineinander verlaufen
    property var flowColors: []
    readonly property int flowN: flowColors && flowColors.length >= 2 ? flowColors.length : 0
    readonly property bool flowing: flowN > 0
    property real phase: 0
    NumberAnimation on phase {
        running: bg.flowing && bg.visible
        from: 0; to: 1
        duration: 30000
        loops: Animation.Infinite
    }
    function palAt(t) {
        var n = flowN
        if (n === 0) return fill
        var x = (t - Math.floor(t)) * n
        var i = Math.floor(x), f = x - i
        f = f * f * (3 - 2 * f)
        var a = Qt.lighter(flowColors[i % n], 1.0), b = Qt.lighter(flowColors[(i + 1) % n], 1.0)
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1)
    }
    function stopC(k) {
        if (flowing) { var c = palAt(phase + k * 0.2); return Qt.rgba(c.r, c.g, c.b, fillOpacity) }
        var t = splitOn ? (k <= 1 ? 0 : (k >= 3 ? 1 : 0.5)) : k / 4
        return Qt.rgba(gTop.r + (gBot.r - gTop.r) * t, gTop.g + (gBot.g - gTop.g) * t, gTop.b + (gBot.b - gTop.b) * t, fillOpacity)
    }
    // Fünf Verlaufsstopps: ohne Cover-Fluss exakt der bisherige Verlauf oben → unten
    readonly property color s0: stopC(0)
    readonly property color s1: stopC(1)
    readonly property color s2: stopC(2)
    readonly property color s3: stopC(3)
    readonly property color s4: stopC(4)
    // Schatten bzw. Leuchten folgt beim Fluss der gerade mittleren Farbe
    readonly property color shadowC: flowing ? Qt.lighter(palAt(phase + 0.4), 1.6) : shadowColor

    readonly property color fillA: Qt.rgba(fill.r, fill.g, fill.b, fillOpacity)
    Behavior on fill { ColorAnimation { duration: 400 } }

    // ---------------------------------------------------------- Notch
    Shape {
        id: notchShape
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: opacity > 0.01
        opacity: bg.notch ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        layer.enabled: visible && (bg.hard || bg.glow || bg.flowing)
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: bg.shadowC
            shadowOpacity: bg.hard ? 1 : Math.min(1, 0.85 * bg.glowBoost)
            shadowBlur: bg.hard ? 0 : 1
            shadowHorizontalOffset: bg.hard ? 4 : 0
            shadowVerticalOffset: bg.hard ? 4 : 0
            autoPaddingEnabled: true
        }

        readonly property real sx0: bg.cx - bg.w / 2
        readonly property real sx1: bg.cx + bg.w / 2
        readonly property real sTop: bg.topY
        readonly property real sBottom: bg.topY + bg.h
        readonly property real sRf: bg.rf
        readonly property real sRb: Math.min(bg.rb, bg.h / 2)

        ShapePath {
            fillColor: bg.fillA
            fillGradient: bg.hasGrad ? notchGrad : null
            strokeColor: bg.edge
            strokeWidth: bg.edgeW
            startX: notchShape.sx0 - notchShape.sRf
            startY: notchShape.sTop
            PathArc { x: notchShape.sx0; y: notchShape.sTop + notchShape.sRf; radiusX: notchShape.sRf; radiusY: notchShape.sRf; direction: PathArc.Clockwise }
            PathLine { x: notchShape.sx0; y: notchShape.sBottom - notchShape.sRb }
            PathArc { x: notchShape.sx0 + notchShape.sRb; y: notchShape.sBottom; radiusX: bg.shaped ? 0 : notchShape.sRb; radiusY: bg.shaped ? 0 : notchShape.sRb; direction: PathArc.Counterclockwise }
            PathLine { x: notchShape.sx1 - notchShape.sRb; y: notchShape.sBottom }
            PathArc { x: notchShape.sx1; y: notchShape.sBottom - notchShape.sRb; radiusX: bg.shaped ? 0 : notchShape.sRb; radiusY: bg.shaped ? 0 : notchShape.sRb; direction: PathArc.Counterclockwise }
            PathLine { x: notchShape.sx1; y: notchShape.sTop + notchShape.sRf }
            PathArc { x: notchShape.sx1 + notchShape.sRf; y: notchShape.sTop; radiusX: notchShape.sRf; radiusY: notchShape.sRf; direction: PathArc.Clockwise }
            PathLine { x: notchShape.sx0 - notchShape.sRf; y: notchShape.sTop }
        }
        LinearGradient {
            id: notchGrad
            x1: bg.horiz ? notchShape.sx0 : 0; y1: notchShape.sTop
            x2: bg.horiz ? notchShape.sx1 : 0; y2: bg.splitOn ? notchShape.sTop : (bg.flowing ? notchShape.sTop + bg.h * 0.4 : notchShape.sBottom)
            GradientStop { position: 0; color: bg.s0 }
            GradientStop { position: bg.p1; color: bg.s1 }
            GradientStop { position: 0.5; color: bg.s2 }
            GradientStop { position: bg.p3; color: bg.s3 }
            GradientStop { position: 1; color: bg.s4 }
        }
    }

    // ---------------------------------------------------------- Pille
    Item {
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: bg.notch ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 260 } }

        // Pille mit abgeschrägten bzw. Treppen-Ecken
        Shape {
            anchors.fill: parent
            visible: bg.shaped
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: visible && bg.shadowMode !== "none"
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: bg.shadowC
                shadowOpacity: bg.hard ? 1 : (bg.glow ? Math.min(1, 0.85 * bg.glowBoost) : 0.55)
                shadowBlur: bg.hard ? 0 : (bg.glow ? 1 : 0.8)
                shadowHorizontalOffset: bg.hard ? 4 : 0
                shadowVerticalOffset: bg.hard ? 4 : (bg.glow ? 0 : 6)
                autoPaddingEnabled: true
            }
            ShapePath {
                strokeColor: bg.edge
                strokeWidth: Math.max(1, bg.edgeW)
                joinStyle: ShapePath.MiterJoin
                fillGradient: LinearGradient {
                    x1: bg.horiz ? bg.cx - bg.w / 2 : 0; y1: bg.topY
                    x2: bg.horiz ? bg.cx + bg.w / 2 : 0; y2: bg.splitOn ? bg.topY : (bg.flowing ? bg.topY + bg.h * 0.4 : bg.topY + bg.h)
                    GradientStop { position: 0; color: bg.s0 }
                    GradientStop { position: bg.p1; color: bg.s1 }
                    GradientStop { position: 0.5; color: bg.s2 }
                    GradientStop { position: bg.p3; color: bg.s3 }
                    GradientStop { position: 1; color: bg.s4 }
                }
                PathPolyline {
                    path: bg.polyPts(bg.cx - bg.w / 2, bg.topY, bg.w, bg.h,
                                     Math.max(2, Math.min(bg.rb, bg.h / 2 - 1)), bg.shape === "pixel")
                }
            }
        }
        Rectangle {
            id: pill
            visible: !bg.shaped
            x: bg.cx - bg.w / 2
            y: bg.topY
            width: bg.w
            height: bg.h
            radius: Math.min(bg.rb, height / 2)
            color: bg.fillA
            gradient: bg.hasGrad ? pillGrad : null
            Gradient {
                id: pillGrad
                orientation: bg.horiz ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: 0; color: bg.s0 }
                GradientStop { position: bg.p1; color: bg.s1 }
                GradientStop { position: 0.5; color: bg.s2 }
                GradientStop { position: bg.p3; color: bg.s3 }
                GradientStop { position: 1; color: bg.s4 }
            }
            border.width: bg.edgeW
            border.color: bg.edge
            layer.enabled: bg.shadowMode !== "none"
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: bg.shadowC
                shadowOpacity: bg.hard ? 1 : (bg.glow ? Math.min(1, 0.85 * bg.glowBoost) : 0.55)
                shadowBlur: bg.hard ? 0 : (bg.glow ? 1 : 0.8)
                shadowHorizontalOffset: bg.hard ? 4 : 0
                shadowVerticalOffset: bg.hard ? 4 : (bg.glow ? 0 : 6)
                autoPaddingEnabled: true
            }
        }
    }

    // ---------------------------------------------------------- Glanzlicht (Frutiger Aero)
    Rectangle {
        visible: bg.gloss
        x: bg.cx - bg.w / 2 + 5
        y: bg.topY + 2.5
        width: Math.max(0, bg.w - 10)
        height: Math.max(0, bg.h * 0.46)
        radius: Math.min(height / 2, Math.max(0, Math.min(bg.rb, bg.h / 2) - 3))
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.34) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.03) }
        }
    }
}
