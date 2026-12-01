import QtQuick

// Analoge Uhr mit Zeigern (Design "Braun"): Stunden-, Minuten- und orangefarbener Sekundenzeiger.
Item {
    id: ac
    property int hours: 0
    property int minutes: 0
    property int seconds: -1          // < 0: ohne Sekundenzeiger
    property real size: 26
    property color color: "#1c1c1c"
    property color accent: "#c4520a"
    property color face: "transparent"
    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: ac.face
        border.width: Math.max(1, ac.size * 0.045)
        border.color: Qt.rgba(ac.color.r, ac.color.g, ac.color.b, 0.55)
    }
    // Stundenmarken (bei kleinen Uhren nur 12/3/6/9)
    Repeater {
        model: 12
        Item {
            required property int index
            anchors.fill: parent
            rotation: index * 30
            visible: ac.size >= 34 || index % 3 === 0
            Rectangle {
                x: (parent.width - width) / 2
                y: ac.size * 0.09
                width: Math.max(1, ac.size * (index % 3 === 0 ? 0.05 : 0.035))
                height: ac.size * (index % 3 === 0 ? 0.12 : 0.07)
                color: ac.color
            }
        }
    }
    // Stundenzeiger
    Rectangle {
        width: Math.max(1.6, ac.size * 0.075)
        height: ac.size * 0.27
        radius: width / 2
        x: (ac.size - width) / 2
        y: ac.size / 2 - height
        color: ac.color
        transformOrigin: Item.Bottom
        rotation: ((ac.hours % 12) + ac.minutes / 60) * 30
        Behavior on rotation { RotationAnimation { direction: RotationAnimation.Shortest; duration: 500; easing.type: Easing.OutCubic } }
    }
    // Minutenzeiger
    Rectangle {
        width: Math.max(1.2, ac.size * 0.055)
        height: ac.size * 0.38
        radius: width / 2
        x: (ac.size - width) / 2
        y: ac.size / 2 - height
        color: ac.color
        transformOrigin: Item.Bottom
        rotation: ac.minutes * 6 + Math.max(0, ac.seconds) / 10
        Behavior on rotation { RotationAnimation { direction: RotationAnimation.Shortest; duration: 500; easing.type: Easing.OutCubic } }
    }
    // Sekundenzeiger (Akzentfarbe)
    Rectangle {
        visible: ac.seconds >= 0
        width: Math.max(1, ac.size * 0.03)
        height: ac.size * 0.44
        x: (ac.size - width) / 2
        y: ac.size / 2 - height
        color: ac.accent
        transformOrigin: Item.Bottom
        rotation: Math.max(0, ac.seconds) * 6
        Behavior on rotation { RotationAnimation { direction: RotationAnimation.Clockwise; duration: 300; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        width: Math.max(3, ac.size * 0.13)
        height: width
        radius: width / 2
        anchors.centerIn: parent
        color: ac.accent
    }
}
