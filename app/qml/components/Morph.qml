import QtQuick
import QtQuick.Effects

// Container, der seinen Inhalt mit Blur + Scale + Fade ein- und ausblendet.
Item {
    id: m
    property bool active: false
    property int delayIn: 90
    property real hiddenScale: 0.9
    default property alias content: inner.data

    opacity: 0
    scale: hiddenScale
    visible: opacity > 0.005

    states: State {
        name: "on"
        when: m.active
        PropertyChanges { target: m; opacity: 1; scale: 1 }
    }
    transitions: [
        Transition {
            to: "on"
            SequentialAnimation {
                PauseAnimation { duration: m.delayIn }
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; duration: 260; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "scale"; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
                }
            }
        },
        Transition {
            from: "on"
            NumberAnimation { properties: "opacity,scale"; duration: 150; easing.type: Easing.InCubic }
        }
    ]

    Item { id: inner; anchors.fill: parent }

    layer.enabled: opacity > 0.01 && opacity < 0.99
    layer.effect: MultiEffect {
        blurEnabled: true
        blur: 1 - m.opacity
        blurMax: 28
    }
}
