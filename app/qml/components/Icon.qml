import QtQuick
import QtQuick.Shapes

// Vektor-Icon aus einem SVG-Pfad (24x24), frei einfärbbar.
Item {
    id: root
    property string path: ""
    property color color: "white"
    property bool filled: false
    property real stroke: 2

    implicitWidth: 20
    implicitHeight: 20

    Shape {
        width: 24
        height: 24
        scale: Math.min(root.width, root.height) / 24
        transformOrigin: Item.TopLeft
        x: (root.width - 24 * scale) / 2
        y: (root.height - 24 * scale) / 2
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.filled ? "transparent" : root.color
            fillColor: root.filled ? root.color : "transparent"
            strokeWidth: root.filled ? 0 : root.stroke
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.path }
        }
    }
}
