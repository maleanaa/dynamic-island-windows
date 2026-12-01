import QtQuick
import QtQuick.Shapes
import "Designs.js" as Designs

// Kreis-Anzeige (z.B. CPU, RAM, Akku) – Wert füllt sich animiert im Uhrzeigersinn.
// Nothing: aus Punkten, andere Designs: durchgehender Bogen.
Item {
    id: ring
    readonly property var ds: Designs.get(islandSettings.data.design)
    property real value: 0          // 0..1
    property int count: 36
    property real dot: 3.4
    property color color: "white"
    property color offColor: "#262626"
    property color warnColor: "#D71921"
    property real warnAbove: 0.9
    // beadMode: Punkt-Ring auch in Designs ohne ds.dots (Clay-Fortschritt)
    property bool beadMode: false
    default property alias content: center.data

    property real shown: value
    Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    readonly property int lit: Math.round(Math.max(0, Math.min(1, shown)) * count)

    readonly property color valueColor: ring.value >= ring.warnAbove ? ring.warnColor : ring.color

    // Bogen (alle Designs außer Nothing)
    Shape {
        id: arcShape
        anchors.fill: parent
        visible: !(ring.ds.dots || ring.beadMode)
        preferredRendererType: Shape.CurveRenderer
        readonly property real rr: Math.min(ring.width, ring.height) / 2 - ring.dot
        ShapePath {
            strokeColor: ring.offColor
            strokeWidth: ring.dot
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2; centerY: ring.height / 2
                radiusX: arcShape.rr; radiusY: arcShape.rr
                startAngle: -90; sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: ring.shown > 0.002 ? ring.valueColor : "transparent"
            strokeWidth: ring.dot
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2; centerY: ring.height / 2
                radiusX: arcShape.rr; radiusY: arcShape.rr
                startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, ring.shown))
            }
        }
    }

    Repeater {
        model: (ring.ds.dots || ring.beadMode) ? ring.count : 0
        Rectangle {
            required property int index
            readonly property real ang: -Math.PI / 2 + index / ring.count * Math.PI * 2
            readonly property real r: Math.min(ring.width, ring.height) / 2 - ring.dot
            x: ring.width / 2 + Math.cos(ang) * r - width / 2
            y: ring.height / 2 + Math.sin(ang) * r - height / 2
            width: ring.dot
            height: ring.dot
            radius: ring.dot / 2
            color: index < ring.lit ? (ring.value >= ring.warnAbove ? ring.warnColor : ring.color) : ring.offColor
            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }
    Item { id: center; anchors.fill: parent }
}
