import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// Album-Cover: drehende Schallplatte (ohne Loch) oder abgerundetes Quadrat.
// Beim Titelwechsel:
//   Schallplatte -> dreht so schnell, dass sie verschwimmt, neues Cover erscheint
//   Quadrat      -> neues Cover schiebt sich über das alte
Item {
    id: c
    property url source: ""
    property bool vinyl: true
    property bool spinning: false
    property real radius: 12
    property color accent: "#7fb2ff"

    property string shownSource: ""
    property string prevSource: ""
    property string pendingSource: ""
    property bool ready: false

    // Vorladen: Animation startet erst, wenn das neue Bild wirklich da ist
    Image {
        id: preload
        source: c.source
        sourceSize: Qt.size(320, 320)
        asynchronous: true
        visible: false
        onStatusChanged: c.tryChange()
    }
    onSourceChanged: tryChange()
    Component.onCompleted: { shownSource = source.toString(); ready = true }

    function tryChange() {
        if (!ready) return
        var s = source.toString()
        if (s === shownSource) return
        if (s !== "" && preload.status === Image.Loading) return
        if (!c.visible || c.width < 1) { shownSource = s; return }
        if (vinyl) {
            pendingSource = s
            spin.restart()
        } else {
            slide.stop()
            prevSource = shownSource
            shownSource = s
            slide.restart()
        }
    }

    // ================================================== Abgerundetes Quadrat
    Item {
        id: square
        anchors.fill: parent
        opacity: c.vinyl ? 0 : 1
        scale: c.vinyl ? 0.6 : 1
        rotation: c.vinyl ? -30 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.55 } }
        Behavior on rotation { SpringAnimation { spring: 3; damping: 0.55 } }

        Item {
            anchors.fill: parent
            clip: slide.running

            CoverImage {
                id: oldCover
                width: parent.width
                height: parent.height
                radius: c.radius
                accent: c.accent
                source: c.prevSource
                visible: slide.running
            }
            CoverImage {
                id: newCover
                width: parent.width
                height: parent.height
                radius: c.radius
                accent: c.accent
                source: c.shownSource
            }
        }

        ParallelAnimation {
            id: slide
            NumberAnimation { target: newCover; property: "x"; from: square.width; to: 0; duration: 520; easing.type: Easing.OutCubic }
            NumberAnimation { target: oldCover; property: "scale"; from: 1; to: 0.82; duration: 520; easing.type: Easing.OutCubic }
            NumberAnimation { target: oldCover; property: "opacity"; from: 1; to: 0.25; duration: 520 }
            onStopped: { newCover.x = 0; oldCover.scale = 1; oldCover.opacity = 1; c.prevSource = "" }
        }
    }

    // ================================================== Schallplatte
    Item {
        id: disc
        anchors.fill: parent
        opacity: c.vinyl ? 1 : 0
        scale: c.vinyl ? 1 : 0.6
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.55 } }

        property real boost: 0      // Extra-Drehung beim Titelwechsel
        property real smear: 0      // Unschärfe beim Titelwechsel

        Item {
            id: booster
            anchors.fill: parent
            rotation: disc.boost
            scale: 1 - disc.smear * 0.07

            layer.enabled: disc.smear > 0.01
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: disc.smear
                blurMax: 40
                saturation: -disc.smear * 0.3
            }

            Item {
                id: rotor
                anchors.fill: parent

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 9000
                    loops: Animation.Infinite
                    running: c.vinyl
                    paused: !c.spinning
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "#0b0b0d"
                }
                Canvas {
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var r = width / 2
                        ctx.lineWidth = Math.max(0.5, width / 220)
                        for (var rr = r * 0.66; rr < r * 0.97; rr += Math.max(1.2, width / 70)) {
                            ctx.beginPath()
                            ctx.strokeStyle = "rgba(255,255,255," + (0.04 + 0.03 * Math.random()) + ")"
                            ctx.arc(r, r, rr, 0, Math.PI * 2)
                            ctx.stroke()
                        }
                    }
                }
                CoverImage {
                    anchors.centerIn: parent
                    width: parent.width * 0.64
                    height: width
                    radius: width / 2
                    accent: c.accent
                    source: c.shownSource
                }
            }
        }

        // Lichtreflex (dreht nicht mit)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: ConicalGradient {
                    centerX: disc.width / 2
                    centerY: disc.height / 2
                    angle: 35
                    GradientStop { position: 0.00; color: "transparent" }
                    GradientStop { position: 0.10; color: Qt.rgba(1, 1, 1, 0.13) }
                    GradientStop { position: 0.22; color: "transparent" }
                    GradientStop { position: 0.50; color: "transparent" }
                    GradientStop { position: 0.60; color: Qt.rgba(1, 1, 1, 0.10) }
                    GradientStop { position: 0.72; color: "transparent" }
                    GradientStop { position: 1.00; color: "transparent" }
                }
                PathAngleArc {
                    centerX: disc.width / 2
                    centerY: disc.height / 2
                    radiusX: disc.width / 2
                    radiusY: disc.height / 2
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.08)
        }

        SequentialAnimation {
            id: spin
            ParallelAnimation {
                NumberAnimation { target: disc; property: "boost"; from: 0; to: 540; duration: 520; easing.type: Easing.InCubic }
                NumberAnimation { target: disc; property: "smear"; from: 0; to: 1; duration: 520; easing.type: Easing.InQuad }
            }
            ScriptAction { script: c.shownSource = c.pendingSource }
            ParallelAnimation {
                NumberAnimation { target: disc; property: "boost"; from: 540; to: 1080; duration: 820; easing.type: Easing.OutCubic }
                NumberAnimation { target: disc; property: "smear"; from: 1; to: 0; duration: 820; easing.type: Easing.OutQuad }
            }
            PropertyAction { target: disc; property: "boost"; value: 0 }
            onStopped: { disc.smear = 0; disc.boost = 0; if (c.pendingSource !== "") c.shownSource = c.pendingSource }
        }
    }
}
