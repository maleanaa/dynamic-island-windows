import QtQuick

// Stundenplan aus WebUntis im Nothing-Stil: ganze Woche (state.days), heute zuerst,
// vergangene Stunden abgeblendet. state.lessons bleibt der Auswahl-Tag für die
// kompakte Anzeige; hier zählt state.days.
Item {
    id: page
    property var host
    readonly property var st: untis.state
    readonly property var days: (st.days && st.days.length) ? st.days : fallbackDays()
    readonly property bool failed: st.authFailed === true
    readonly property bool needSettings: !st.configured || failed
    readonly property real nowMin: host.now.getHours() * 60 + host.now.getMinutes() + host.now.getSeconds() / 60
    readonly property string todayStr: Qt.formatDate(host.now, "yyyyMMdd")

    // Fallback, falls ein alter State ohne days ankommt: ein Tag aus lessons bauen
    function fallbackDays() {
        var ls = st.lessons || []
        if (!ls.length) return []
        return [{ "date": st.date || "", "label": st.dayLabel || "", "isToday": st.isToday === true, "lessons": ls }]
    }

    // Index der Wochen-Sektion, die beim Öffnen im Blick sein soll (heute, sonst erster Tag)
    readonly property int focusDay: {
        for (var i = 0; i < days.length; i++) if (days[i].isToday === true) return i
        return 0
    }
    // Stunden, die diese Woche noch anstehen (heute: nur die upcoming)
    readonly property int weekRemaining: {
        var n = 0
        for (var d = 0; d < days.length; d++) {
            var ls = days[d].lessons || []
            for (var i = 0; i < ls.length; i++) {
                if (ls[i].state === "cancelled") continue
                if (days[d].isToday === true && ls[i].endMin <= nowMin) continue
                n++
            }
        }
        return n
    }

    function nextIdx(lessons) {
        for (var i = 0; i < lessons.length; i++)
            if (lessons[i].startMin > nowMin) return i
        return -1
    }
    function dayCount(day) {
        var n = 0
        for (var i = 0; i < (day.lessons || []).length; i++)
            if (day.lessons[i].state !== "cancelled") n++
        return n
    }

    function scrollToFocus() {
        if (days.length) list.positionViewAtIndex(focusDay, ListView.Contain)
    }
    onVisibleChanged: if (visible) scrollToFocus()
    onDaysChanged: Qt.callLater(scrollToFocus)

    // ------------------------------------------------------------ nicht eingerichtet / Fehler / leer
    Column {
        anchors.centerIn: parent
        spacing: 12
        visible: !page.st.configured || page.days.length === 0
        width: parent.width - 40

        DotIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "untis"
            size: 34
            color: page.failed ? page.host.dangerColor : page.host.fg3
        }
        NLabel {
            anchors.horizontalCenter: parent.horizontalCenter
            mono: page.host.mono
            text: !page.st.configured ? "Untis verbinden"
                : page.failed ? "Anmeldung fehlgeschlagen"
                : (page.st.ok ? "Keine Stunden in 7 Tagen" : "Stundenplan nicht geladen")
            color: page.failed ? page.host.dangerColor : page.host.fg2
        }
        Text {
            font.family: page.host.uiFont
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            visible: text !== ""
            text: !page.st.configured ? "Anmeldung in den Einstellungen eintragen"
                : page.failed ? "Untis hat die Anmeldung abgelehnt – Details in den Einstellungen"
                : (page.st.status || "")
            color: page.host.fg3
            font.pixelSize: 11
            textFormat: Text.PlainText
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: act.implicitWidth + 24
            height: 24
            radius: 12
            color: actTap.pressed ? page.host.fg : "transparent"
            border.width: 1
            border.color: actHover.hovered ? page.host.fg : page.host.line
            scale: actTap.pressed ? 0.94 : 1
            Behavior on scale { SpringAnimation { spring: 6; damping: 0.55 } }
            NLabel {
                id: act
                anchors.centerIn: parent
                mono: page.host.mono
                text: page.needSettings ? "Einstellungen" : "Erneut laden"
                color: actTap.pressed ? page.host.bg : page.host.fg
            }
            HoverHandler { id: actHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: actTap; onTapped: page.needSettings ? page.host.openSettings() : untis.refresh() }
        }
    }

    // ------------------------------------------------------------ Kopf
    Item {
        id: head
        width: parent.width
        height: 22
        visible: page.days.length > 0
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            DotText {
                anchors.verticalCenter: parent.verticalCenter
                text: "WOCHE"
                dot: 2
                color: page.host.fg
                animate: page.host.dotAnim
            }
            NLabel {
                anchors.verticalCenter: parent.verticalCenter
                mono: page.host.mono
                text: page.weekRemaining + (page.weekRemaining === 1 ? " Stunde" : " Stunden") + " übrig"
                color: page.host.fg2
            }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            visible: !page.st.ok
            Rectangle { width: 5; height: 5; radius: 2.5; color: page.host.dangerColor; anchors.verticalCenter: parent.verticalCenter }
            NLabel { mono: page.host.mono; text: "Offline"; color: page.host.dangerColor; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    Item { anchors.fill: list; HoverHandler { onHoveredChanged: page.host.wheelLock = hovered && list.contentHeight > list.height } }

    // ------------------------------------------------------------ Wochen-Tage
    ListView {
        id: list
        anchors.top: head.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.bottom: parent.bottom
        visible: page.days.length > 0
        clip: true
        spacing: 14
        model: page.days
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: dayItem
            required property var modelData
            required property int index
            readonly property var day: modelData
            readonly property bool dayPast: day.date < page.todayStr
            width: list.width
            height: 26 + dayCol.implicitHeight

            // Tageskopf
            Row {
                y: 0
                spacing: 8
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5; height: 5; radius: 2.5
                    color: day.isToday === true ? page.host.red : page.host.line
                }
                NLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    mono: page.host.mono
                    text: day.label || ""
                    color: day.isToday === true ? page.host.fg : page.host.fg2
                    font.pixelSize: day.isToday === true ? 11 : 10
                }
                NLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    mono: page.host.mono
                    text: page.dayCount(day) + (page.dayCount(day) === 1 ? " Stunde" : " Stunden")
                    color: page.host.fg3
                    font.pixelSize: 9
                }
            }

            Column {
                id: dayCol
                y: 26
                width: parent.width
                spacing: 6
                Repeater {
                    model: dayItem.day.lessons || []
                    delegate: LessonCard {
                        required property var modelData
                        required property int index
                        host: page.host
                        l: modelData
                        dayIsToday: dayItem.day.isToday === true
                        dayPast: dayItem.dayPast
                        nowMin: page.nowMin
                        isNext: index === page.nextIdx(dayItem.day.lessons || [])
                    }
                }
            }
        }
    }

    // Scroll-Anzeige
    Rectangle {
        anchors.right: parent.right
        y: list.y + list.visibleArea.yPosition * list.height
        width: 3
        height: Math.max(20, list.visibleArea.heightRatio * list.height)
        radius: 1.5
        color: page.host.red
        visible: list.visible && list.contentHeight > list.height
        opacity: list.moving ? 1 : 0.45
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
}
