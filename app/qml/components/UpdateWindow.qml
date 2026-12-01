import QtQuick
import QtQuick.Window

// Kleines schwebendes Fenster während eines Updates: Download-Fortschritt,
// Installationsstatus und Fehler. Sichtbar solange updater.state.applying.
Window {
    id: uw
    property var host
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.NoDropShadowWindowHint | Qt.WindowDoesNotAcceptFocus
    color: "transparent"
    title: "Dynamic Island – Update"
    width: 340
    height: 128
    visible: updater.state.applying === true
    x: host ? host.scr.x + Math.round((host.scr.width - width) / 2) : 200
    y: host ? host.scr.y + 110 : 80

    readonly property var ust: updater.state || ({})

    // weicher Schatten (größer als die Karte, liegt dahinter)
    Rectangle {
        anchors.fill: parent
        anchors.margins: -6
        radius: 24
        color: "#000000"
        opacity: 0.35
        z: -1
    }
    Rectangle {
        anchors.fill: parent
        radius: 18
        color: host ? host.bg : "#111111"
        border.width: 1
        border.color: host ? host.line : "#333333"
    }

    Column {
        anchors.centerIn: parent
        spacing: 8
        width: parent.width - 40

        Row {
            spacing: 8
            anchors.horizontalCenter: parent.horizontalCenter
            DotIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "bolt"
                size: 15
                color: host ? host.red : "#ffffff"
            }
            NLabel {
                anchors.verticalCenter: parent.verticalCenter
                mono: host ? host.mono : "Consolas"
                text: "Update" + (ust.latest ? "  " + ust.latest : "")
                color: host ? host.fg : "white"
                font.pixelSize: 12
            }
        }
        NLabel {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            mono: host ? host.mono : "Consolas"
            text: ust.status || "Update wird installiert …"
            color: host ? host.fg2 : "#bbbbbb"
            font.pixelSize: 10
            elide: Text.ElideRight
        }
        DotBar {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 60
            count: 48
            dot: 2.6
            value: (ust.progress || 0) / 100
            color: host ? host.fg : "white"
            offColor: host ? host.dim : "#333333"
            headColor: host ? host.red : "#ffffff"
        }
        NLabel {
            anchors.horizontalCenter: parent.horizontalCenter
            mono: host ? host.mono : "Consolas"
            text: "Dynamic Island startet danach neu"
            color: host ? host.fg3 : "#888888"
            font.pixelSize: 9
            visible: text !== ""
        }
    }
}
