import QtQuick
import QtQuick.Shapes

// Aufgeklappte Island. Aufbau je nach Design (host.ds.layout):
//   top        Uhr links, Tabs oben rechts (Nothing, iOS, Neo-Brutal, Aero, Neon)
//   bottomnav  Seitentitel oben, Navigationsleiste mit Beschriftung unten (Material You)
//   bigtitle   riesiger Titel wie in One UI, darunter Text-Tabs
//   rail       Navigationsleiste links mit Akzentbalken (Fluent)
Item {
    id: view
    property var host
    readonly property var tabIcons: ["music", "partly", "bell", "system", "untis", "timer"]
    readonly property var tabNames: ["Medien", "Wetter", "Mitteilungen", "System", "Stundenplan", "Timer"]
    readonly property string lay: host.ds.layout
    readonly property bool isTop: lay !== "bottomnav" && lay !== "bigtitle" && lay !== "rail"
    readonly property real railW: lay === "rail" ? 64 : 0
    readonly property real navH: lay === "bottomnav" ? 58 : 0
    readonly property real headY: lay === "bigtitle" ? 14 : (lay === "window" ? 44 : 18)
    readonly property real headH: lay === "bigtitle" ? 84 : 40
    // installierte Version (Updater-State) – in den Headern als „vX.Y.Z" sichtbar
    readonly property string ver: {
        var s = updater.state
        return s && s.current ? "v" + s.current : ""
    }

    // ============================================================ Kopf: Layout "top"
    Item {
        id: header
        visible: view.isTop
        x: 24
        y: view.headY
        width: parent.width - 48
        height: 40

        // Logo-Plakette des Designs (IndyBot) vor der Uhr
        Image {
            id: headLogo
            visible: !!view.host.ds.logo
            width: visible ? 34 : 0
            height: 34
            anchors.verticalCenter: parent.verticalCenter
            source: view.host.ds.logo ? Qt.resolvedUrl(view.host.ds.logo) : ""
            sourceSize: Qt.size(68, 68)
            smooth: true
            mipmap: true
        }
        Column {
            anchors.left: headLogo.right
            anchors.leftMargin: headLogo.visible ? 10 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            DotText {
                text: view.host.hhmm
                cursor: true
                dot: 3.2
                color: view.host.fg
                highlight: view.host.now.getSeconds() % 2 === 0 ? [2] : []
                highlightColor: view.host.red
                animate: view.host.cfg.dotAnim !== false
            }
            NLabel {
                mono: view.host.mono
                text: view.host.now.toLocaleDateString(Qt.locale(), "ddd  d MMM")
                color: view.host.fg3
                font.pixelSize: 9
            }
            NLabel {
                mono: view.host.mono
                text: view.ver
                color: view.host.fg3
                font.pixelSize: 8
                opacity: 0.7
            }
        }

        NLabel {
            id: tabTitle
            anchors.right: tabs.left
            anchors.rightMargin: 14
            anchors.verticalCenter: tabs.verticalCenter
            mono: view.host.mono
            text: view.tabNames[view.host.tab]
            color: view.host.fg2
            Behavior on text {
                SequentialAnimation {
                    NumberAnimation { target: tabTitle; property: "opacity"; to: 0; duration: 90 }
                    PropertyAction {}
                    NumberAnimation { target: tabTitle; property: "opacity"; to: 1; duration: 160 }
                }
            }
        }

        // Tabs: dots (Nothing) | pill (iOS) | boxes (Neo-Brutal) | bubble (Aero) | glow (Neon)
        Item {
            id: tabs
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: view.tabIcons.length * 34
            height: 34
            readonly property string st: view.host.ds.tabs

            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                visible: tabs.st === "pill" || tabs.st === "boxes" || tabs.st === "bubble" || tabs.st === "split"
                radius: tabs.st === "boxes" ? 6 : height / 2
                color: tabs.st === "pill" || tabs.st === "split" ? Qt.rgba(view.host.fg.r, view.host.fg.g, view.host.fg.b, 0.08)
                     : tabs.st === "bubble" ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                border.width: tabs.st === "boxes" ? 2 : (tabs.st === "bubble" ? 1 : 0)
                border.color: tabs.st === "boxes" ? view.host.fg : Qt.rgba(1, 1, 1, 0.38)
            }
            // Neon: weiches Leuchten unter dem aktiven Tab
            Rectangle {
                visible: tabs.st === "glow"
                y: parent.height - 5
                height: 8
                width: 28
                radius: 4
                x: view.host.tab * 34 + 17 - width / 2
                color: Qt.rgba(view.host.red.r, view.host.red.g, view.host.red.b, 0.28)
                Behavior on x { SpringAnimation { spring: 4.5; damping: 0.55; epsilon: 0.1 } }
            }
            Rectangle {
                id: knob
                visible: tabs.st !== "dots"
                y: tabs.st === "glow" ? parent.height - 2 : 1
                height: tabs.st === "glow" ? 2 : parent.height - 2
                width: tabs.st === "glow" ? 20 : 32
                radius: tabs.st === "boxes" ? 3 : height / 2
                x: view.host.tab * 34 + 17 - width / 2
                color: tabs.st === "pill" ? Qt.rgba(view.host.fg.r, view.host.fg.g, view.host.fg.b, 0.18)
                     : tabs.st === "boxes" ? view.host.fg
                     : tabs.st === "bubble" ? "#ffffff"
                     : view.host.red
                gradient: tabs.st === "bubble" ? bubbleGrad : (tabs.st === "split" ? splitGrad : null)
                // IndyBot: aktiver Tab im Verlauf Orange → Blau
                Gradient {
                    id: splitGrad
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: view.host.red }
                    GradientStop { position: 1; color: view.host.ds.accent2 || view.host.red }
                }
                Gradient {
                    id: bubbleGrad
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.95) }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.55) }
                    GradientStop { position: 1; color: Qt.rgba(0.75, 0.93, 1, 0.75) }
                }
                Behavior on x { SpringAnimation { spring: 4.5; damping: 0.55; epsilon: 0.1 } }
            }

            Row {
                Repeater {
                    model: view.tabIcons
                    Item {
                        required property string modelData
                        required property int index
                        readonly property bool on: view.host.tab === index
                        width: 34
                        height: 34
                        DotIcon {
                            anchors.centerIn: parent
                            name: modelData
                            size: 16
                            color: parent.on ? (tabs.st === "boxes" ? view.host.bg
                                                : tabs.st === "split" ? "#ffffff"
                                                : tabs.st === "bubble" ? view.host.onAccent
                                                : tabs.st === "glow" ? view.host.red : view.host.fg)
                                             : view.host.fg3
                            scale: parent.on ? 1.1 : (th.hovered ? 1.05 : 1)
                            Behavior on scale { SpringAnimation { spring: 5; damping: 0.55 } }
                        }
                        HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: view.host.tab = index }
                    }
                }
            }
            // roter Punkt unter dem aktiven Tab (Nothing)
            Rectangle {
                visible: tabs.st === "dots"
                y: parent.height + 1
                width: 5
                height: 5
                radius: 2.5
                color: view.host.red
                x: view.host.tab * 34 + 17 - width / 2
                Behavior on x { SpringAnimation { spring: 4.5; damping: 0.55; epsilon: 0.1 } }
            }
        }
    }

    // ============================================================ Retro 98: Fenster-Titelleiste
    Rectangle {
        visible: view.lay === "window"
        x: 6
        y: 6
        width: parent.width - 12
        height: 24
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: view.host.ds.title1 || "#000080" }
            GradientStop { position: 1; color: view.host.ds.title2 || "#1084d0" }
        }
        Text {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "Dynamic Island - " + view.tabNames[view.host.tab]
            color: "#ffffff"
            font.pixelSize: 12
            font.weight: Font.Bold
            font.family: view.host.uiFont
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: ["_", "□", "×"]
                Rectangle {
                    required property string modelData
                    width: 18
                    height: 16
                    color: "#c0c0c0"
                    Rectangle { width: parent.width; height: 1; color: "#ffffff" }
                    Rectangle { width: 1; height: parent.height; color: "#ffffff" }
                    Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: "#404040" }
                    Rectangle { x: parent.width - 1; width: 1; height: parent.height; color: "#404040" }
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: "#000000"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.family: view.host.uiFont
                    }
                }
            }
        }
    }

    // ============================================================ Kopf: Seitentitel (Material, Fluent)
    Item {
        id: titleHead
        visible: view.lay === "bottomnav" || view.lay === "rail"
        x: 24 + view.railW
        y: 18
        width: parent.width - 48 - view.railW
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
                font.pixelSize: view.lay === "rail" ? 20 : 24
                font.weight: view.lay === "rail" ? Font.DemiBold : Font.Normal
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

    // ============================================================ Kopf: One UI (riesiger Titel + Text-Tabs)
    Item {
        id: bigHead
        visible: view.lay === "bigtitle"
        x: 26
        y: 14
        width: parent.width - 52
        height: 84
        Repeater {
            model: view.tabNames
            Text {
                id: bigTitle
                required property string modelData
                required property int index
                property real shift: view.host.tab === index ? 0 : 14
                text: modelData
                color: view.host.fg
                font.pixelSize: 32
                font.weight: Font.ExtraBold
                font.family: view.host.uiFont
                opacity: view.host.tab === index ? 1 : 0
                transform: Translate { y: bigTitle.shift }
                Behavior on shift { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 240 } }
            }
        }
        Text {
            y: 40
            text: view.host.now.toLocaleDateString(Qt.locale(), "dddd, d. MMMM") + "  ·  " + view.host.hhmm
            color: view.host.fg3
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.family: view.host.uiFont
        }
        NLabel {
            y: 62
            mono: view.host.mono
            text: view.ver
            color: view.host.fg3
            font.pixelSize: 9
            opacity: 0.7
        }
        Row {
            y: 58
            spacing: 4
            Repeater {
                model: view.tabNames
                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool on: view.host.tab === index
                    width: lbl.implicitWidth + 22
                    height: 26
                    radius: 13
                    color: on ? view.host.red : (tth.hovered ? Qt.rgba(view.host.fg.r, view.host.fg.g, view.host.fg.b, 0.08) : "transparent")
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: modelData
                        color: parent.on ? view.host.onAccent : view.host.fg2
                        font.pixelSize: 12
                        font.weight: parent.on ? Font.Bold : Font.DemiBold
                        font.family: view.host.uiFont
                    }
                    HoverHandler { id: tth; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: view.host.tab = index }
                }
            }
        }
    }

    // ============================================================ Trennlinie unter dem Kopf
    Rectangle {
        // andere Designs: durchgehende feine Linie
        x: 24 + view.railW
        y: view.headY + view.headH + 12
        width: view.width - 48 - view.railW
        height: 1
        visible: !view.host.ds.dots && view.lay !== "bigtitle"
        color: view.host.line
    }
    Row {
        x: 24
        y: header.y + header.height + 12
        spacing: 4
        visible: view.host.ds.dots && view.isTop
        Repeater {
            model: view.host.ds.dots ? Math.floor((view.width - 48) / 6) : 0
            Rectangle { width: 2; height: 2; radius: 1; color: view.host.line }
        }
    }

    // ============================================================ Seiten
    Item {
        id: pages
        x: 22 + view.railW
        y: view.headY + view.headH + 24
        width: parent.width - 44 - view.railW
        height: parent.height - y - 18 - view.navH
        clip: true

        property real pos: view.host.tab
        // E-Ink blättert ohne Gleiten (wie ein echtes E-Ink-Display)
        Behavior on pos { enabled: !view.host.ds.flash; SpringAnimation { spring: 3.4; damping: 0.6; epsilon: 0.002 } }

        PageSlot { index: 0; pos: pages.pos; MediaPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 1; pos: pages.pos; WeatherPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 2; pos: pages.pos; NotesPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 3; pos: pages.pos; SystemPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 4; pos: pages.pos; SchoolPage { anchors.fill: parent; host: view.host } }
        PageSlot { index: 5; pos: pages.pos; TimerPage { anchors.fill: parent; host: view.host } }
    }

    // ============================================================ Comic: "POW!"-Stern beim Blättern
    Item {
        id: burst
        readonly property var words: ["POW!", "ZACK!", "BÄM!", "WUSCH!", "KLONK!"]
        property int word: 0
        width: 132
        height: 96
        x: pages.x + pages.width / 2 - width / 2
        y: pages.y + pages.height / 2 - height / 2
        opacity: 0
        scale: 0.2
        visible: opacity > 0
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: view.host.red
                strokeColor: view.host.fg
                strokeWidth: 3
                joinStyle: ShapePath.MiterJoin
                PathPolyline {
                    path: {
                        var P = [], n = 12
                        for (var i = 0; i <= n * 2; i++) {
                            var a = Math.PI * i / n - Math.PI / 2
                            var r = (i % 2 === 0) ? 1 : 0.62
                            P.push(Qt.point(66 + Math.cos(a) * 64 * r, 48 + Math.sin(a) * 46 * r))
                        }
                        return P
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: burst.words[burst.word]
            color: "#ffffff"
            style: Text.Outline
            styleColor: "#111111"
            font.pixelSize: 22
            font.family: view.host.mono
            rotation: -8
        }
        Connections {
            target: view.host
            function onTabChanged() {
                if (!view.host.ds.burst) return
                burst.word = (burst.word + 1) % burst.words.length
                burstAnim.restart()
            }
        }
        SequentialAnimation {
            id: burstAnim
            ParallelAnimation {
                NumberAnimation { target: burst; property: "opacity"; from: 0; to: 1; duration: 90 }
                NumberAnimation { target: burst; property: "scale"; from: 0.2; to: 1.05; duration: 240; easing.type: Easing.OutCubic }
            }
            PauseAnimation { duration: 260 }
            ParallelAnimation {
                NumberAnimation { target: burst; property: "opacity"; to: 0; duration: 220 }
                NumberAnimation { target: burst; property: "scale"; to: 1.35; duration: 220 }
            }
        }
    }

    // ============================================================ E-Ink: Refresh-Blitz beim Blättern
    Rectangle {
        id: inkFlash
        x: pages.x - 4
        y: pages.y - 4
        width: pages.width + 8
        height: pages.height + 8
        radius: 4
        color: view.host.fg
        opacity: 0
        visible: opacity > 0
        Connections {
            target: view.host
            function onTabChanged() { if (view.host.ds.flash) inkAnim.restart() }
        }
        SequentialAnimation {
            id: inkAnim
            PropertyAction { target: inkFlash; property: "color"; value: view.host.fg }
            PropertyAction { target: inkFlash; property: "opacity"; value: 0.92 }
            PauseAnimation { duration: 70 }
            PropertyAction { target: inkFlash; property: "color"; value: view.host.bg }
            PauseAnimation { duration: 70 }
            NumberAnimation { target: inkFlash; property: "opacity"; to: 0; duration: 140 }
        }
    }

    // ============================================================ Schwebende Clay-Navigationsleiste
    Rectangle {
        id: navBar
        visible: view.lay === "bottomnav"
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
            function onTabChanged() { if (view.host.ds.navSquish === true) navKnead.restart() }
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

    // ============================================================ Navigationsleiste links (Fluent)
    Item {
        id: railBar
        visible: view.lay === "rail"
        x: 12
        y: 18
        width: 46
        height: parent.height - 36
        Column {
            spacing: 4
            Repeater {
                model: view.tabIcons
                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool on: view.host.tab === index
                    width: 46
                    height: 40
                    radius: 5
                    color: on ? Qt.rgba(view.host.fg.r, view.host.fg.g, view.host.fg.b, 0.08)
                         : (rh.hovered ? Qt.rgba(view.host.fg.r, view.host.fg.g, view.host.fg.b, 0.05) : "transparent")
                    Behavior on color { ColorAnimation { duration: 150 } }
                    DotIcon {
                        anchors.centerIn: parent
                        size: 16
                        name: modelData
                        color: parent.on ? view.host.fg : view.host.fg2
                    }
                    HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: view.host.tab = index }
                }
            }
        }
        Rectangle {
            x: 0
            width: 3
            height: 16
            radius: 1.5
            y: view.host.tab * 44 + 12
            color: view.host.red
            Behavior on y { SpringAnimation { spring: 4.5; damping: 0.55; epsilon: 0.1 } }
        }
        Rectangle {
            x: railBar.width + 7
            width: 1
            height: railBar.height
            color: view.host.line
        }
    }

    // ============================================================ Seiten-Punkte (nur Layout "top")
    Row {
        visible: view.isTop
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        spacing: 6
        Repeater {
            model: view.tabIcons.length
            Rectangle {
                required property int index
                width: 4
                height: 4
                radius: 2
                color: view.host.tab === index ? view.host.red : view.host.fg3
                scale: view.host.tab === index ? 1.4 : 1
                Behavior on scale { SpringAnimation { spring: 5; damping: 0.55 } }
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }
    }
}
