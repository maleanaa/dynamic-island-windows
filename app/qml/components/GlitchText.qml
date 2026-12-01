import QtQuick

// Glitch-Text (Design "Cyberpunk"): alle paar Sekunden zittert der Text kurz mit
// cyan/rot versetzten Farbkanälen.
Item {
    id: gl
    property string text: ""
    property real pixelSize: 15
    property color color: "black"
    property string family: ""
    property int weight: Font.Bold
    property real jitter: 0
    implicitWidth: main.implicitWidth
    implicitHeight: main.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Text {
        x: -gl.jitter * 1.6
        text: gl.text
        color: "#00c8d8"
        opacity: gl.jitter !== 0 ? 0.85 : 0
        font.pixelSize: gl.pixelSize; font.weight: gl.weight
        font.family: gl.family !== "" ? gl.family : Qt.application.font.family
    }
    Text {
        x: gl.jitter * 1.6
        text: gl.text
        color: "#ff2a6d"
        opacity: gl.jitter !== 0 ? 0.85 : 0
        font.pixelSize: gl.pixelSize; font.weight: gl.weight
        font.family: gl.family !== "" ? gl.family : Qt.application.font.family
    }
    Text {
        id: main
        x: gl.jitter * 0.5
        text: gl.text
        color: gl.color
        font.pixelSize: gl.pixelSize; font.weight: gl.weight
        font.family: gl.family !== "" ? gl.family : Qt.application.font.family
    }
    Timer {
        running: gl.visible
        repeat: true
        interval: 3500 + Math.floor(Math.random() * 3500)
        onTriggered: { interval = 3500 + Math.floor(Math.random() * 3500); glitch.restart() }
    }
    SequentialAnimation {
        id: glitch
        PropertyAction { target: gl; property: "jitter"; value: 1.5 }
        PauseAnimation { duration: 60 }
        PropertyAction { target: gl; property: "jitter"; value: -2 }
        PauseAnimation { duration: 50 }
        PropertyAction { target: gl; property: "jitter"; value: 1 }
        PauseAnimation { duration: 70 }
        PropertyAction { target: gl; property: "jitter"; value: 0 }
    }
}
