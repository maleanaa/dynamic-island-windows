import QtQuick
import "Icons.js" as D

// Wetter (Nothing-Stil): Punkt-Icons und Punkt-Ziffern
Item {
    id: page
    property var host
    readonly property var wx: weather.data

    Column {
        anchors.centerIn: parent
        spacing: 12
        visible: !page.wx.ok
        DotIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "cloud"; size: 36; color: page.host.fg3 }
        NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: "Wetter wird geladen"; color: page.host.fg2 }
    }

    Item {
        anchors.fill: parent
        visible: page.wx.ok === true

        Row {
            id: main
            x: 4
            y: 4
            spacing: 14
            DotIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: D.weatherName(page.wx.code, page.wx.isDay)
                size: 50
                color: page.host.fg
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                width: 180
                DotText {
                    text: (page.wx.temp !== undefined ? page.wx.temp : "--") + "°"
                    dot: 4.6
                    color: page.host.fg
                    animate: page.host.cfg.dotAnim !== false
                }
                NLabel { mono: page.host.mono; text: page.wx.condition || ""; color: page.host.red; font.pixelSize: 11 }
                NLabel { mono: page.host.mono; text: page.wx.city || ""; color: page.host.fg3; font.pixelSize: 9; elide: Text.ElideRight }
                NLabel {
                    mono: page.host.mono
                    color: page.host.fg3
                    font.pixelSize: 8
                    elide: Text.ElideRight
                    text: "Sonne " + (page.wx.sunrise || "--:--") + "–" + (page.wx.sunset || "--:--")
                        + " · UV " + (page.wx.uv !== undefined && page.wx.uv !== null ? page.wx.uv : "--")
                        + " · AQI " + (page.wx.aqi !== undefined ? page.wx.aqi : "--")
                        + (page.wx.aqiLabel ? " (" + page.wx.aqiLabel + ")" : "")
                        + " · PM2.5 " + (page.wx.pm25 !== undefined ? page.wx.pm25 : "--")
                }
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: 4
            y: 6
            spacing: 6
            Repeater {
                model: [
                    { icon: "temp", label: "Gefühlt", value: (page.wx.feels !== undefined ? page.wx.feels : "--") + "°" },
                    { icon: "drop", label: "Feuchte", value: (page.wx.humidity !== undefined ? page.wx.humidity : "--") + "%" },
                    { icon: "wind", label: "Wind", value: (page.wx.wind !== undefined ? page.wx.wind : "--") + " km/h" }
                ]
                Item {
                    required property var modelData
                    width: 170
                    height: 18
                    DotIcon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 12; color: page.host.fg2 }
                    NLabel { x: 20; anchors.verticalCenter: parent.verticalCenter; mono: page.host.mono; text: modelData.label; color: page.host.fg2; font.pixelSize: 9 }
                    DotText {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.value
                        dot: 1.8
                        color: page.host.fg
                        animate: false
                    }
                }
            }
            // Warnungen als eine Zeile unter den Werten
            Row {
                width: 170
                height: 16
                spacing: 5
                visible: (page.wx.warnings || []).length > 0
                readonly property var first: (page.wx.warnings || [])[0] || ({})
                readonly property color wcol: first.level === "danger" ? page.host.dangerColor : page.host.warnColor
                DotIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: parent.first.icon || "bell"
                    size: 11
                    color: parent.wcol
                }
                NLabel {
                    x: 17
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 17
                    mono: page.host.mono
                    text: (page.wx.warnings || []).map(function (w) { return w.text }).join("  ·  ")
                    color: parent.wcol
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
            }
        }

        // Unten: 5 Tage + nächste Stunden (Regenwahrscheinlichkeit)
        Row {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            height: 70
            spacing: 8

            Rectangle {
                id: dayCard
                width: (parent.width - 8) * 0.56
                height: parent.height
                radius: page.host.cardR(16)
                color: page.host.cardColor(false, 0)
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: page.host.cardHi(0, false) }
                    GradientStop { position: 1.0; color: page.host.cardLo(0, false) }
                }
                border.width: page.host.cardBorderW
                border.color: page.host.line
                property real liftY: 0
                Behavior on liftY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                transform: Translate { y: dayCard.liftY }
                HoverHandler { onHoveredChanged: dayCard.liftY = hovered ? -2.5 : 0 }

                Row {
                    anchors.fill: parent
                    Repeater {
                        model: page.wx.daily || []
                        Item {
                            required property var modelData
                            required property int index
                            width: parent.width / Math.max(1, (page.wx.daily || []).length)
                            height: parent.height
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: modelData.day; color: index === 0 ? page.host.red : page.host.fg2 }
                                DotIcon { anchors.horizontalCenter: parent.horizontalCenter; name: D.weatherName(modelData.code, true); size: 16; color: page.host.fg }
                                DotText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.max + "/" + modelData.min; dot: 1.5; color: page.host.fg2; animate: false }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: hourCard
                width: parent.width - dayCard.width - 8
                height: parent.height
                radius: page.host.cardR(16)
                color: page.host.cardColor(false, 1)
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: page.host.cardHi(1, false) }
                    GradientStop { position: 1.0; color: page.host.cardLo(1, false) }
                }
                border.width: page.host.cardBorderW
                border.color: page.host.line
                property real liftY: 0
                Behavior on liftY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                transform: Translate { y: hourCard.liftY }
                HoverHandler { onHoveredChanged: hourCard.liftY = hovered ? -2.5 : 0 }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    Repeater {
                        model: page.wx.hours || []
                        Item {
                            required property var modelData
                            width: parent.width / Math.max(1, (page.wx.hours || []).length)
                            height: parent.height
                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: modelData.time || ""; color: page.host.fg3; font.pixelSize: 8 }
                                DotIcon { anchors.horizontalCenter: parent.horizontalCenter; name: D.weatherName(modelData.code, modelData.isDay !== false); size: 15; color: page.host.fg }
                                DotText {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: (modelData.precip !== undefined ? modelData.precip : 0) + "%"
                                    dot: 1.6
                                    color: (modelData.precip || 0) >= 60 ? page.host.warnColor : page.host.fg2
                                    animate: false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
