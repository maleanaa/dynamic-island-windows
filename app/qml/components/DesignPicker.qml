import QtQuick
import "Designs.js" as Designs

// Auswahl des Designs: die ersten drei Kacheln sind immer sichtbar, der Pfeil klappt die
// übrigen als scrollbare Liste auf.
Item {
    id: picker
    property string current: "ios"
    property color textColor: "white"
    property color subColor: "#9aa0ab"
    property color tileColor: "#1f2127"
    property color lineColor: "#2a2d35"
    property color selColor: "#3d6bff"
    property int columns: 3
    property bool open: false
    signal picked(string key)

    readonly property var designs: Designs.list()
    readonly property real gap: 8
    readonly property real tileH: 116
    readonly property var currentDesign: Designs.get(current)
    // erste vorhandene Schrift der Kette (wie in der Island)
    function pickFont(chain) {
        var list = Array.isArray(chain) ? chain : (chain ? [chain] : [])
        var have = Qt.fontFamilies()
        for (var i = 0; i < list.length; i++)
            if (have.indexOf(list[i]) >= 0) return list[i]
        return Qt.application.font.family
    }

    width: parent ? parent.width : 400
    implicitHeight: more.y + more.height
    height: implicitHeight

    // ------------------------------------------------------------ die ersten drei
    Grid {
        id: firstRow
        columns: picker.columns
        spacing: picker.gap
        Repeater {
            model: Math.min(picker.columns, picker.designs.length)
            DesignTile {
                required property int index
                owner: picker
                d: picker.designs[index]
            }
        }
    }

    // ------------------------------------------------------------ Aufklapp-Leiste
    Rectangle {
        id: bar
        y: firstRow.height + picker.gap
        width: picker.width
        height: 36
        radius: 10
        color: barHover.hovered ? Qt.lighter(picker.tileColor, 1.25) : picker.tileColor
        border.width: 1
        border.color: picker.lineColor
        Behavior on color { ColorAnimation { duration: 150 } }
        Text {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: picker.open ? "Weniger anzeigen" : "Alle " + picker.designs.length + " Designs"
            color: picker.textColor
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            anchors.right: chevron.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "Aktuell: " + picker.currentDesign.name
            color: picker.subColor
            font.pixelSize: 12
        }
        // Pfeil (zwei Striche), dreht sich beim Aufklappen
        Item {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            rotation: picker.open ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Rectangle { x: 1; y: 6; width: 8; height: 2; radius: 1; rotation: 45; color: picker.textColor }
            Rectangle { x: 5.5; y: 6; width: 8; height: 2; radius: 1; rotation: -45; color: picker.textColor }
        }
        HoverHandler { id: barHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: picker.open = !picker.open }
    }

    // ------------------------------------------------------------ weitere Designs (scrollbar)
    Item {
        id: more
        y: bar.y + bar.height + (picker.open ? picker.gap : 0)
        width: picker.width
        height: picker.open ? Math.min(restGrid.implicitHeight, (picker.tileH + picker.gap) * 2.5) : 0
        clip: true
        Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.rightMargin: 8
            contentHeight: restGrid.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            Grid {
                id: restGrid
                columns: picker.columns
                spacing: picker.gap
                Repeater {
                    model: Math.max(0, picker.designs.length - picker.columns)
                    DesignTile {
                        required property int index
                        owner: picker
                        d: picker.designs[index + picker.columns]
                tileW: (flick.width - (picker.columns - 1) * picker.gap) / picker.columns
                    }
                }
            }
        }
        // Scroll-Balken
        Rectangle {
            visible: flick.contentHeight > flick.height
            x: parent.width - 4
            width: 3
            radius: 1.5
            height: Math.max(24, flick.height * flick.height / Math.max(1, flick.contentHeight))
            y: (flick.height - height) * (flick.contentY / Math.max(1, flick.contentHeight - flick.height))
            color: picker.subColor
            opacity: 0.6
        }
    }
}
