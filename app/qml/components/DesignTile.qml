import QtQuick
import "Designs.js" as Designs

// Eine Kachel der Design-Auswahl: Mini-Vorschau der Island, Name und Kurzbeschreibung
Rectangle {
    id: tile
    // Auswahl, zu der die Kachel gehört (eigener Name, sonst ist er im Delegaten mehrdeutig)
    property var owner
    property var d
    property real tileW: 0
    // Schutz, solange d noch nicht gesetzt ist
    readonly property var dd: d ? d : Designs.get("ios")
    readonly property bool sel: tile.owner.current === dd.key
    readonly property color acc: dd.accent === "" ? "#7fb2ff" : (dd.accent === "dynamic" ? "#a8c7fa" : dd.accent)
    width: tileW > 0 ? tileW : (tile.owner.width - (tile.owner.columns - 1) * tile.owner.gap) / tile.owner.columns
    height: 116
    radius: 14
    color: tile.owner.tileColor
    border.width: sel ? 2 : 1
    border.color: sel ? tile.owner.selColor : (tileHover.hovered ? Qt.lighter(tile.owner.lineColor, 1.6) : tile.owner.lineColor)
    scale: tileTap.pressed ? 0.96 : 1
    Behavior on border.color { ColorAnimation { duration: 160 } }
    Behavior on scale { SpringAnimation { spring: 6; damping: 0.55 } }

    // Mini-Island: Fläche, Kante, Schatten/Leuchten und kompakter Aufbau des Designs
    readonly property color solidC: tile.dd.solid === "tonal" ? Designs.mix("#141218", tile.acc, 0.2) : tile.dd.solid
    readonly property color topC: tile.dd.gradTop !== "" ? tile.dd.gradTop : solidC
    readonly property color botC: tile.dd.gradBottom !== "" ? tile.dd.gradBottom : solidC
    readonly property string cv: tile.dd.compact
    Item {
        id: miniWrap
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: parent.width - 26
        height: 28
        Rectangle {
            visible: tile.dd.shadow === "hard"
            x: 3
            y: 3
            width: parent.width
            height: parent.height
            radius: mini.radius
            color: tile.dd.shadowColor
        }
        Rectangle {
            visible: tile.dd.shadow === "glow"
            anchors.fill: parent
            anchors.margins: -3
            radius: mini.radius + 3
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(tile.acc.r, tile.acc.g, tile.acc.b, 0.35)
        }
        Rectangle {
            id: mini
            anchors.fill: parent
            radius: tile.dd.shape !== "round" ? 1 : (tile.dd.radius >= 0 ? Math.min(tile.dd.radius, 14) : 14)
            gradient: Gradient {
                // IndyBot: links/rechts geteilt wie das Logo
                orientation: tile.dd.split ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: 0; color: tile.topC }
                GradientStop { position: tile.dd.split ? 0.499 : 0.5; color: tile.dd.split ? tile.topC : Designs.mix(String(tile.topC), String(tile.botC), 0.5) }
                GradientStop { position: tile.dd.split ? 0.501 : 0.5001; color: tile.dd.split ? tile.botC : Designs.mix(String(tile.topC), String(tile.botC), 0.5) }
                GradientStop { position: 1; color: tile.botC }
            }
            border.width: tile.dd.rimWidth
            border.color: tile.dd.rim
            Rectangle {
                visible: tile.dd.gloss
                x: 3; y: 2
                width: parent.width - 6
                height: parent.height * 0.45
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.45)
            }
            // Chip / Box hinter der Uhr
            Rectangle {
                visible: tile.cv === "chips" || tile.cv === "box"
                x: miniClock.x - 6
                anchors.verticalCenter: parent.verticalCenter
                width: miniClock.width + 12
                height: 20
                radius: tile.cv === "box" ? 3 : 10
                color: tile.cv === "box" ? tile.dd.fg : Qt.rgba(tile.acc.r, tile.acc.g, tile.acc.b, 0.32)
            }
            // Clay (dome): vertiefte Kapsel um die ganze Leiste
            Rectangle {
                visible: tile.cv === "dome"
                anchors.centerIn: parent
                width: parent.width - 6
                height: parent.height - 8
                radius: height / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(tile.acc.r, tile.acc.g, tile.acc.b, 0.4)
            }
            // One UI: farbiger Wetter-Kreis links
            Rectangle {
                visible: tile.cv === "badge"
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18; radius: 9
                color: tile.acc
            }
            // Logo des Designs (IndyBot) in der Mitte
            Image {
                visible: !!tile.dd.logo
                anchors.centerIn: parent
                width: 18
                height: 18
                source: tile.dd.logo ? Qt.resolvedUrl(tile.dd.logo) : ""
                sourceSize: Qt.size(36, 36)
                smooth: true
                mipmap: true
            }
            NumText {
                id: miniClock
                x: tile.cv === "badge" || tile.cv === "taskbar" ? parent.width - width - 10 : 11
                anchors.verticalCenter: parent.verticalCenter
                text: "9:41"
                color: tile.cv === "box" ? tile.solidC : tile.dd.fg
                pixelSize: tile.cv === "taskbar" ? 11 : 13
                weight: tile.dd.clockWeight
                family: tile.owner.pickFont(tile.dd.numFont)
                style: tile.dd.clockStyle
                dots: tile.dd.dots
                dot: 1.7
                animate: false
            }
            Rectangle {
                visible: tile.cv !== "badge" && tile.cv !== "taskbar"
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: tile.dd.tabs === "dots" ? 6 : 16
                height: 6
                radius: tile.dd.tabs === "boxes" ? 1 : 3
                color: tile.acc
            }
        }
    }
    Text {
        x: 12
        y: 50
        width: parent.width - 24
        text: tile.dd.name
        color: tile.owner.textColor
        font.pixelSize: 13
        font.weight: Font.Bold
        font.family: tile.owner.pickFont(tile.dd.font)
        elide: Text.ElideRight
    }
    Text {
        x: 12
        y: 70
        width: parent.width - 24
        text: tile.dd.tagline
        color: tile.owner.subColor
        font.pixelSize: 10
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }
    Rectangle {
        visible: tile.sel
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        width: 8; height: 8; radius: 4
        color: tile.owner.selColor
    }
    HoverHandler { id: tileHover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tileTap; onTapped: tile.owner.picked(tile.dd.key) }
}