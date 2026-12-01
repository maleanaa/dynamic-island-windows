import QtQuick

// Text, der bei Überlänge sanft hin- und herscrollt.
Item {
    id: m
    property alias text: t.text
    property alias color: t.color
    property alias font: t.font
    readonly property real overflow: Math.max(0, t.implicitWidth - width)

    implicitHeight: t.implicitHeight
    clip: true

    Text {
        id: t
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
    }

    SequentialAnimation {
        id: anim
        running: m.overflow > 0 && m.visible
        loops: Animation.Infinite
        PauseAnimation { duration: 2000 }
        NumberAnimation { target: t; property: "x"; to: -m.overflow; duration: Math.max(600, m.overflow * 30); easing.type: Easing.InOutSine }
        PauseAnimation { duration: 1400 }
        NumberAnimation { target: t; property: "x"; to: 0; duration: 650; easing.type: Easing.OutCubic }
    }

    onTextChanged: {
        t.x = 0
        if (anim.running) anim.restart()
    }
}
