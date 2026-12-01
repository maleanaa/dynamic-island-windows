import QtQuick

// Eingabefeld im Nothing-Stil: Pille mit feiner Umrandung, Monospace, rote Umrandung bei Fokus
Rectangle {
    id: f
    property alias text: input.text
    property string placeholder: ""
    property bool secret: false
    property string mono: "Consolas"
    property color fg: "white"
    property color fg2: "#9A9A9A"
    property color line: "#222222"
    property color accent: "#D71921"
    signal accepted()
    signal textEdited()

    width: parent ? parent.width : 300
    height: 40
    radius: 20
    color: "transparent"
    border.width: 1
    border.color: input.activeFocus ? f.accent : f.line
    Behavior on border.color { ColorAnimation { duration: 180 } }

    TextInput {
        id: input
        anchors.left: parent.left; anchors.leftMargin: 18
        anchors.right: parent.right; anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        color: f.fg
        font.family: f.mono
        font.pixelSize: 11
        selectByMouse: true
        selectionColor: f.accent
        clip: true
        echoMode: f.secret ? TextInput.Password : TextInput.Normal
        onAccepted: f.accepted()
        onTextEdited: f.textEdited()
        NLabel {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            mono: f.mono
            text: f.placeholder
            color: f.fg2
            elide: Text.ElideRight
            visible: !input.text && !input.activeFocus
        }
    }
}
