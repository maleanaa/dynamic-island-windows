import QtQuick

// Aufgeklappte Island – Clay-Layout: Seitentitel oben, schwebende
// Navigationsleiste unten, Seiten dazwischen.
Item {
    id: view
    property var host
    readonly property var tabIcons: ["music", "partly", "bell", "system", "untis", "timer"]
    readonly property var tabNames: ["Medien", "Wetter", "Mitteilungen", "System", "Stundenplan", "Timer"]
    // installierte Version (Updater-State) – im Header als „vX.Y.Z" sichtbar
    readonly property string ver: {
        var s = updater.state
        return s && s.current ? "v" + s.current : ""
    }

    // ============================================================ Kopf: Seitentitel
    Item {
        id: titleHead
        x: 24
        y: 18
        width: parent.width - 48
        height: 40
        Repeater {
            model: view.tabNames
            Text {
                id: pageTitle
                required property string modelData
                required property int index
                property real shift: view.host.tab === index ? 0 : (index < view.host.tab ? -10 : 10)
                anchors.verticalCenter: parent.verticalCenter
                text: modelData
                color: view.host.fg
                font.pixelSize: 24
                font.weight: Font.Normal
                font.family: view.host.uiFont
                opacity: view.host.tab === index ? 1 : 0
                transform: Translate { x: pageTitle.shift }
                Behavior on shift { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
        }
        Column {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            DotText {
                anchors.right: parent.right
                text: view.host.hhmm
                dot: 2.2
                color: view.host.fg
            }
            NLabel {
                anchors.right: parent.right
                mono: view.host.mono
                text: view.host.now.toLocaleDateString(Qt.locale(), "ddd, d. MMM")
                color: view.host.fg3
                font.pixelSize: 10
            }
            NLabel {
                anchors.right: parent.right
                mono: view.host.mono
                text: view.ver
                color: view.host.fg3
                font.pixelSize: 8
                opacity: 0.7
            }
        }
    }

    // ============================================================ Trennlinie unter dem Kopf
    Rectangle {
        x: 24
        y: 18 + 40 + 12
        width: view.width - 48
        height: 1
        color: view.host.line
    }

    // ============================================================ Seiten
    Item {
        id: pages
        x: 22
        y: 18 + 40 + 24
        width: parent.width - 44
        height: parent.height - y - 18 - 58
        clip: true

        property real pos: view.host.tab
        Behavior on pos { SpringAnimation { spring: 3.4; damping: 0.6; epsilon: 0.002 } }

        PageSlot { index: 0; pos: pages.pos; MediaPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 1; pos: pages.pos; WeatherPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 2; pos: pages.pos; NotesPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 3; pos: pages.pos; SystemPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 4; pos: pages.pos; SchoolPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 5; pos: pages.pos; TimerPage { anchors.fill: parent; host: view.host } }
    }

    // ============================================================ Schwebende Clay-Navigationsleiste
    Rectangle {
        id: navBar
        x: 14
        width: parent.width - 28
        height: 54
        y: parent.height - height - 10
        radius: 27
        gradient: Gradient {
            GradientStop { position: 0.0; color: view.host.cardHi("navigation", false) }
            GradientStop { position: 1.0; color: view.host.cardLo("navigation", false) }
        }
        border.width: 1
        border.color: Qt.rgba(view.host.red.r, view.host.red.g, view.host.red.b, 0.22)
        // Clay: die Leiste wird beim Tabwechsel kurz in die Breite gedrückt
        property real nk: 0
        SequentialAnimation on nk {
            id: navKnead
            NumberAnimation { to: 1; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { to: 0; duration: 580; easing.type: Easing.OutCubic }
        }
        transform: Scale {
            origin.x: navBar.width / 2
            origin.y: navBar.height
            xScale: 1 + navBar.nk * 0.035
            yScale: 1 - navBar.nk * 0.10
        }
        Connections {
            target: view.host
            function onTabChanged() { navKnead.restart() }
        }
        Row {
            anchors.fill: parent
            Repeater {
                model: view.tabIcons
                Item {
                    required property string modelData
                    required property int index
                    readonly property bool on: view.host.tab === index
                    width: navBar.width / view.tabIcons.length
                    height: navBar.height
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 6
                        height: 26
                        width: parent.on ? 54 : 26
                        radius: 13
                        color: Qt.rgba(view.host.red.r, view.host.red.g, view.host.red.b, parent.on ? 0.20 : 0)
                        Behavior on width { SpringAnimation { spring: 4.5; damping: 0.55 } }
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    DotIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 11
                        size: 15
                        name: modelData
                        color: parent.on ? view.host.fg : view.host.fg2
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 35
                        text: view.tabNames[index]
                        color: parent.on ? view.host.fg : view.host.fg2
                        font.pixelSize: 10
                        font.weight: parent.on ? Font.Bold : Font.Medium
                        font.family: view.host.uiFont
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: view.host.tab = index }
                }
            }
        }
    }
}
