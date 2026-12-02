import QtQuick

// Eine Schulstunde als Karte (aus SchoolPage ausgelagert, für die Wochen-Ansicht).
// dayIsToday/dayPast bestimmen, ob Zeiten als vergangen/aktuell/anstehend gelten.
Rectangle {
    id: card
    property var host
    property var l: ({})
    property bool dayIsToday: false
    property bool dayPast: false
    property real nowMin: 0
    property bool isNext: false        // nächste anstehende Stunde des Tages

    readonly property bool cancelled: l.state === "cancelled"
    readonly property bool changed: l.state === "substitution" || l.state === "changed" || l.state === "partial"
    readonly property string ph: dayPast ? "past" : (!dayIsToday ? "future"
        : (nowMin >= l.endMin ? "past" : (nowMin >= l.startMin ? "current" : "future")))
    readonly property bool current: ph === "current" && !cancelled
    readonly property real frac: current ? (nowMin - l.startMin) / Math.max(1, l.endMin - l.startMin) : 0
    readonly property bool nextUp: dayIsToday && !dayPast && ph === "future" && isNext

    width: parent ? parent.width : 0
    implicitHeight: height
    height: current ? 58 : 48
    radius: host.cardR(14)
    color: host.cardColor(current, card.l.subject)
    // Karten-Verlauf: Clay = eigene Pastell-Kachel, sonst beide Stopps = Kartenfarbe (flach)
    gradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.0; color: card.host.cardHi(card.l.subject, card.current) }
        GradientStop { position: 1.0; color: card.host.cardLo(card.l.subject, card.current) }
    }
    border.width: current && host.nothing ? 1 : host.cardBorderW
    border.color: current ? (host.nothing ? host.fg3 : host.red) : host.line
    opacity: ph === "past" ? 0.38 : 1
    property real liftY: 0
    Behavior on liftY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    transform: Translate { y: card.liftY }
    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 400 } }

    // Uhrzeit
    Column {
        id: times
        x: 16
        y: 10
        spacing: 3
        NLabel { mono: card.host.mono; text: card.l.start; color: card.current ? card.host.fg : card.host.fg2; font.pixelSize: 10 }
        NLabel { mono: card.host.mono; text: card.l.end; color: card.host.fg3; font.pixelSize: 9 }
    }

    // aktueller Punkt
    Rectangle {
        x: times.x + 50
        y: 15
        width: 6; height: 6; radius: 3
        color: card.host.red
        visible: card.current
        SequentialAnimation on opacity {
            running: card.current
            loops: Animation.Infinite
            NumberAnimation { to: 0.25; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }

    // Fach + Details
    Column {
        anchors.left: times.left
        anchors.leftMargin: 66
        anchors.right: tag.left
        anchors.rightMargin: 10
        y: 9
        spacing: 4
        Item {
            width: parent.width
            height: subj.implicitHeight
            Text {
                font.family: card.host.uiFont
                id: subj
                width: parent.width
                text: card.l.subjectLong || card.l.subject
                color: card.cancelled ? card.host.dangerColor : card.host.fg
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.strikeout: card.cancelled
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }
        NLabel {
            width: parent.width
            mono: card.host.mono
            font.pixelSize: 9
            elide: Text.ElideRight
            color: card.changed ? card.host.dangerColor : card.host.fg3
            text: [card.l.room, card.l.teacher, card.l.info].filter(function (x) { return x }).join("  ·  ")
        }
    }

    // Status rechts
    Rectangle {
        id: tag
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 12
        width: tagTxt.implicitWidth + 18
        height: 20
        radius: 10
        readonly property string label: card.cancelled ? "Entfall"
            : card.l.state === "substitution" ? "Vertretung"
            : card.l.state === "changed" ? "Raum"
            : card.l.state === "partial" ? "Teilentfall"
            : card.current ? "Noch " + Math.ceil(card.l.endMin - card.nowMin) + " min"
            : card.nextUp ? "In " + Math.ceil(card.l.startMin - card.nowMin) + " min" : ""
        readonly property bool alert: card.cancelled || card.changed
        visible: label !== ""
        color: alert ? card.host.dangerColor : "transparent"
        border.width: 1
        border.color: alert ? card.host.dangerColor : card.host.line
        NLabel {
            id: tagTxt
            anchors.centerIn: parent
            mono: card.host.mono
            font.pixelSize: 9
            text: tag.label
            color: tag.alert ? "white" : card.host.fg
        }
    }

    // Fortschritt der laufenden Stunde als Punktreihe
    DotBar {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        visible: card.current
        value: card.frac
        count: 48
        dot: 2
        color: card.host.fg
        offColor: card.host.dim
        headColor: card.host.red
    }

    HoverHandler { id: cardHover; onHoveredChanged: card.liftY = hovered ? -2.5 : 0 }
}
