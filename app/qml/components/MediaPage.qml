import QtQuick

// Clay-Medienplayer: großzügiges Cover, klare Typohierarchie,
// audio-reaktiver Fortschritt, Songtext und plastische Transport-Kapsel
Item {
    id: page
    property var host
    readonly property var st: media.state
    readonly property bool isPlaying: st.status === "Playing"
    property real livePos: 0

    readonly property var ly: lyrics.state
    readonly property var lyLines: ly.lines || []
    readonly property bool lyEnabled: page.host.cfg.showLyrics !== false
    readonly property bool hasSynced: page.lyEnabled && ly.synced === true && page.lyLines.length > 0
    readonly property bool hasPlain: page.lyEnabled && ly.synced !== true && (ly.plain || "") !== ""
    readonly property bool hasLyrics: page.hasSynced || page.hasPlain
    readonly property real progY: page.hasSynced ? 102 : (page.hasPlain ? 110 : 94)
    readonly property string curLyric: page.hasSynced ? page.lyricAt(page.livePos, 0) : ""
    readonly property string nextLyric: page.hasSynced ? page.lyricAt(page.livePos, 1) : ""
    // Akzentfarbe aus dem Cover (wechselt sanft mit dem Song)
    readonly property color accent: st.accent || page.host.red

    function lyricAt(pos, ahead) {
        var lines = page.lyLines
        if (!lines || !lines.length) return ""
        var idx = -1
        for (var i = 0; i < lines.length; i++) {
            if (lines[i].t <= pos) idx = i
            else break
        }
        if (idx < 0) idx = 0
        idx = Math.min(lines.length - 1, idx + (ahead ? 1 : 0))
        return lines[idx] ? (lines[idx].text || "") : ""
    }

    function fmt(s) {
        if (!s || s < 0 || !isFinite(s)) return "0:00"
        s = Math.floor(s)
        var m = Math.floor(s / 60), r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }
    function updatePos() {
        var p = st.position || 0
        if (isPlaying && st.positionTs) p += (Date.now() - st.positionTs) / 1000
        livePos = st.length ? Math.min(p, st.length) : p
    }
    Timer { interval: 250; repeat: true; running: page.visible; triggeredOnStart: true; onTriggered: page.updatePos() }

    // ------------------------------------------------ nichts läuft
    Column {
        anchors.centerIn: parent
        spacing: 14
        visible: !page.st.available
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 84; height: 84
            Rectangle {
                anchors.centerIn: parent
                width: 64; height: 64; radius: 32
                color: "transparent"
                border.width: 1.5
                border.color: page.host.fg3
                opacity: 0.5
            }
            DotIcon { anchors.centerIn: parent; name: "music"; size: 30; color: page.host.fg3 }
        }
        NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: "Gerade läuft nichts"; color: page.host.fg3; font.pixelSize: 11 }
        NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: "Musik oder Video starten"; color: page.host.fg3; font.pixelSize: 9; opacity: 0.7 }
    }

    // ------------------------------------------------ Player
    Item {
        anchors.fill: parent
        visible: page.st.available === true

        // ---- Cover mit Akzent-Glow ----
        Item {
            id: coverWrap
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: 148
            height: 148

            // weicher Akzent-Schein hinter dem Cover ( Cover-farben )
            Rectangle {
                anchors.centerIn: parent
                width: 168; height: 168; radius: 40
                color: page.accent
                opacity: 0.14
                scale: page.isPlaying ? 1.06 : 1.0
                Behavior on scale { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 156; height: 156; radius: 34
                color: page.accent
                opacity: 0.10
            }
            // dünner Akzent-Ring um den Cover
            Rectangle {
                anchors.centerIn: parent
                width: 150; height: 150; radius: 26
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(page.accent.r, page.accent.g, page.accent.b, 0.35)
            }

            NothingCover {
                id: cover
                anchors.centerIn: parent
                width: 140
                height: 140
                radius: 24
                source: page.st.art || ""
                mode: page.host.cfg.cover || "dots"
                spinning: page.isPlaying
                fg: page.host.fg
                bg: page.host.bg
                accent: page.accent
            }
        }

        // ================================================================ rechte Spalte
        Item {
            anchors.left: coverWrap.right
            anchors.leftMargin: 22
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width - coverWrap.width - 22

            // --- Kopfzeile: Equalizer + Player + Like ---
            Row {
                id: srcRow
                y: 2
                spacing: 8
                width: parent.width
                DotEqualizer { anchors.verticalCenter: parent.verticalCenter; active: page.isPlaying; color: page.host.fg; topColor: page.accent; dot: 2.4 }
                NLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    mono: page.host.mono
                    text: (page.st.player || "") + (page.st.album ? "  ·  " + page.st.album : "")
                    color: page.host.fg3
                    font.pixelSize: 9
                    elide: Text.ElideRight
                    width: parent.width - 60
                }
            }

            // Gefällt mir (Spotify)
            DotButton {
                id: like
                anchors.right: parent.right
                anchors.rightMargin: -10
                y: -8
                icon: "heart"
                size: 17
                visible: spotify.state.available === true
                readonly property bool liked: spotify.state.liked === true
                color: liked ? (page.host.nothing ? page.accent : "#ff4d6d") : page.host.fg3
                ring: page.accent
                onLikedChanged: if (liked) pop.restart()
                onClicked: {
                    if (spotify.state.connected) spotify.toggleLike()
                    else page.host.openSettings()
                }
                SequentialAnimation {
                    id: pop
                    NumberAnimation { target: like; property: "scale"; to: 0.6; duration: 90 }
                    NumberAnimation { target: like; property: "scale"; to: 1.2; duration: 260; easing.type: Easing.OutCubic }
                    NumberAnimation { target: like; property: "scale"; to: 1; duration: 240; easing.type: Easing.OutCubic }
                }
            }

            // --- Titel & Interpret ---
            Column {
                y: 22
                width: parent.width - (like.visible ? 26 : 0)
                spacing: 3
                MarqueeText {
                    font.family: page.host.uiFont
                    width: parent.width
                    text: page.st.title || ""
                    color: page.host.fg
                    font.pixelSize: 21
                    font.weight: Font.Bold
                }
                NLabel {
                    width: parent.width
                    mono: page.host.mono
                    text: page.st.artist || ""
                    color: page.accent
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }

            // --- Songtext ---
            Item {
                x: 0
                y: 64
                width: parent.width - (like.visible ? 26 : 0)
                height: page.hasSynced ? 30 : 34
                visible: page.hasLyrics
                clip: true
                Column {
                    id: lyricCol
                    width: parent.width
                    spacing: 3
                    visible: page.hasSynced
                    NLabel {
                        width: parent.width
                        mono: page.host.mono
                        text: page.curLyric
                        color: page.accent
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                    NLabel {
                        width: parent.width
                        mono: page.host.mono
                        text: page.nextLyric
                        color: page.host.fg3
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        visible: text !== ""
                    }
                }
                Text {
                    id: plainTxt
                    visible: page.hasPlain
                    width: parent.width
                    height: parent.height
                    text: page.ly.plain || ""
                    color: page.host.fg2
                    font.family: page.host.uiFont
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }

            // --- Fortschritt (Welle, audio-reactiv) ---
            DotBar {
                id: prog
                visible: true
                y: page.progY
                width: parent.width - (like.visible ? 26 : 0)
                count: Math.max(16, Math.floor((parent.width - (like.visible ? 26 : 0)) / 8.2))
                dot: 3.2
                value: page.st.length ? page.livePos / page.st.length : 0
                color: page.host.fg
                offColor: page.host.dim
                headColor: page.accent
                wave: page.host.cfg.audioReactive !== false && audio.available
                level: audio.level
                seekable: page.st.canSeek === true
                onSeek: (f) => media.seek(f)
            }
            DotText {
                anchors.left: parent.left
                y: page.progY + 15
                dot: 1.7
                text: page.fmt(page.livePos)
                color: page.host.fg3
                animate: false
            }
            DotText {
                anchors.right: parent.right
                y: page.progY + 15
                dot: 1.7
                text: "-" + page.fmt((page.st.length || 0) - page.livePos)
                color: page.host.fg3
                animate: false
            }

            // --- Transport: Clay-Pill ---
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                y: page.progY + 33
                width: ctrlRow.width + 26
                height: ctrlRow.height + 12

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: page.host.cardHi("transport", false) }
                        GradientStop { position: 1.0; color: page.host.cardLo("transport", false) }
                    }
                    border.width: 1
                    border.color: Qt.rgba(page.accent.r, page.accent.g, page.accent.b, 0.24)
                }
                // dezenter Akzent-Glow am Pills-Inneren
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.7
                    height: parent.height * 0.55
                    radius: height / 2
                    color: page.accent
                    opacity: page.isPlaying ? 0.07 : 0.03
                    Behavior on opacity { NumberAnimation { duration: 600 } }
                }

                Row {
                    id: ctrlRow
                    anchors.centerIn: parent
                    spacing: 18
                    DotButton { icon: "prev"; size: 18; color: page.host.fg2; anchors.verticalCenter: parent.verticalCenter; onClicked: media.previous() }
                    DotButton {
                        icon: page.isPlaying ? "pause" : "play"
                        size: 24
                        color: page.host.fg
                        ring: page.accent
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: media.playPause()
                    }
                    DotButton { icon: "next"; size: 18; color: page.host.fg2; anchors.verticalCenter: parent.verticalCenter; onClicked: media.next() }
                }
            }
        }
    }
}
