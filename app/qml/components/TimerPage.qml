import QtQuick

// Timer & Pomodoro (Nothing-Stil): großer Countdown, Punkt-Fortschritt, Presets/Steuerung
Item {
    id: page
    property var host
    readonly property var st: timer.state
    property string mode: "timer"                 // Auswahl solange nichts läuft
    readonly property string kind: st.kind === "pomodoro" ? "pomodoro" : (st.phase ? "timer" : mode)
    readonly property bool active: !!st.phase
    readonly property bool running: st.running === true
    readonly property real frac: st.total ? Math.max(0, Math.min(1, 1 - st.remaining / st.total)) : 0
    readonly property string sub: {
        if (st.msg) return st.msg
        var base = st.label || "Bereit"
        if (kind === "pomodoro" && st.cycles > 0) base += "  ·  Runde " + (st.cycles + 1)
        return base
    }

    function mmss(sec) {
        sec = Math.max(0, Math.ceil(sec || 0))
        var m = Math.floor(sec / 60), s = sec % 60
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    // ------------------------------------------------ Modus: Timer | Pomodoro
    NSegmented {
        id: modeSeg
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        width: 210
        height: 30
        options: [{ key: "timer", label: "Timer" }, { key: "pomodoro", label: "Pomodoro" }]
        current: page.kind
        mono: page.host.mono; fg: page.host.fg; bg: page.host.bg; line: page.host.line
        onPicked: (k) => { if (!page.active) page.mode = k }
        opacity: page.active ? 0.4 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    // ------------------------------------------------ Countdown
    Text {
        id: bigTime
        anchors.horizontalCenter: parent.horizontalCenter
        y: 46
        text: page.active ? page.mmss(page.st.remaining) : "--:--"
        color: page.active ? page.host.fg : page.host.fg3
        font.family: page.host.numFont
        font.pixelSize: 46
        font.weight: Font.Bold
        font.letterSpacing: 1
    }
    NLabel {
        id: subLbl
        anchors.horizontalCenter: parent.horizontalCenter
        y: bigTime.y + bigTime.height + 4
        mono: page.host.mono
        text: page.sub
        color: page.st.msg ? page.host.warnColor : page.host.fg2
        font.pixelSize: 11
    }
    DotBar {
        anchors.horizontalCenter: parent.horizontalCenter
        y: subLbl.y + subLbl.height + 8
        width: parent.width - 140
        count: 64
        dot: 2.4
        value: page.frac
        color: page.host.fg
        offColor: page.host.dim
        headColor: page.host.red
        visible: page.active
    }

    // ------------------------------------------------ Steuerung (eine Zeile, je nach Zustand)
    Row {
        id: controls
        anchors.horizontalCenter: parent.horizontalCenter
        y: page.height - 40
        spacing: 8

        // Leerlauf + Timer: Minuten-Presets starten sofort
        Repeater {
            model: (!page.active && page.kind === "timer") ? [5, 15, 25, 45, 60] : []
            NButton {
                required property int modelData
                text: modelData + " min"
                mono: page.host.mono; fg: page.host.fg; bg: page.host.bg
                line: page.host.line; accent: page.host.red
                height: 30; radius: 15
                onClicked: timer.startTimer(modelData)
            }
        }
        // Leerlauf + Pomodoro
        NButton {
            visible: !page.active && page.kind === "pomodoro"
            text: "Fokus starten"
            kind: "solid"
            mono: page.host.mono; fg: page.host.fg; bg: page.host.bg
            line: page.host.line; accent: page.host.red
            height: 30; radius: 15
            onClicked: timer.startPomodoro()
        }
        // Läuft / pausiert
        NButton {
            visible: page.active
            text: page.running ? "Pause" : "Weiter"
            kind: "solid"
            mono: page.host.mono; fg: page.host.fg; bg: page.host.bg
            line: page.host.line; accent: page.host.red
            height: 30; radius: 15
            onClicked: timer.toggle()
        }
        NButton {
            visible: page.active && page.kind === "pomodoro"
            text: "Überspringen"
            mono: page.host.mono; fg: page.host.fg; bg: page.host.bg
            line: page.host.line; accent: page.host.red
            height: 30; radius: 15
            onClicked: timer.skip()
        }
        NButton {
            visible: page.active
            text: "Reset"
            mono: page.host.mono; fg: page.host.fg; bg: page.host.bg
            line: page.host.line; accent: page.host.red
            height: 30; radius: 15
            onClicked: timer.reset()
        }
    }
}
