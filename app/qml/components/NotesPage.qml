import QtQuick

// Windows-Mitteilungen (Nothing-Stil)
Item {
    id: page
    property var host

    function ago(ms) {
        var d = (page.host.now.getTime() - ms) / 1000
        if (d < 60) return "jetzt"
        if (d < 3600) return Math.floor(d / 60) + " min"
        if (d < 86400) return Math.floor(d / 3600) + " h"
        return Qt.formatDateTime(new Date(ms), "dd.MM HH:mm")
    }

    // Zeilenumbrüche/Mehrfach-Leerzeichen entfernen (sonst laufen Karten ineinander)
    function clean(s) { return String(s || "").replace(/\s+/g, " ").trim() }
    function entry(item) {
        return { "nid": item.nid, "app": clean(item.app), "summary": clean(item.summary), "body": clean(item.body),
                 "icon": String(item.icon || ""), "time": item.time }
    }

    ListModel { id: lm }
    Component.onCompleted: {
        var items = notes.items || []
        for (var i = 0; i < items.length; i++) lm.append(page.entry(items[i]))
    }
    Connections {
        target: notes
        function onAdded(item) {
            lm.insert(0, page.entry(item))
            while (lm.count > 40) lm.remove(lm.count - 1)
        }
        function onCleared() { lm.clear() }
        function onRemoved(nid) { for (var i = 0; i < lm.count; i++) if (lm.get(i).nid === nid) { lm.remove(i); return } }
    }

    Item {
        id: head
        width: parent.width
        height: 22
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            DotText { anchors.verticalCenter: parent.verticalCenter; text: String(lm.count); dot: 2; color: page.host.fg }
            NLabel { anchors.verticalCenter: parent.verticalCenter; mono: page.host.mono; text: lm.count === 1 ? "Mitteilung" : "Mitteilungen"; color: page.host.fg2 }
        }
        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: clr.implicitWidth + 22
            height: 22
            radius: 11
            visible: lm.count > 0
            color: clrTap.pressed ? page.host.fg : "transparent"
            border.width: 1
            border.color: clrHover.hovered ? page.host.fg : page.host.line
            Behavior on border.color { ColorAnimation { duration: 150 } }
            NLabel { id: clr; anchors.centerIn: parent; mono: page.host.mono; text: "Alle löschen"; color: clrTap.pressed ? page.host.bg : page.host.fg }
            HoverHandler { id: clrHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: clrTap; onTapped: notes.clear() }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 12
        visible: lm.count === 0
        DotIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "bell"; size: 34; color: page.host.fg3 }
        NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: "Keine Mitteilungen"; color: page.host.fg2 }
    }

    Item { anchors.fill: list; HoverHandler { onHoveredChanged: page.host.wheelLock = hovered && list.contentHeight > list.height } }

    ListView {
        id: list
        anchors.top: head.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        spacing: 6
        model: lm
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        add: Transition { ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
            NumberAnimation { property: "x"; from: -24; to: 0; duration: 380; easing.type: Easing.OutCubic } } }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 200 } }
        // Verschobene Karten immer sauber auf ihren Platz (und voll sichtbar) bringen –
        // sonst bleiben bei schnell aufeinanderfolgenden Mitteilungen Karten halb übereinander hängen
        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: 300; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "opacity"; to: 1; duration: 200 }
        }

        delegate: Rectangle {
            id: card
            required property int nid
            required property string app
            required property string summary
            required property string body
            required property string icon
            required property real time
            width: list.width
            height: Math.max(56, txt.implicitHeight + 20)
            radius: page.host.cardR(14)
            clip: true
            color: page.host.cardColor(cardHover.hovered, card.nid)
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: page.host.cardHi(card.nid, cardHover.hovered) }
                GradientStop { position: 1.0; color: page.host.cardLo(card.nid, cardHover.hovered) }
            }
            border.width: page.host.cardBorderW
            border.color: page.host.line
            property real liftY: 0
            Behavior on liftY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            transform: Translate { y: liftY }

            Rectangle {
                id: dotMark
                x: 12
                y: 14
                width: 6; height: 6; radius: 3
                color: page.host.red
            }
            Column {
                id: txt
                anchors.left: dotMark.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 40
                y: 10
                spacing: 2
                Row {
                    spacing: 8
                    NLabel { mono: page.host.mono; text: card.app; color: page.host.red; font.pixelSize: 9 }
                    NLabel { mono: page.host.mono; text: page.ago(card.time); color: page.host.fg3; font.pixelSize: 9 }
                }
                Text { font.family: page.host.uiFont; width: parent.width; text: card.summary; color: page.host.fg; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText }
                Text { font.family: page.host.uiFont; width: parent.width; text: card.body; visible: card.body !== ""; color: page.host.fg2; font.pixelSize: 11; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText }
            }
            DotButton {
                anchors.right: parent.right
                anchors.rightMargin: 2
                y: 8
                icon: "close"
                size: 9
                color: page.host.fg2
                opacity: cardHover.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
                onClicked: notes.remove(card.nid)
            }
            HoverHandler { id: cardHover; onHoveredChanged: card.liftY = hovered ? -2.5 : 0 }
        }
    }
}
