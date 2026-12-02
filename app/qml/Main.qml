import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "components"
import "components/DotIcons.js" as D
import "components/Designs.js" as Designs

// Dynamic Island für Windows – Clay Edition
Window {
    id: win
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.NoDropShadowWindowHint
    color: "transparent"
    title: "Dynamic Island"

    // ================================================================ Clay Design System
    readonly property var cfg: islandSettings.data
    // Einzige Designidentität: Clay. Cover-Palette wird als Akzent-/Kartenfarbe verwendet;
    // die Covergrafik selbst bleibt unverändert.
    readonly property string coverKey: (cfg.tintFromCover !== false && hasPlayer && media.state.palette && media.state.palette.length)
        ? Array.prototype.join.call(media.state.palette, ",") : ""
    readonly property var coverPal: coverKey !== "" ? coverKey.split(",") : []
    readonly property bool coverOn: coverPal.length > 0
    readonly property var dsBase: Designs.get("clay")
    readonly property var ds: Designs.withCover(dsBase, coverPal)
    readonly property bool coverFlow: ds.flow !== undefined && ds.flow.length >= 2
    readonly property bool nothing: false
    readonly property bool light: false
    readonly property color designAccent: coverOn ? ds.accent : (cfg.accent ? cfg.accent : ds.accent)
    // Clay: Akzentfarbe folgt bei aktiver Wiedergabe der Cover-Palette
    readonly property color red: nothing ? (coverOn ? (light ? Designs.darken(ds.accent, 0.2) : ds.accent)
        : (cfg.accent ? cfg.accent : "#D71921")) : designAccent
    readonly property color accent: red
    readonly property color bg: light ? "#F2F2F2" : (ds.solid === "tonal" ? Designs.mix("#141218", red, 0.2) : ds.solid)
    readonly property color fg: light ? "#0A0A0A" : (nothing ? "#FFFFFF" : ds.fg)
    readonly property color fg2: light ? "#5C5C5C" : (nothing ? "#A0A0A0" : Qt.rgba(fg.r, fg.g, fg.b, ds.fg2a))
    readonly property color fg3: light ? "#A3A3A3" : (nothing ? "#555555" : Qt.rgba(fg.r, fg.g, fg.b, ds.fg3a))
    readonly property color dim: light ? "#D2D2D2" : (nothing ? "#262626" : Qt.rgba(fg.r, fg.g, fg.b, 0.16))
    readonly property color line: light ? "#D6D6D6" : (nothing ? "#222222"
        : (ds.line !== "transparent" ? ds.line : Qt.rgba(fg.r, fg.g, fg.b, 0.12)))
    readonly property color rim: nothing ? (coverOn ? ds.rim : line) : (ds.rimWidth > 0 ? ds.rim : "transparent")
    readonly property color onAccent: Designs.onColor(red)
    readonly property color okColor: nothing ? fg : ds.ok
    readonly property color warnColor: nothing ? red : ds.warn
    readonly property color dangerColor: nothing ? red : ds.danger
    readonly property string mono: nothing ? (monoFont.status === FontLoader.Ready ? monoFont.name : "Consolas")
        : (ds.labelFont.length ? pickFont(ds.labelFont) : uiFont)
    // Schriften: die erste vorhandene aus der Kette des Designs (installierte und mitgeladene Schriften)
    readonly property int fontsLoaded: monoFont.status + fl2.status + fl3.status + fl4.status + fl5.status + fl6.status + fl7.status
        + fl8.status + fl9.status + fl10.status + fl11.status + fl12.status + fl13.status
    function pickFont(chain) {
        var tick = fontsLoaded          // neu auswerten, sobald eine Schrift geladen ist
        var list = Array.isArray(chain) ? chain : (chain ? [chain] : [])
        if (list.length === 0) return Qt.application.font.family
        var have = Qt.fontFamilies()
        for (var i = 0; i < list.length; i++)
            if (have.indexOf(list[i]) >= 0) return list[i]
        return Qt.application.font.family
    }
    readonly property string uiFont: pickFont(ds.font)
    readonly property string numFont: ds.numFont.length ? pickFont(ds.numFont) : uiFont
    // Karten: Nothing = feine Kante ohne Fläche, andere Designs laut Designs.js.
    // Clay (cardClay): jede Karte eine eigene Pastell-Kachel aus cardTints (seed = Zahl oder Text-Hash).
    function cardSeed(v) {
        var n = 0
        if (typeof v === "number") n = Math.floor(Math.abs(v))
        else { var s = String(v === undefined || v === null ? "" : v); for (var i = 0; i < s.length; i++) n = (n * 31 + s.charCodeAt(i)) >>> 0 }
        return n
    }
    function cardTint(seed) {
        var ts = ds.cardTints
        if (ts && ts.length) return ts[cardSeed(seed) % ts.length]
        return ds.cardColor !== "" ? ds.cardColor : "#888888"
    }
    function cardColor(hovered, seed) {
        if (nothing) return hovered ? Qt.rgba(fg.r, fg.g, fg.b, 0.05) : "transparent"
        if (ds.cardClay === true) return hovered ? Designs.mix(cardTint(seed), "#ffffff", 0.45) : cardTint(seed)
        if (ds.cardColor === "tonal") return Qt.rgba(red.r, red.g, red.b, hovered ? ds.cardHoverAlpha : ds.cardAlpha)
        if (ds.cardColor !== "") return hovered ? ds.cardHover : ds.cardColor
        return Qt.rgba(fg.r, fg.g, fg.b, hovered ? ds.cardHoverAlpha : ds.cardAlpha)
    }
    // Karten-Verlauf (oben hell, unten warmer Schattenton). Ohne cardClay liefern beide
    // Stopps die Kartenfarbe -> der Verlauf wirkt wie die bisherige flache Fläche.
    function cardHi(seed, hovered) {
        return ds.cardClay === true ? Designs.mix(cardTint(seed), "#ffffff", hovered ? 0.62 : 0.38)
                                    : cardColor(hovered, seed)
    }
    function cardLo(seed, hovered) {
        return ds.cardClay === true ? Designs.mix(cardTint(seed), ds.shadowColor !== "" ? ds.shadowColor : "#000000", hovered ? 0.08 : 0.18)
                                    : cardColor(hovered, seed)
    }
    readonly property real cardBorderW: nothing ? 1 : ds.cardBorder
    function cardR(base) { return nothing ? base : ds.cardRadius * base / 14 }
    // Clay: Island quetscht sich beim Drüberfahren wie Knete
    property real sqx: 1
    property real sqy: 1
    // gedrückt halten: tieferes Aushöhlen als beim Hover
    property real pressK: 0
    Behavior on pressK { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    SequentialAnimation {
        id: squishAnim
        ParallelAnimation {
            NumberAnimation { target: win; property: "sqx"; to: 1.05; duration: 110; easing.type: Easing.OutQuad }
            NumberAnimation { target: win; property: "sqy"; to: 0.9; duration: 110; easing.type: Easing.OutQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: win; property: "sqx"; to: 1; duration: 640; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "sqy"; to: 1; duration: 640; easing.type: Easing.OutCubic }
        }
    }

    // Einblend-Animation: ein Punkt fällt von oben herunter
    // und wird zur immer breiter werdenden Bar
    property bool introing: false
    property real introY: 0
    property real introSX: 1
    property real introSY: 1
    property real iSx0: 0.12
    property real iSy0: 0.7
    property bool prevShown: false

    function startIntro() {
        var d = Math.min(30, Math.max(18, bodyH * 0.72))
        iSx0 = d / Math.max(1, bodyW)
        iSy0 = d / Math.max(1, bodyH)
        introing = true
        dy = 0
        introY = -(bodyH + 60)
        introSX = iSx0
        introSY = iSy0
        introAnim.restart()
    }
    onShownChanged: {
        if (shown && !prevShown) startIntro()
        else if (!shown) {
            introAnim.stop()
            introing = false
            introY = 0
            introSX = 1
            introSY = 1
        }
        prevShown = shown
    }
    SequentialAnimation {
        id: introAnim
        NumberAnimation { target: win; property: "introY"; to: 0; duration: 240; easing.type: Easing.InQuad }
        ParallelAnimation {
            NumberAnimation { target: win; property: "introSX"; to: 1; duration: 560; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "introSY"; to: 1; duration: 400; easing.type: Easing.OutCubic }
        }
        ScriptAction { script: { win.introing = false; win.introY = 0; win.introSX = 1; win.introSY = 1 } }
    }
    Component.onCompleted: if (shown) startIntro()

    readonly property real uiScale: cfg.scale !== undefined ? Math.max(0.6, Math.min(1.6, cfg.scale)) : 1.0
    readonly property bool notch: false
    readonly property bool dotAnim: cfg.dotAnim !== false

    FontLoader { id: monoFont; source: Qt.resolvedUrl("../fonts/SpaceMono-Regular.ttf") }
    FontLoader { id: fl2; source: Qt.resolvedUrl("../fonts/RobotoFlex.ttf") }
    FontLoader { id: fl3; source: Qt.resolvedUrl("../fonts/SpaceGrotesk.ttf") }
    FontLoader { id: fl4; source: Qt.resolvedUrl("../fonts/Orbitron.ttf") }
    FontLoader { id: fl5; source: Qt.resolvedUrl("../fonts/Manrope.ttf") }
    FontLoader { id: fl6; source: Qt.resolvedUrl("../fonts/Nunito.ttf") }
    FontLoader { id: fl7; source: Qt.resolvedUrl("../fonts/Literata.ttf") }
    FontLoader { id: fl8; source: Qt.resolvedUrl("../fonts/PressStart2P.ttf") }
    FontLoader { id: fl9; source: Qt.resolvedUrl("../fonts/Rajdhani.ttf") }
    FontLoader { id: fl10; source: Qt.resolvedUrl("../fonts/NixieOne.ttf") }
    FontLoader { id: fl11; source: Qt.resolvedUrl("../fonts/Caveat.ttf") }
    FontLoader { id: fl12; source: Qt.resolvedUrl("../fonts/Bangers.ttf") }
    FontLoader { id: fl13; source: Qt.resolvedUrl("../fonts/Fredoka.ttf") }
    FontLoader { source: Qt.resolvedUrl("../fonts/RobotoFlex.ttf") }

    property date now: new Date()
    readonly property string hhmm: Qt.formatTime(now, cfg.clock24 === false ? "h:mm" : "HH:mm")
    Timer { interval: 1000; repeat: true; running: true; onTriggered: win.now = new Date() }
    readonly property var wx: weather.data

    // Daueranzeige (Einstellungen): weather = Zeit + Wetter, time = nur Zeit,
    // school = Stundenplan, schooltime = Stundenplan + Zeit. Läuft Musik, wird immer Musik gezeigt.
    readonly property string idleView: cfg.idleView ? cfg.idleView : "weather"
    readonly property bool wantSchool: idleView === "school" || idleView === "schooltime"
    readonly property bool schoolClock: idleView === "schooltime"
    readonly property bool idleWeather: idleView === "weather" || idleView === "school"

    // Untis: laufende bzw. nächste Stunde; nach Schulschluss die erste Stunde des nächsten Schultags
    readonly property var school: {
        if (!wantSchool) return null
        var st = untis.state
        if (!st || !st.ok) return null
        var ls = st.lessons || []
        var m = now.getHours() * 60 + now.getMinutes() + now.getSeconds() / 60
        var day = String(st.dayLabel || "").split(",")[0]
        for (var i = 0; i < ls.length; i++) {
            var l = ls[i]
            if (l.state === "cancelled") continue
            var base = { "subject": l.subject, "room": l.room, "state": l.state, "start": l.start, "day": day, "min": 0, "frac": 0 }
            if (!st.isToday) { base.kind = "day"; return base }
            if (m >= l.startMin && m < l.endMin) {
                base.kind = "now"; base.min = Math.ceil(l.endMin - m)
                base.frac = (m - l.startMin) / Math.max(1, l.endMin - l.startMin)
                return base
            }
            if (l.startMin > m) { base.kind = "next"; base.min = Math.ceil(l.startMin - m); return base }
        }
        return null
    }
    property var lastSchool: ({ "kind": "next", "subject": "", "room": "", "state": "normal", "start": "", "day": "", "min": 0, "frac": 0 })
    onSchoolChanged: if (school) lastSchool = school
    // Cover-Wechsel (neuer Song): Island einmal durchkneten
    onCoverKeyChanged: if (coverKey !== "" && shown) squishAnim.restart()

    // ================================================================ Zustand
    readonly property bool playing: media.state.status === "Playing"
    readonly property bool hasPlayer: media.state.available === true
    readonly property bool overlapped: wm.overlapped
    readonly property bool fullscreen: wm.fullscreen

    property bool expanded: false
    property bool revealed: false
    property var banner: null
    property int tab: 0
    readonly property int tabCount: 6
    property bool wheelLock: false
    onTabChanged: wheelLock = false

    readonly property string fullscreenKind: wm.fullscreenKind
    readonly property bool fullscreenGone: fullscreen && cfg.hideInMedia !== false
                                           && (fullscreenKind === "game" || fullscreenKind === "video")
    readonly property bool canHide: overlapped || fullscreen
    readonly property string mode: fullscreenGone ? "gone"
        : (canHide && !revealed && !expanded) ? "hidden"
        : expanded ? "expanded"
        : banner ? "banner"
        : playing ? "music" : school ? "school" : "idle"
    readonly property bool shown: mode !== "hidden" && mode !== "gone"
    readonly property string sizeMode: shown ? mode : (playing ? "music" : (school ? "school" : "idle"))
    onFullscreenGoneChanged: if (fullscreenGone) { expanded = false; banner = null; revealed = false }

    // ================================================================ Geometrie
    readonly property var sizes: ({
        "idle":     Qt.size(idleWeather ? 244 : 140, 38),
        "music":    Qt.size(392, 38),
        "school":   Qt.size(schoolClock ? 496 : 396, 38),
        "banner":   Qt.size(460, 84),
        // Platz für Navigationsleiste (Material), großen Titel (One UI) bzw. Leiste links (Fluent)
        "expanded": Qt.size(568 + (ds.layout === "rail" ? 64 : 0),
                            292 + (ds.layout === "bottomnav" ? 58 : (ds.layout === "bigtitle" ? 44 : (ds.layout === "window" ? 26 : 0))))
    })
    readonly property real targetW: sizes[sizeMode].width
    readonly property real targetH: sizes[sizeMode].height

    property real bodyW: targetW
    property real bodyH: targetH
    Behavior on bodyW { SpringAnimation { spring: 3.0; damping: 0.55; epsilon: 0.2 } }
    Behavior on bodyH { SpringAnimation { spring: win.notch ? 2.5 : 3.2; damping: win.notch ? 0.45 : 0.5; mass: win.notch ? 1.15 : 1.0; epsilon: 0.2 } }

    readonly property real hideOffset: shown ? 0 : -(bodyH + 40)
    property real dy: hideOffset
    Behavior on dy { enabled: !win.introing; NumberAnimation { duration: 340; easing.type: win.shown ? Easing.OutCubic : Easing.InCubic } }
    readonly property bool settledHidden: !shown && dy <= hideOffset + 0.5

    // Platz für Schatten (Notch: mehr bei hartem Schatten / Leuchten)
    readonly property real pad: notch ? ((ds.shadow === "hard" || ds.shadow === "glow" || ds.squish || coverFlow) && !nothing ? 12 : 4) : 26
    readonly property real gap: notch ? 0 : 10
    readonly property real flare: notch ? Math.min(14, bodyH * 0.4) : 0
    // Design-Radius (Fluent/Neo-Brutal eckiger, -1 = wie bisher)
    readonly property real designR: (sizeMode === "expanded" ? ds.radiusX : ds.radius) >= 0
        ? (sizeMode === "expanded" ? ds.radiusX : ds.radius) : 999
    readonly property real bottomR: notch ? Math.min(bodyH / 2, sizeMode === "expanded" ? 34 : 22, designR)
                                          : Math.min(bodyH / 2, sizeMode === "expanded" ? 34 : 19, designR)

    // Fenstergröße folgt der Island als "Hülle": sofort größer, verzögert kleiner (kein Flackern)
    function wantW() { return Math.ceil(((targetW * 1.06) + 2 * 16 + 2 * pad) * uiScale / 2) * 2 }
    function wantH() { return Math.ceil(((targetH * 1.10) + pad + gap) * uiScale) }
    property int envW: wantW()
    property int envH: wantH()
    function updateEnvelope() {
        envW = Math.max(envW, wantW())
        envH = Math.max(envH, wantH())
        shrink.restart()
    }
    Timer { id: shrink; interval: 900; onTriggered: { win.envW = win.wantW(); win.envH = win.wantH() } }
    onTargetWChanged: updateEnvelope()
    onTargetHChanged: updateEnvelope()
    onUiScaleChanged: updateEnvelope()
    onNotchChanged: updateEnvelope()

    width: envW
    height: envH
    readonly property rect scr: wm.screenRect
    x: scr.x + Math.round((scr.width - width) / 2)
    y: scr.y
    visible: !(mode === "gone" || settledHidden)

    readonly property real cx: width / 2 / uiScale
    readonly property real topY: gap + dy

    // ================================================================ Logik
    readonly property bool pointerInside: islandHover.hovered || wm.cursorTop
    // gedrückt halten: Knete wird tiefer ausgehöhlt (pressK 0..1)
    readonly property bool bodyPressed: tapL.pressed || tapR.pressed
    onBodyPressedChanged: pressK = bodyPressed ? 1 : 0
    onPointerInsideChanged: {
        if (pointerInside) {
            leaveTimer.stop()
            collapseTimer.stop()
            if (canHide && !fullscreenGone) revealed = true
        } else {
            leaveTimer.restart()
            if (expanded) collapseTimer.restart()
        }
    }
    Timer { id: leaveTimer; interval: 200; onTriggered: if (!win.pointerInside && !win.expanded) win.revealed = false }
    Timer { id: collapseTimer; interval: 1800; onTriggered: if (!win.pointerInside) win.collapse() }
    onActiveChanged: if (!active && expanded) collapse()

    function openSettings() { settingsWindow.open() }
    function expand() {
        if (wm.focusCursor) wm.focusCursor()   // Island auf den Bildschirm des Mauszeigers holen
        if (banner) { tab = banner.kind === "untis" ? 4 : (banner.kind === "timer" ? 5 : 2); banner = null }
        else tab = (playing || hasPlayer) ? 0 : 1
        expanded = true
        win.requestActivate()
        keys.forceActiveFocus()
    }
    function collapse() { expanded = false; if (!pointerInside) leaveTimer.restart() }
    // Globaler Hotkey: Island auf den Maus-Bildschirm holen und ein-/ausklappen
    function hotkeyToggle() {
        if (wm.focusCursor) wm.focusCursor()
        if (!win.shown) { win.revealed = true; return }
        if (win.expanded) win.collapse()
        else win.expand()
    }
    function nextTab() { tab = (tab + 1) % tabCount }
    function prevTab() { tab = (tab + tabCount - 1) % tabCount }

    property real wheelAcc: 0
    function wheelTab(ev) {
        wheelAcc += ev.angleDelta.y !== 0 ? ev.angleDelta.y : -ev.angleDelta.x
        if (wheelAcc >= 90) { prevTab(); wheelAcc = 0 }
        else if (wheelAcc <= -90) { nextTab(); wheelAcc = 0 }
    }

    function showBanner(b) {
        if (!shown || expanded) return
        banner = b
        bannerTimer.restart()
    }
    Timer { id: bannerTimer; interval: 5000; onTriggered: { if (islandHover.hovered) restart(); else win.banner = null } }
    Connections {
        target: notes
        function onAdded(item) { win.showBanner({ "app": item.app, "summary": item.summary, "body": item.body, "icon": item.icon, "count": item.count }) }
    }
    // Untis: Entfall / Vertretung / Raumänderung als Banner
    Connections {
        target: untis
        function onChanged(item) {
            win.showBanner({ "kind": "untis", "app": "Untis", "summary": item.summary, "body": item.body,
                             "icon": "", "dot": "untis", "count": 0 })
        }
    }
    // Timer/Pomodoro: Phasenwechsel als Banner
    Connections {
        target: timer
        function onAlert() {
            var st = timer.state || {}
            win.showBanner({ "app": "Timer", "summary": st.msg || (st.label || "Timer"),
                             "body": "", "icon": "", "dot": "timer", "count": 0, "kind": "timer" })
        }
    }
    // Globaler Hotkey (Strg+Umschalt+Leertaste u. ä.)
    Connections {
        target: hotkey
        function onTriggered() { win.hotkeyToggle() }
    }
    // Update: Toast in der Island, wenn ein neuer GitHub-Release da ist
    Connections {
        target: updater
        function onUpdateAvailable(item) {
            win.showBanner({
                "app": "Update",
                "summary": "Update verfügbar",
                "body": "Dynamic Island " + (item.version || ""),
                "icon": "",
                "dot": "bolt",
                "count": 0,
                "kind": "update",
                "url": item.url || ""
            })
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: (e) => {
            if (!win.expanded) return
            if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) { win.nextTab(); e.accepted = true }
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) { win.prevTab(); e.accepted = true }
            else if (e.key === Qt.Key_Escape) { win.collapse(); e.accepted = true }
            else if (e.key === Qt.Key_Space && win.tab === 0) { media.playPause(); e.accepted = true }
        }
    }

    // ================================================================ Darstellung
    Item {
        id: island
        width: win.width / win.uiScale
        height: win.height / win.uiScale
        scale: win.uiScale
        transformOrigin: Item.TopLeft
        y: win.introY
        transform: Scale { origin.x: win.cx; origin.y: win.topY
            xScale: win.introSX; yScale: win.introSY }

        NothingBackground {
            anchors.fill: parent
            notch: win.notch
            cx: win.cx
            topY: win.topY
            w: win.bodyW
            h: win.bodyH
            rf: win.flare
            rb: win.bottomR
            fill: win.bg
            edge: win.rim
            edgeW: win.nothing ? 1 : Math.max(1, win.ds.rimWidth)
            gradTop: win.light ? "" : win.ds.gradTop
            gradBottom: win.light ? "" : win.ds.gradBottom
            gloss: win.ds.gloss
            animGrad: win.ds.animGrad
            gradAlt1: win.ds.gradAlt1
            gradAlt2: win.ds.gradAlt2
            split: win.ds.split === true
            flowColors: win.light ? [] : (win.ds.flow !== undefined ? win.ds.flow : [])
            shadowMode: win.ds.shadow
            shape: win.ds.shape
            transform: Scale { origin.x: win.cx; origin.y: win.topY
                xScale: win.sqx * (1 + 0.05 * win.pressK); yScale: win.sqy * (1 - 0.07 * win.pressK) }
            shadowColor: win.ds.shadowColor
            fillOpacity: win.cfg.bgOpacity !== undefined ? win.cfg.bgOpacity : 1.0
            glowBoost: win.cfg.glassGlow !== undefined ? win.cfg.glassGlow : 1.0
        }

        Item {
            id: body
            x: win.cx - win.bodyW / 2
            y: win.topY
            width: win.bodyW
            height: win.bodyH
            clip: true
            // Neon: Inhalt leuchtet; Aero: feiner Textschatten
            layer.enabled: win.ds.contentFx !== ""
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: win.ds.fxColor !== "" ? win.ds.fxColor : "#000000"
                shadowOpacity: win.ds.contentFx === "glow" ? 0.6 : 0.55
                shadowBlur: win.ds.contentFx === "glow" ? 0.45 : 0.3
                shadowVerticalOffset: win.ds.contentFx === "glow" ? 0 : 1
            }

            transform: Scale { origin.x: win.bodyW / 2; origin.y: 0
                xScale: win.sqx * (1 + 0.05 * win.pressK); yScale: win.sqy * (1 - 0.07 * win.pressK) }
            // Spezial-Effekt des Designs (Clay, Chrome, Vaporwave, HUD, Holz, Kreide, Comic, Live-Wetter …)
            IslandFx {
                anchors.fill: parent
                z: -1
                kind: (win.ds.fx === "glass" && win.cfg.glassFx === false) ? "" : win.ds.fx
                fg: win.fg
                accent: win.red
                sunTop: win.ds.sunTop
                accent2: win.ds.accent2 ? win.ds.accent2 : win.red
                logoMark: win.ds.logoMark ? Qt.resolvedUrl("components/" + win.ds.logoMark) : ""
                sunBottom: win.ds.sunBottom
                blobs: (win.ds.flow !== undefined && win.ds.flow.length) ? win.ds.flow : []
                strength: win.cfg.glassIntensity !== undefined ? win.cfg.glassIntensity : 0.7
                pulse: win.cfg.glassPulse !== false && win.cfg.audioReactive !== false
                level: audio.level
                weatherCode: win.wx.code !== undefined ? win.wx.code : 0
                isDay: win.wx.isDay !== false
                running: win.visible
            }

            HoverHandler { id: islandHover }
            // Clay: beim Aufklappen einmal durchkneten
            Connections {
                target: win
                function onExpandedChanged() { if (win.expanded && win.ds.squish) squishAnim.restart() }
            }
            TapHandler { id: tapL; acceptedButtons: Qt.LeftButton; enabled: !win.expanded; onTapped: win.expand() }
            TapHandler { id: tapR; acceptedButtons: Qt.RightButton; onTapped: win.openSettings() }
            WheelHandler {
                enabled: win.expanded && !win.wheelLock
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (ev) => win.wheelTab(ev)
            }

            // ---------------------------------------------- Kompakt: Uhr (+ Wetter)
            // Aufbau je nach Design (ds.compact): plain | chips (Material) | badge (One UI)
            // | taskbar (Fluent: Uhrzeit über Datum) | box (Neo-Brutal: Uhr in Box)
            Morph {
                id: idleBox
                active: win.sizeMode === "idle"
                anchors.horizontalCenter: parent.horizontalCenter
                y: (win.bodyH - height) / 2
                width: win.sizes["idle"].width
                height: 38
                readonly property string cv: win.ds.compact
                readonly property bool swap: (cv === "badge" || cv === "taskbar") && win.idleWeather

                // Material: Uhr und Wetter in Tonal-Chips
                Rectangle {
                    visible: idleBox.cv === "chips"
                    x: idleClock.x - 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: idleClock.width + 20
                    height: 28
                    radius: 14
                    color: Qt.rgba(win.red.r, win.red.g, win.red.b, 0.30)
                }
                Rectangle {
                    visible: idleBox.cv === "chips" && win.idleWeather
                    x: idleWx.x - 9
                    anchors.verticalCenter: parent.verticalCenter
                    width: idleWx.width + 18
                    height: 28
                    radius: 14
                    color: Qt.rgba(win.red.r, win.red.g, win.red.b, 0.16)
                }
                // IndyBot: Roboter-Logo in der Mitte (nur Zeit: links), schwebt leicht auf und ab,
                // dahinter ein Schein, der langsam zwischen Orange und Blau wechselt
                Item {
                    id: botLogo
                    visible: idleBox.cv === "bot" && !!win.ds.logo
                    width: 26
                    height: 26
                    x: win.idleWeather ? (idleBox.width - width) / 2 : 14
                    y: (idleBox.height - height) / 2 + bob
                    property real bob: 0
                    property real swing: 0
                    SequentialAnimation on bob {
                        running: botLogo.visible && win.shown
                        loops: Animation.Infinite
                        NumberAnimation { from: -1.2; to: 1.2; duration: 1500; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.2; to: -1.2; duration: 1500; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on swing {
                        running: botLogo.visible && win.shown
                        loops: Animation.Infinite
                        NumberAnimation { from: 0; to: 1; duration: 2600; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1; to: 0; duration: 2600; easing.type: Easing.InOutSine }
                    }
                    readonly property color c1: win.red
                    readonly property color c2: win.ds.accent2 ? win.ds.accent2 : win.red
                    Rectangle {
                        anchors.centerIn: parent
                        width: 34
                        height: 34
                        radius: 17
                        scale: 0.86 + 0.14 * botLogo.swing
                        color: Qt.rgba(botLogo.c1.r + (botLogo.c2.r - botLogo.c1.r) * botLogo.swing,
                                       botLogo.c1.g + (botLogo.c2.g - botLogo.c1.g) * botLogo.swing,
                                       botLogo.c1.b + (botLogo.c2.b - botLogo.c1.b) * botLogo.swing, 0.24)
                    }
                    Image {
                        anchors.fill: parent
                        source: win.ds.logo ? Qt.resolvedUrl("components/" + win.ds.logo) : ""
                        sourceSize: Qt.size(64, 64)
                        smooth: true
                        mipmap: true
                        asynchronous: true
                    }
                }
                // Neo-Brutal: Uhr in dunkler Box
                Rectangle {
                    visible: idleBox.cv === "box"
                    x: idleClock.x - 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: idleClock.width + 16
                    height: 26
                    radius: 4
                    color: win.fg
                    rotation: win.ds.tilt
                }
                // Clay (dome): Uhr & Wetter in vertiefter Kapsel – oben Schlagschatten,
                // unten helle Kante, wie in weiche Knete gedrückt
                Rectangle {
                    visible: idleBox.cv === "dome"
                    anchors.centerIn: parent
                    width: idleBox.width - 8
                    height: 30
                    radius: 15
                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.rgba(win.fg.r, win.fg.g, win.fg.b, 0.18) }
                        GradientStop { position: 0.5; color: Qt.rgba(win.fg.r, win.fg.g, win.fg.b, 0.07) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.12) }
                    }
                    border.width: 1
                    border.color: Qt.rgba(win.fg.r, win.fg.g, win.fg.b, 0.10)
                }

                DotText {
                    id: idleClock
                    // nur Zeit: mittig; mit Wetter links (bzw. rechts bei One UI)
                    x: !win.idleWeather ? (idleBox.width - width) / 2 + (idleBox.cv === "bot" ? 12 : 0)
                       : (idleBox.swap ? idleBox.width - width - 18 : (idleBox.cv === "dome" ? 26 : (idleBox.cv === "chips" || idleBox.cv === "box" ? 22 : 20)))
                    Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !(idleBox.cv === "taskbar" && win.idleWeather)
                    text: win.hhmm
                    cursor: true
                    dot: win.ds.clockSize > 15 ? 2.6 : 2.3
                    color: idleBox.cv === "box" ? win.bg : win.fg
                    rotation: idleBox.cv === "box" ? win.ds.tilt : 0
                    highlight: win.now.getSeconds() % 2 === 0 ? [2] : []
                    highlightColor: win.red
                    animate: win.dotAnim
                }
                // Fluent: Uhrzeit über Datum wie in der Windows-Taskleiste
                Column {
                    visible: idleBox.cv === "taskbar" && win.idleWeather
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -1
                    Text {
                        anchors.right: parent.right
                        text: win.hhmm
                        color: win.fg
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        font.family: win.numFont
                    }
                    Text {
                        anchors.right: parent.right
                        text: Qt.formatDate(win.now, "dd.MM.yyyy")
                        color: win.fg2
                        font.pixelSize: 10
                        font.family: win.uiFont
                    }
                }
                Row {
                    id: idleWx
                    anchors.right: idleBox.swap ? undefined : parent.right
                    anchors.rightMargin: 18
                    anchors.left: idleBox.swap ? parent.left : undefined
                    anchors.leftMargin: idleBox.cv === "badge" ? 6 : 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    opacity: win.idleWeather ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    // One UI: Wetter-Icon im farbigen Kreis
                    Item {
                        width: idleBox.cv === "badge" ? 28 : 16
                        height: width
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            visible: idleBox.cv === "badge"
                            color: win.red
                        }
                        DotIcon {
                            anchors.centerIn: parent
                            name: D.weather(win.wx.code, win.wx.isDay)
                            size: idleBox.cv === "badge" ? 15 : 16
                            color: idleBox.cv === "badge" ? win.onAccent : win.fg
                        }
                    }
                    DotText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.wx.ok ? win.wx.temp + "°" : "--°"
                        dot: idleBox.cv === "badge" ? 2.6 : 2.3
                        color: win.fg
                        animate: win.dotAnim
                    }
                }
            }

            // ---------------------------------------------- Kompakt: Musik
            Morph {
                active: win.sizeMode === "music"
                anchors.horizontalCenter: parent.horizontalCenter
                y: (win.bodyH - height) / 2
                width: win.sizes["music"].width
                height: 38

                NothingCover {
                    id: miniCover
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 8
                    source: media.state.art || ""
                    mode: (win.cfg.cover || "dots") === "vinyl" ? "vinyl" : "square"
                    spinning: win.playing
                    fg: win.fg
                    bg: win.bg
                    accent: win.red
                }
                MarqueeText {
                    anchors.left: miniCover.right
                    anchors.leftMargin: 10
                    anchors.right: miniClock.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: (media.state.title || "") + (media.state.artist ? "  /  " + media.state.artist : "")
                    color: win.fg
                    font.family: win.mono
                    font.pixelSize: 11
                    font.letterSpacing: 0.6
                    font.capitalization: Font.AllUppercase
                }
                DotText {
                    id: miniClock
                    anchors.right: eq.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.hhmm
                    cursor: true
                    dot: 1.7
                    color: win.fg2
                    animate: win.dotAnim
                }
                DotEqualizer {
                    id: eq
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    active: win.playing
                    color: win.fg
                    topColor: win.red
                    dot: 2.4
                }
            }

            // ---------------------------------------------- Kompakt: Schulstunde (Untis)
            Morph {
                id: schoolView
                active: win.sizeMode === "school"
                anchors.horizontalCenter: parent.horizontalCenter
                y: (win.bodyH - height) / 2
                width: win.sizes["school"].width
                height: 38
                readonly property var sc: win.school ? win.school : win.lastSchool
                readonly property bool alert: sc.state === "substitution" || sc.state === "changed" || sc.state === "partial"
                // Minuten bis/seit … oder (weit weg / nächster Schultag) die Uhrzeit
                readonly property bool byMin: sc.kind === "now" || (sc.kind === "next" && sc.min <= 90)

                Row {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9
                    // Stundenplan + Zeit: Punkt-Uhr vorne
                    DotText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: win.schoolClock
                        text: win.hhmm
                        cursor: true
                        dot: 2.3
                        color: win.fg
                        highlight: win.now.getSeconds() % 2 === 0 ? [2] : []
                        highlightColor: win.red
                        animate: win.dotAnim
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: win.schoolClock
                        width: 1
                        height: 16
                        color: win.line
                    }
                    DotIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "untis"
                        size: 15
                        color: schoolView.alert ? win.warnColor : win.fg
                    }
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: win.mono
                        text: schoolView.sc.kind === "now" ? "Jetzt" : schoolView.sc.kind === "day" ? schoolView.sc.day : "Nächste"
                        color: win.fg3
                        font.pixelSize: 9
                    }
                    DotText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(schoolView.sc.subject || "").toUpperCase().substring(0, 4)
                        dot: 2.2
                        color: schoolView.alert ? win.warnColor : win.fg
                        animate: win.dotAnim
                    }
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: win.mono
                        text: schoolView.sc.room || ""
                        visible: text !== ""
                        color: win.fg2
                        width: Math.min(implicitWidth, 56)
                        elide: Text.ElideRight
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: win.mono
                        text: schoolView.sc.kind === "now" ? "Noch" : schoolView.byMin ? "In" : "Um"
                        color: win.fg3
                        font.pixelSize: 9
                    }
                    DotText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: schoolView.byMin ? String(schoolView.sc.min) : String(schoolView.sc.start || "")
                        dot: 2.2
                        color: win.fg
                        animate: win.dotAnim
                    }
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: win.mono
                        visible: schoolView.byMin
                        text: "min"
                        color: win.fg3
                        font.pixelSize: 9
                    }
                    // Fortschritt der laufenden Stunde als Punkt-Ring
                    DotRing {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 22
                        count: 14
                        dot: 2.2
                        value: schoolView.sc.kind === "now" ? schoolView.sc.frac : 0
                        color: win.fg
                        offColor: win.dim
                        warnColor: win.red
                        warnAbove: 0.92
                    }
                }
            }

            // ---------------------------------------------- Banner
            Morph {
                id: bannerView
                active: win.sizeMode === "banner"
                anchors.horizontalCenter: parent.horizontalCenter
                y: (win.bodyH - height) / 2
                width: win.sizes["banner"].width
                height: 84
                delayIn: 140
                property var b: win.banner ? win.banner : bannerView.lastBanner
                property var lastBanner: ({})
                Connections { target: win; function onBannerChanged() { if (win.banner) bannerView.lastBanner = win.banner } }
                TapHandler {
                    enabled: bannerView.active
                    acceptedButtons: Qt.LeftButton
                    onTapped: {
                        if (bannerView.b && bannerView.b.kind === "update" && updater) updater.openRelease()
                        else if (bannerView.b && bannerView.b.kind === "timer") { win.tab = 5; win.banner = null; win.expand() }
                    }
                }

                Rectangle {
                    id: bIcon
                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 44
                    radius: 22
                    color: "transparent"
                    border.width: 1
                    border.color: win.line
                    Image {
                        anchors.centerIn: parent
                        width: 26; height: 26
                        source: bannerView.b.icon || ""
                        sourceSize: Qt.size(52, 52)
                        visible: (bannerView.b.icon || "") !== ""
                    }
                    DotIcon {
                        anchors.centerIn: parent
                        name: bannerView.b.dot || "bell"
                        size: 20
                        color: win.fg
                        visible: (bannerView.b.icon || "") === ""
                    }
                    SequentialAnimation on scale {
                        running: bannerView.active
                        NumberAnimation { from: 0.3; to: 1; duration: 620; easing.type: Easing.OutCubic }
                    }
                }
                Column {
                    anchors.left: bIcon.right
                    anchors.leftMargin: 14
                    anchors.right: bCount.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    NLabel { mono: win.mono; text: bannerView.b.app || ""; color: win.red; font.pixelSize: 9 }
                    Text { font.family: win.uiFont; width: parent.width; text: String(bannerView.b.summary || "").replace(/\s+/g, " ").trim(); color: win.fg; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText }
                    Text { font.family: win.uiFont; width: parent.width; text: String(bannerView.b.body || "").replace(/\s+/g, " ").trim(); color: win.fg2; font.pixelSize: 12; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText }
                }
                DotText {
                    id: bCount
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: (bannerView.b.count || 0) > 1 ? String(bannerView.b.count) : ""
                    dot: 2.6
                    color: win.fg
                }
            }

            // ---------------------------------------------- Aufgeklappt
            Morph {
                active: win.sizeMode === "expanded"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: win.sizes["expanded"].width
                height: win.sizes["expanded"].height
                delayIn: 120
                hiddenScale: 0.94
                ExpandedView { anchors.fill: parent; host: win }
            }
        }
    }

    SettingsWindow {
        id: settingsWindow
        host: win
    }
    UpdateWindow {
        host: win
    }
}
