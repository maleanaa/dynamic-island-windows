import QtQuick
import QtQuick.Effects

// Ein Cover-Bild mit runden Ecken (oder kreisrund) + hübscher Ersatzgrafik.
Item {
    id: ci
    property url source: ""
    property real radius: 12
    property color accent: "#7fb2ff"
    readonly property bool has: img.status === Image.Ready && ci.source.toString() !== ""

    Image {
        id: img
        anchors.fill: parent
        source: ci.source
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(320, 320)
        asynchronous: true
        smooth: true
        mipmap: true
        visible: false
    }

    Rectangle {
        anchors.fill: parent
        radius: ci.radius
        visible: !ci.has
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(ci.accent, 1.15) }
            GradientStop { position: 1; color: Qt.darker(ci.accent, 2.3) }
        }
        Icon {
            anchors.centerIn: parent
            width: parent.width * 0.42
            height: width
            visible: parent.width > 20
            path: "M9 18V5.5l11-2v12.5 M9 18a3 3 0 1 1-6 0a3 3 0 1 1 6 0z M20 16a3 3 0 1 1-6 0a3 3 0 1 1 6 0z"
            color: "white"
        }
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: ci.radius
        visible: false
        layer.enabled: true
        layer.smooth: true
    }

    MultiEffect {
        anchors.fill: parent
        source: img
        visible: ci.has
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
