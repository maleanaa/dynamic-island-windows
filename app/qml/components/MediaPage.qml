import QtQuick

// Medien (Nothing-Stil): Punktraster-Cover, Punkt-Fortschritt, Punkt-Steuerung, Gefällt-mir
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
    readonly property real progY: page.hasSynced ? 100 : (page.hasPlain ? 108 : 92)
    readonly property string curLyric: page.hasSynced ? page.lyricAt(page.livePos, 0) : ""
    readonly property string nextLyric: page.hasSynced ? page.lyricAt(page.livePos, 1) : ""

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
        spacing: 12
        visible: !page.st.available
        DotIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "music"; size: 36; color: page.host.fg3 }
        NLabel { anchors.horizontalCenter: parent.horizontalCenter; mono: page.host.mono; text: "Gerade läuft nichts"; color: page.host.fg2; font.pixelSize: 11 }
    }

    // ------------------------------------------------ Player
    Item {
        anchors.fill: parent
        visible: page.st.available === true

        NothingCover {
            id: cover
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 132
            height: 132
            radius: 20
            source: page.st.art || ""
            mode: page.host.cfg.cover || "dots"
            spinning: page.isPlaying
            fg: page.host.fg
            bg: page.host.light ? "#e9e9e9" : "#0d0d0d"
            accent: page.host.red
        }

        Item {
            anchors.left: cover.right
            anchors.leftMargin: 20
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom

            Row {
                id: srcRow
                y: 4
                spacing: 8
                DotEqualizer { anchors.verticalCenter: parent.verticalCenter; active: page.isPlaying; color: page.host.fg; topColor: page.host.red; dot: 2.2 }
                NLabel { anchors.verticalCenter: parent.verticalCenter; mono: page.host.mono; text: page.st.player || ""; color: page.host.red }
            }

            // Gefällt mir (Spotify)
            DotButton {
                id: like
                anchors.right: parent.right
                anchors.rightMargin: -10
                y: -10
                icon: "heart"
                size: 18
                visible: spotify.state.available === true
                readonly property bool liked: spotify.state.liked === true
                color: liked ? (page.host.nothing ? page.host.red : "#ff4d6d") : page.host.fg3
                ring: page.host.fg
                onLikedChanged: if (liked) pop.restart()
                onClicked: {
                    if (spotify.state.connected) spotify.toggleLike()
                    else page.host.openSettings()
                }
                SequentialAnimation {
                    id: pop
                    NumberAnimation { target: like; property: "scale"; to: 0.6; duration: 90 }
                    NumberAnimation { target: like; property: "scale"; to: 1.25; duration: 200; easing.type: Easing.OutBack; easing.overshoot: 3 }
                    NumberAnimation { target: like; property: "scale"; to: 1; duration: 240; easing.type: Easing.OutCubic }
                }
            }

            Column {
                y: 24
                width: parent.width - (like.visible ? 26 : 0)
                spacing: 4
                MarqueeText {
                    font.family: page.host.uiFont
                    width: parent.width
                    text: page.st.title || ""
                    color: page.host.fg
                    font.pixelSize: 19
                    font.weight: Font.Bold
                }
                NLabel {
                    width: parent.width
                    mono: page.host.mono
                    text: page.st.artist || page.st.album || ""
                    color: page.host.fg2
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            Item {
                x: 0
                y: 66
                width: parent.width - (like.visible ? 26 : 0)
                height: page.hasSynced ? 30 : 36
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
                        color: page.host.red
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

            DotBar {
                id: prog
                y: page.progY
                width: parent.width
                count: Math.max(16, Math.floor(parent.width / 8.2))
                dot: 3.2
                value: page.st.length ? page.livePos / page.st.length : 0
                color: page.host.fg
                offColor: page.host.dim
                headColor: page.host.red
                wave: page.host.cfg.audioReactive !== false && audio.available
                level: audio.level
                seekable: page.st.canSeek === true
                onSeek: (f) => media.seek(f)
            }
            DotText {
                anchors.left: parent.left
                y: page.progY + 16
                dot: 1.7
                text: page.fmt(page.livePos)
                color: page.host.fg2
                animate: false
            }
            DotText {
                anchors.right: parent.right
                y: page.progY + 16
                dot: 1.7
                text: "-" + page.fmt((page.st.length || 0) - page.livePos)
                color: page.host.fg2
                animate: false
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: page.progY + 36
                spacing: 16
                DotButton { icon: "prev"; size: 18; color: page.host.fg; anchors.verticalCenter: parent.verticalCenter; onClicked: media.previous() }
                DotButton { icon: page.isPlaying ? "pause" : "play"; size: 26; color: page.host.fg; anchors.verticalCenter: parent.verticalCenter; onClicked: media.playPause() }
                DotButton { icon: "next"; size: 18; color: page.host.fg; anchors.verticalCenter: parent.verticalCenter; onClicked: media.next() }
            }
        }
    }
}
