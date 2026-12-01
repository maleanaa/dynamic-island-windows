import QtQuick

// System (Windows): CPU / RAM / Akku als Punkt-Ringe, Netzwerk, Phone Link (Link to Windows)
Item {
    id: page
    property var host
    readonly property var st: sysinfo.state
    readonly property bool hasBattery: st.battery !== undefined && st.battery >= 0

    function ring(i) {
        if (i === 0) return { label: "CPU", value: (st.cpu || 0) / 100, text: Math.round(st.cpu || 0) + "%" }
        if (i === 1) return { label: "RAM", value: (st.ram || 0) / 100, text: Math.round(st.ram || 0) + "%" }
        if (hasBattery) return { label: st.plugged ? "Akku +" : "Akku", value: st.battery / 100, text: st.battery + "%" }
        return { label: "Netz", value: Math.min(1, (st.down || 0) / 5242880), text: "" }
    }

    function rate(b) {
        if (!b || b < 1024) return Math.round(b || 0) + " B/S"
        if (b < 1048576) return Math.round(b / 1024) + " KB/S"
        return (b / 1048576).toFixed(1) + " MB/S"
    }

    Row {
        id: rings
        x: 2
        y: 4
        spacing: 14
        Repeater {
            model: 3        // statisch, damit die Ringe nicht bei jedem Update neu entstehen
            Column {
                required property int index
                readonly property var modelData: page.ring(index)
                spacing: 8
                DotRing {
                    width: 96
                    height: 96
                    value: modelData.value
                    count: 32
                    dot: 3.4
                    color: page.host.fg
                    offColor: page.host.dim
                    warnColor: page.host.dangerColor
                    warnAbove: index === 2 ? 2 : 0.9
                    DotText {
                        anchors.centerIn: parent
                        text: modelData.text
                        dot: 2.4
                        color: page.host.fg
                        visible: modelData.text !== ""
                    }
                    DotIcon {
                        anchors.centerIn: parent
                        name: "bolt"
                        size: 22
                        color: page.host.fg
                        visible: modelData.text === ""
                    }
                }
                NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: modelData.label; color: page.host.fg2 }
            }
        }
    }

    Column {
        anchors.left: rings.right
        anchors.leftMargin: 22
        anchors.right: parent.right
        y: 6
        spacing: 10

        NLabel { mono: page.host.mono; text: "Netzwerk"; color: page.host.red }
        Row {
            spacing: 8
            NLabel { mono: page.host.mono; text: "Down"; color: page.host.fg3; width: 40 }
            NLabel { mono: page.host.mono; text: page.rate(page.st.down); color: page.host.fg }
        }
        Row {
            spacing: 8
            NLabel { mono: page.host.mono; text: "Up"; color: page.host.fg3; width: 40 }
            NLabel { mono: page.host.mono; text: page.rate(page.st.up); color: page.host.fg }
        }
        Row {
            spacing: 8
            NLabel { mono: page.host.mono; text: "RAM"; color: page.host.fg3; width: 40 }
            NLabel { mono: page.host.mono; text: (page.st.ramUsed || 0) + " / " + (page.st.ramTotal || 0) + " GB"; color: page.host.fg }
        }

        Item { width: 1; height: 4 }
        NLabel { mono: page.host.mono; text: "Handy"; color: page.host.red }
        NLabel {
            width: parent.width
            mono: page.host.mono
            text: page.st.phone && page.st.phone.available
                  ? "Phone Link  ·  Link to Windows"
                  : "Phone Link nicht erkannt"
            color: page.st.phone && page.st.phone.available ? page.host.fg : page.host.fg3
            elide: Text.ElideRight
        }
        NLabel {
            width: parent.width
            mono: page.host.mono
            font.pixelSize: 9
            visible: !(page.st.phone && page.st.phone.available)
            wrapMode: Text.WordWrap
            text: "Installiere die App „Phone Link“ (ehemals Your Phone) aus dem Microsoft Store "
                + "und verknüpfe dort dein Android- oder iPhone-Gerät."
            color: page.host.fg3
        }
        Rectangle {
            width: plLbl.implicitWidth + 22
            height: 24
            radius: 12
            color: plTap.pressed ? page.host.fg : "transparent"
            border.width: 1
            border.color: plHv.hovered ? page.host.fg : page.host.line
            NLabel { id: plLbl; anchors.centerIn: parent; mono: page.host.mono; text: "Öffnen"; color: plTap.pressed ? page.host.bg : page.host.fg }
            HoverHandler { id: plHv; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: plTap; onTapped: sysinfo.openPhone() }
        }
    }
}
