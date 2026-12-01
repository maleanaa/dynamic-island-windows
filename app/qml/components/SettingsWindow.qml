import QtQuick
import QtQuick.Window
import "Designs.js" as Designs

// Einstellungen im Nothing-Stil (Rechtsklick auf die Island)
Window {
    id: sw
    property var host
    width: 480
    height: 760
    minimumWidth: 420
    minimumHeight: 500
    visible: false
    transientParent: null
    title: "Dynamic Island – Einstellungen"
    color: sw.bg

    readonly property var cfg: islandSettings.data
    // Design des Fensters folgt dem aktuellen Island-Design: Akzent aus der Design-Spec
    // (stabil, ohne Cover-Flackern), Helligkeit aus der Design-Schriftfarbe.
    readonly property var dsBase: Designs.get(sw.cfg.design || "nothing")
    readonly property bool nothing: dsBase.key === "nothing"
    readonly property bool light: nothing ? sw.cfg.theme === "light" : Designs.lum(dsBase.fg) > 0.4
    readonly property color bg: light ? "#F2F2F2" : "#000000"
    readonly property color fg: light ? "#0A0A0A" : "#FFFFFF"
    readonly property color fg2: light ? "#5C5C5C" : "#9A9A9A"
    readonly property color line: light ? "#D4D4D4" : "#222222"
    readonly property color dim: light ? "#D0D0D0" : "#262626"
    readonly property color red: {
        var a = sw.dsBase.accent || ""
        if (a === "" || a === "dynamic") {
            a = (sw.dsBase.flow && sw.dsBase.flow.length) ? sw.dsBase.flow[0]
                : (sw.cfg.accent ? sw.cfg.accent : "#D71921")
        }
        return a
    }
    readonly property color danger: light ? "#C62828" : "#ff453a"
    readonly property string mono: host ? host.mono : "Consolas"
    readonly property string uiFont: host ? host.uiFont : ""
    readonly property string ver: {
        var s = updater.state
        return s && s.current ? "v" + s.current : ""
    }
    property bool run: false

    function open() {
        show()
        raise()
        requestActivate()
        run = false
        run = true
    }
    onVisibleChanged: if (!visible) { run = false; cityField.text = ""; weather.clearSearch() }

    // ------------------------------------------------------------ Design-Profile (Liquid Glass & Co.)
    readonly property var profileNames: {
        var p = sw.cfg.profiles
        return p ? Object.keys(p).sort() : []
    }
    function saveProfile() {
        var name = profField.text.trim()
        if (name === "") return
        var c = sw.cfg
        var p = {}
        var old = c.profiles || {}
        for (var k in old) p[k] = old[k]
        p[name] = {
            "design": c.design || "nothing", "theme": c.theme || "dark", "accent": c.accent || "",
            "bgOpacity": c.bgOpacity !== undefined ? c.bgOpacity : 1.0,
            "tintFromCover": c.tintFromCover !== false,
            "glassA": c.glassA || "", "glassB": c.glassB || "",
            "glassFx": c.glassFx !== false, "glassIntensity": c.glassIntensity !== undefined ? c.glassIntensity : 0.7,
            "glassGlow": c.glassGlow !== undefined ? c.glassGlow : 1.0, "glassPulse": c.glassPulse !== false
        }
        islandSettings.set("profiles", p)
        profField.text = ""
    }
    function applyProfile(name) {
        var p = (sw.cfg.profiles || {})[name]
        if (!p) return
        for (var k in p) islandSettings.set(k, p[k])
    }
    function deleteProfile(name) {
        var p = {}
        var old = sw.cfg.profiles || {}
        for (var k in old) if (k !== name) p[k] = old[k]
        islandSettings.set("profiles", p)
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 50
        clip: true
        boundsBehavior: Flickable.OvershootBounds

        Column {
            id: col
            x: 20
            y: 24
            width: sw.width - 40
            spacing: 14

            // ------------------------------------------------ Kopf
            Item {
                width: parent.width
                height: 84
                opacity: sw.run ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 400 } }
                Rectangle {
                    width: 30; height: 3; radius: 1.5
                    color: sw.red
                    anchors.top: parent.top
                }
                Text {
                    x: 0; y: 16
                    text: "Dynamic Island"
                    color: sw.fg
                    font.family: sw.uiFont !== "" ? sw.uiFont : sw.mono
                    font.pixelSize: 25
                    font.weight: Font.Bold
                }
                Row {
                    y: 54
                    spacing: 8
                    Rectangle {
                        width: verTxt.implicitWidth + 18
                        height: 20
                        radius: 10
                        color: Qt.rgba(sw.red.r, sw.red.g, sw.red.b, 0.13)
                        border.width: 1
                        border.color: Qt.rgba(sw.red.r, sw.red.g, sw.red.b, 0.35)
                        NLabel {
                            id: verTxt
                            anchors.centerIn: parent
                            mono: sw.mono
                            text: sw.ver !== "" ? sw.ver : "dev"
                            color: sw.red
                            font.pixelSize: 9
                        }
                    }
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: sw.mono
                        text: "Windows  ·  " + (sw.dsBase.name || "")
                        color: sw.fg2
                        font.pixelSize: 10
                    }
                }
            }

            // ------------------------------------------------ Design
            NCard {
                title: "Design"; order: 1; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                DesignPicker {
                    width: parent.width
                    current: sw.cfg.design || "nothing"
                    textColor: sw.fg
                    subColor: sw.fg2
                    tileColor: Qt.rgba(sw.fg.r, sw.fg.g, sw.fg.b, 0.04)
                    lineColor: sw.line
                    selColor: sw.red
                    onPicked: (key) => islandSettings.set("design", key)
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Das Design ändert Aufbau, Farben, Schrift, Uhr, Icons, Karten und Navigation der Island. "
                        + "Helles Thema, eigene Akzentfarbe und Punkt-Cover gehören zum Nothing-Design. "
                        + "Läuft Musik, nimmt jedes Design etwas aus den fünf Hauptfarben des Covers auf "
                        + "(z. B. Aurora leuchtet im Cover-Farbverlauf, Neon-Röhren, Nothing-Punkt, Retro-Titelleiste)."
                }
                Item {
                    width: parent.width; height: 44
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 3
                        NLabel { mono: sw.mono; text: "Farben vom Musik-Cover"; color: sw.fg }
                        Text { width: parent.width; text: "Design passt sich dem laufenden Cover an"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.tintFromCover !== false
                        onToggled: (v) => islandSettings.set("tintFromCover", v)
                    }
                }
            }

            // ------------------------------------------------ Liquid Glass
            NCard {
                title: "Liquid Glass"; order: 1; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                visible: Designs.isGlass(sw.cfg.design || "nothing")
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Die Glass-Designs zeigen eine fließende, mehrfarbige Glasfläche mit weichen "
                        + "Farbfeldern und Specular-Licht. Die Farben kommen vom Design, vom Musik-Cover "
                        + "oder – wenn unten gesetzt – von deinen eigenen Farben."
                }
                Item {
                    width: parent.width; height: 32
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 2
                        NLabel { mono: sw.mono; text: "Licht-Felder und Schimmer"; color: sw.fg }
                        Text { width: parent.width; text: "Farbfelder, Glanz und pulsender Schein"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.glassFx !== false
                        onToggled: (v) => islandSettings.set("glassFx", v)
                    }
                }
                Item {
                    width: parent.width; height: 32
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 2
                        NLabel { mono: sw.mono; text: "Beat-Puls bei Musik"; color: sw.fg }
                        Text { width: parent.width; text: "Farbfelder atmen leicht im Takt der Wiedergabe"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.glassPulse !== false
                        onToggled: (v) => islandSettings.set("glassPulse", v)
                    }
                }
                NSlider {
                    width: parent.width; mono: sw.mono; fg: sw.fg; dim: sw.dim; accent: sw.red
                    label: "Intensität"; from: 0; to: 1; step: 0.05
                    valueText: Math.round(value * 100) + "%"
                    value: sw.cfg.glassIntensity !== undefined ? sw.cfg.glassIntensity : 0.7
                    onMoved: (v) => islandSettings.set("glassIntensity", v)
                }
                NSlider {
                    width: parent.width; mono: sw.mono; fg: sw.fg; dim: sw.dim; accent: sw.red
                    label: "Glow"; from: 0.3; to: 1.6; step: 0.05
                    valueText: Math.round(value * 100) + "%"
                    value: sw.cfg.glassGlow !== undefined ? sw.cfg.glassGlow : 1.0
                    onMoved: (v) => islandSettings.set("glassGlow", v)
                }
                NLabel { mono: sw.mono; text: "Eigene Farben (optional)"; color: sw.fg }
                Row {
                    width: parent.width; spacing: 10
                    NField {
                        id: glassAField
                        width: (parent.width - 10) / 2; mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        placeholder: "Farbe A  z. B. #7c6cff"
                        Component.onCompleted: glassAField.text = sw.cfg.glassA || ""
                        onTextEdited: glassADebounce.restart()
                        onAccepted: islandSettings.set("glassA", glassAField.text)
                    }
                    NField {
                        id: glassBField
                        width: (parent.width - 10) / 2; mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        placeholder: "Farbe B  z. B. #38bdf8"
                        Component.onCompleted: glassBField.text = sw.cfg.glassB || ""
                        onTextEdited: glassBDebounce.restart()
                        onAccepted: islandSettings.set("glassB", glassBField.text)
                    }
                }
                Timer { id: glassADebounce; interval: 700; onTriggered: islandSettings.set("glassA", glassAField.text) }
                Timer { id: glassBDebounce; interval: 700; onTriggered: islandSettings.set("glassB", glassBField.text) }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Leer = Farben vom Design bzw. Cover. Setzt du beide Felder, fließt die Fläche "
                        + "ruhig zwischen diesen beiden Farben – unabhängig vom Cover."
                }
                NLabel { mono: sw.mono; text: "Design-Profile"; color: sw.fg }
                Row {
                    width: parent.width; spacing: 10
                    NField {
                        id: profField
                        width: parent.width - 110; mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        placeholder: "Profilname, z. B. Fokus"
                        onAccepted: sw.saveProfile()
                    }
                    NButton {
                        width: 100; text: "Speichern"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: sw.saveProfile()
                    }
                }
                Repeater {
                    model: sw.profileNames
                    delegate: Item {
                        required property string modelData
                        width: parent.width; height: 34
                        NLabel {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 170
                            elide: Text.ElideRight
                            mono: sw.mono; text: modelData; color: sw.fg
                        }
                        NButton {
                            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            width: 70; text: "Laden"
                            mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                            onClicked: sw.applyProfile(modelData)
                        }
                        NButton {
                            anchors.right: parent.right; anchors.rightMargin: 78
                            anchors.verticalCenter: parent.verticalCenter
                            width: 70; text: "Löschen"; kind: "danger"
                            mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.danger
                            onClicked: sw.deleteProfile(modelData)
                        }
                    }
                }
                Text {
                    visible: sw.profileNames.length === 0
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Noch keine Profile. Ein Profil merkt sich Design, Farben, Deckkraft und alle Glass-Einstellungen."
                }
            }

            // ------------------------------------------------ Darstellung
            NCard {
                title: "Darstellung"; order: 1; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                NLabel { mono: sw.mono; text: "Thema"; color: sw.fg2 }
                NSegmented {
                    width: parent.width; mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line
                    options: [{ key: "dark", label: "Dunkel" }, { key: "light", label: "Hell" }]
                    current: sw.cfg.theme || "dark"
                    onPicked: (k) => islandSettings.set("theme", k)
                }
                NLabel { mono: sw.mono; text: "Form"; color: sw.fg2 }
                NSegmented {
                    width: parent.width; mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line
                    options: [{ key: "pill", label: "Pille" }, { key: "notch", label: "Notch" }]
                    current: sw.cfg.shape || "pill"
                    onPicked: (k) => islandSettings.set("shape", k)
                }
                NLabel { mono: sw.mono; text: "Akzent"; color: sw.fg2 }
                Row {
                    spacing: 12
                    Repeater {
                        model: ["#D71921", "#FF5A1F", "#FFC800", "#3DDC84", "#3D7BFF", sw.light ? "#0A0A0A" : "#FFFFFF"]
                        Item {
                            required property string modelData
                            readonly property bool sel: (sw.cfg.accent || "#D71921").toLowerCase() === modelData.toLowerCase()
                            width: 30; height: 30
                            Rectangle {
                                anchors.centerIn: parent
                                width: 30; height: 30; radius: 15
                                color: "transparent"
                                border.width: 1
                                border.color: sw.fg
                                opacity: parent.sel ? 1 : 0
                                scale: parent.sel ? 1 : 0.6
                                Behavior on opacity { NumberAnimation { duration: 160 } }
                                Behavior on scale { SpringAnimation { spring: 5; damping: 0.55 } }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 20; height: 20; radius: 10
                                color: modelData
                                border.width: 1
                                border.color: sw.line
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: islandSettings.set("accent", modelData) }
                        }
                    }
                }
                NSlider {
                    width: parent.width; mono: sw.mono; fg: sw.fg; dim: sw.dim; accent: sw.red
                    label: "Größe"; from: 0.8; to: 1.4; step: 0.05
                    value: sw.cfg.scale !== undefined ? sw.cfg.scale : 1.0
                    onMoved: (v) => islandSettings.set("scale", v)
                }
                NSlider {
                    width: parent.width; mono: sw.mono; fg: sw.fg; dim: sw.dim; accent: sw.red
                    label: "Deckkraft"; from: 0.4; to: 1.0
                    value: sw.cfg.bgOpacity !== undefined ? sw.cfg.bgOpacity : 1.0
                    onMoved: (v) => islandSettings.set("bgOpacity", v)
                }
                Item {
                    width: parent.width; height: 32
                    NLabel { anchors.verticalCenter: parent.verticalCenter; mono: sw.mono; text: "Punkt-Animation"; color: sw.fg }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.dotAnim !== false
                        onToggled: (v) => islandSettings.set("dotAnim", v)
                    }
                }
            }

            // ------------------------------------------------ Cover
            NCard {
                title: "Album-Cover"; order: 2; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                NSegmented {
                    width: parent.width; mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line
                    options: [{ key: "dots", label: "Punkte" }, { key: "square", label: "Foto" }, { key: "vinyl", label: "Platte" }]
                    current: sw.cfg.cover || "dots"
                    onPicked: (k) => islandSettings.set("cover", k)
                }
                NothingCover {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 110; height: 110
                    radius: 18
                    mode: sw.cfg.cover || "dots"
                    source: media.state.art || ""
                    spinning: sw.visible
                    fg: sw.fg
                    bg: sw.light ? "#e6e6e6" : "#0d0d0d"
                    accent: sw.red
                }
            }

            // ------------------------------------------------ Verhalten
            NCard {
                title: "Verhalten"; order: 3; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                Item {
                    width: parent.width; height: 44
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 3
                        NLabel { mono: sw.mono; text: "Bei Spielen & Videos ausblenden"; color: sw.fg }
                        Text { width: parent.width; text: "Vollbild-Fenster: per Hover erreichbar"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.hideInMedia !== false
                        onToggled: (v) => islandSettings.set("hideInMedia", v)
                    }
                }
                Item {
                    width: parent.width; height: 32
                    NLabel { anchors.verticalCenter: parent.verticalCenter; mono: sw.mono; text: "24-Stunden-Uhr"; color: sw.fg }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.clock24 !== false
                        onToggled: (v) => islandSettings.set("clock24", v)
                    }
                }
                Item {
                    width: parent.width; height: 32
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 3
                        NLabel { mono: sw.mono; text: "Songtext im Medien-Tab"; color: sw.fg }
                        Text { width: parent.width; text: "Text zum laufenden Titel (LRCLIB)"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.showLyrics !== false
                        onToggled: (v) => islandSettings.set("showLyrics", v)
                    }
                }
                Item {
                    width: parent.width; height: 32
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 3
                        NLabel { mono: sw.mono; text: "Audio-Reaktion"; color: sw.fg }
                        Text { width: parent.width; text: "Fortschrittsbalken als Welle + Glass-Puls nach echtem Pegel"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.audioReactive !== false
                        onToggled: (v) => islandSettings.set("audioReactive", v)
                    }
                }
                NLabel { mono: sw.mono; text: "Island-Taste"; color: sw.fg }
                NField {
                    id: hotkeyField
                    mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                    placeholder: "Strg+Umschalt+Leertaste"
                    Component.onCompleted: hotkeyField.text = sw.cfg.hotkey !== undefined ? sw.cfg.hotkey : "Strg+Umschalt+Leertaste"
                    onTextEdited: hkDebounce.restart()
                    onAccepted: islandSettings.set("hotkey", hotkeyField.text)
                }
                Timer { id: hkDebounce; interval: 700; onTriggered: islandSettings.set("hotkey", hotkeyField.text) }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Island ein-/ausblenden, z. B. Strg+Umschalt+Leertaste. "
                        + "Modifier: Strg, Umschalt, Alt, Win – leer = deaktiviert."
                }
            }

            // ------------------------------------------------ Daueranzeige
            NCard {
                title: "Daueranzeige"; order: 4; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                NSegmented {
                    width: parent.width; mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line
                    options: [{ key: "weather", label: "Zeit+Wetter" }, { key: "time", label: "Nur Zeit" },
                              { key: "school", label: "Stundenplan" }, { key: "schooltime", label: "Plan+Zeit" }]
                    current: sw.cfg.idleView || "weather"
                    onPicked: (k) => islandSettings.set("idleView", k)
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Läuft Musik, zeigt die Island immer die Musik. Stundenplan: laufende oder nächste Stunde, "
                        + "nach Schulschluss die erste Stunde des nächsten Schultags. Ohne Untis-Daten erscheint die Uhr"
                        + (sw.cfg.idleView === "school" ? " mit Wetter." : ".")
                }
            }

            // ------------------------------------------------ Wetter
            NCard {
                title: "Wetter"; order: 5; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                NLabel {
                    mono: sw.mono
                    text: sw.cfg.city ? (sw.cfg.city.name + (sw.cfg.city.country ? ", " + sw.cfg.city.country : "")) : "—"
                    color: sw.fg
                    font.pixelSize: 12
                }
                Rectangle {
                    width: parent.width
                    height: 40
                    radius: 20
                    color: "transparent"
                    border.width: 1
                    border.color: cityField.activeFocus ? sw.red : sw.line
                    Behavior on border.color { ColorAnimation { duration: 180 } }
                    TextInput {
                        id: cityField
                        anchors.left: parent.left; anchors.leftMargin: 18
                        anchors.right: parent.right; anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        color: sw.fg
                        font.family: sw.mono
                        font.pixelSize: 12
                        selectByMouse: true
                        clip: true
                        onTextChanged: debounce.restart()
                        onAccepted: weather.searchCity(text)
                        NLabel {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            mono: sw.mono
                            text: "Stadt suchen"
                            color: sw.fg2
                            visible: !cityField.text && !cityField.activeFocus
                        }
                    }
                    Timer { id: debounce; interval: 350; onTriggered: weather.searchCity(cityField.text) }
                }
                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: weather.searchResults
                        Rectangle {
                            id: res
                            required property var modelData
                            width: parent.width
                            height: 42
                            radius: 14
                            color: rh.hovered ? Qt.rgba(sw.fg.r, sw.fg.g, sw.fg.b, 0.06) : "transparent"
                            border.width: 1
                            border.color: sw.line
                            Column {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                NLabel { mono: sw.mono; text: res.modelData.name; color: sw.fg; font.pixelSize: 11 }
                                Text { text: [res.modelData.region, res.modelData.country].filter(function (s) { return s }).join(", "); color: sw.fg2; font.pixelSize: 10 }
                            }
                            HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                onTapped: {
                                    islandSettings.setCity(res.modelData.name, res.modelData.region, res.modelData.country, res.modelData.lat, res.modelData.lon)
                                    cityField.text = ""
                                    cityField.focus = false
                                    weather.clearSearch()
                                }
                            }
                        }
                    }
                }
            }

            // ------------------------------------------------ Stundenplan (Untis)
            NCard {
                id: untisCard
                title: "Stundenplan  ·  WebUntis"; order: 6; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                property bool edit: false
                readonly property var ust: untis.state || ({})
                readonly property var ucfg: ust.config || ({})
                readonly property bool connected: ust.configured === true
                readonly property bool failed: ust.authFailed === true
                readonly property bool showForm: !connected || edit || failed
                readonly property bool canConnect: (srvField.text.trim() !== "" && userField.text.trim() !== ""
                                                    && (pwField.text !== "" || keyField.text.trim() !== ""))
                                                   || qrField.text.trim().indexOf("untis://") === 0
                // Felder nur beim Öffnen des Formulars vorbelegen (keine Bindung,
                // sonst würde jede Aktualisierung halb Eingetipptes überschreiben)
                function fill() {
                    srvField.text = ucfg.server || "sz-ybbs.webuntis.com"
                    schoolField.text = ucfg.school || ""
                    userField.text = ucfg.user || ""
                }
                onShowFormChanged: if (showForm) fill()
                Component.onCompleted: fill()

                Row {
                    spacing: 10
                    DotIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "untis"
                        size: 16
                        color: untisCard.failed ? sw.danger : sw.fg
                    }
                    Rectangle {
                        width: 8; height: 8; radius: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: !untisCard.connected ? sw.fg2 : untisCard.failed ? sw.danger
                               : (untisCard.ust.ok ? "#3DDC84" : "#FFC800")
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: sw.mono
                        text: !untisCard.connected ? "Nicht verbunden"
                              : untisCard.failed ? "Anmeldung fehlgeschlagen"
                              : (untisCard.ust.ok ? "Verbunden" : "Verbunden  ·  keine Daten")
                        color: untisCard.failed ? sw.danger : sw.fg
                    }
                }
                NLabel {
                    width: parent.width
                    visible: untisCard.connected
                    mono: sw.mono
                    font.pixelSize: 9
                    elide: Text.ElideRight
                    color: sw.fg2
                    text: [untisCard.ucfg.user, untisCard.ucfg.server, untisCard.ucfg.school,
                           untisCard.ucfg.method === "secret" ? "Schlüssel" : ""].filter(function (x) { return x }).join("  ·  ")
                }
                Text {
                    width: parent.width
                    visible: (untisCard.ust.status || "") !== ""
                    text: untisCard.ust.status || ""
                    color: untisCard.failed ? sw.danger : sw.fg2
                    wrapMode: Text.WordWrap
                    font.pixelSize: 11
                    textFormat: Text.PlainText
                }

                Column {
                    width: parent.width
                    spacing: 8
                    visible: untisCard.showForm
                    opacity: untisCard.showForm ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 260 } }

                    NField {
                        id: srvField
                        mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        placeholder: "Server, z. B. sz-ybbs.webuntis.com"
                    }
                    NField {
                        id: schoolField
                        mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        placeholder: "Schule (optional, automatisch)"
                    }
                    NField {
                        id: userField
                        mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        placeholder: "Benutzername"
                    }
                    NField {
                        id: pwField
                        mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        secret: true
                        placeholder: "Passwort"
                    }
                    Text {
                        width: parent.width
                        topPadding: 4
                        text: "Oder – bei Anmeldung über Microsoft/Schulkonto – mit dem Schlüssel aus Profil → Freigaben:"
                        color: sw.fg2
                        wrapMode: Text.WordWrap
                        font.pixelSize: 11
                    }
                    NField {
                        id: keyField
                        mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        secret: true
                        placeholder: "Schlüssel (statt Passwort)"
                    }
                    NField {
                        id: qrField
                        mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                        secret: true
                        placeholder: "oder QR-Link einfügen (untis://…)"
                    }
                }

                Row {
                    spacing: 8
                    NButton {
                        visible: untisCard.showForm
                        kind: "solid"; text: "Verbinden"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        enabledState: untisCard.canConnect
                        onClicked: {
                            untis.configure(srvField.text, schoolField.text, userField.text, pwField.text, keyField.text, qrField.text)
                            pwField.text = ""
                            keyField.text = ""
                            qrField.text = ""
                            untisCard.edit = false
                        }
                    }
                    NButton {
                        visible: untisCard.connected && untisCard.edit
                        text: "Abbrechen"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: untisCard.edit = false
                    }
                    NButton {
                        visible: untisCard.connected && !untisCard.showForm
                        text: "Aktualisieren"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: untis.refresh()
                    }
                    NButton {
                        visible: untisCard.connected && !untisCard.showForm
                        text: "Ändern"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: untisCard.edit = true
                    }
                    NButton {
                        visible: untisCard.connected && !untisCard.edit
                        kind: "danger"; text: "Trennen"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.danger
                        onClicked: untis.disconnectAccount()
                    }
                }

                TextEdit {
                    width: parent.width
                    visible: untisCard.showForm
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.WordWrap
                    color: sw.fg2
                    selectionColor: sw.red
                    font.pixelSize: 11
                    text: "Schlüssel finden: WebUntis im Browser öffnen → unten links auf dein Profil → Reiter „Freigaben“ → "
                        + "bei „Zugriff über Untis Mobile“ auf „Anzeigen“ (evtl. vorher „Aktivieren“). Dort stehen Schule, "
                        + "Benutzer und Schlüssel.\n"
                        + "Zugangsdaten bleiben nur auf diesem PC und gehen ausschließlich an den WebUntis-Server deiner Schule."
                }
            }

            // ------------------------------------------------ Spotify
            NCard {
                title: "Spotify  ·  Gefällt mir"; order: 7; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                Row {
                    spacing: 8
                    Rectangle { width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: spotify.state.connected ? "#1ed760" : sw.fg2 }
                    NLabel { mono: sw.mono; text: spotify.state.connected ? "Verbunden" : "Nicht verbunden"; color: sw.fg; anchors.verticalCenter: parent.verticalCenter }
                }
                Text {
                    width: parent.width
                    visible: (spotify.state.status || "") !== ""
                    text: spotify.state.status || ""
                    color: sw.fg2
                    wrapMode: Text.WordWrap
                    font.pixelSize: 11
                }
                Rectangle {
                    width: parent.width
                    height: 40
                    radius: 20
                    visible: !spotify.state.connected
                    color: "transparent"
                    border.width: 1
                    border.color: clientField.activeFocus ? sw.red : sw.line
                    TextInput {
                        id: clientField
                        anchors.left: parent.left; anchors.leftMargin: 18
                        anchors.right: parent.right; anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        color: sw.fg
                        font.family: sw.mono
                        font.pixelSize: 11
                        selectByMouse: true
                        clip: true
                        text: spotify.state.clientId || ""
                        NLabel {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            mono: sw.mono
                            text: "Client-ID deiner Spotify-App"
                            color: sw.fg2
                            visible: !clientField.text && !clientField.activeFocus
                        }
                    }
                }
                Rectangle {
                    width: spTxt.implicitWidth + 30
                    height: 36
                    radius: 18
                    color: spotify.state.connected ? "transparent" : (spTap.pressed ? Qt.darker(sw.fg, 1.3) : sw.fg)
                    border.width: 1
                    border.color: spotify.state.connected ? sw.danger : sw.fg
                    scale: spTap.pressed ? 0.95 : 1
                    Behavior on scale { SpringAnimation { spring: 6; damping: 0.55 } }
                    NLabel {
                        id: spTxt
                        anchors.centerIn: parent
                        mono: sw.mono
                        text: spotify.state.connected ? "Trennen" : "Mit Spotify verbinden"
                        color: spotify.state.connected ? sw.danger : sw.bg
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        id: spTap
                        onTapped: spotify.state.connected ? spotify.disconnectAccount() : spotify.connectAccount(clientField.text)
                    }
                }
                TextEdit {
                    width: parent.width
                    visible: !spotify.state.connected
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.WordWrap
                    color: sw.fg2
                    selectionColor: sw.red
                    font.pixelSize: 11
                    text: "1. developer.spotify.com/dashboard: App anlegen (Web API).\n"
                        + "2. Redirect-URI: http://127.0.0.1:8898/callback\n"
                        + "3. Client-ID einfügen und verbinden. Spotify verlangt Premium für eigene Apps."
                }
            }

            // ------------------------------------------------ Update
            NCard {
                id: updCard
                title: "Update  ·  GitHub Releases"; order: 8; run: sw.run; mono: sw.mono; fg: sw.fg; line: sw.line; accent: sw.red
                readonly property var ust: updater.state || ({})
                Component.onCompleted: repoField.text = sw.cfg.updateRepo || ""
                Row {
                    spacing: 8
                    DotIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "bolt"
                        size: 16
                        color: ust.updateAvailable ? sw.red : sw.fg
                    }
                    NLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        mono: sw.mono
                        text: ust.updateAvailable ? ("Update: " + (ust.latest || "")) : (ust.checking ? "Prüfe …" : "Aktuell")
                        color: ust.updateAvailable ? sw.red : sw.fg
                    }
                }
                NLabel {
                    mono: sw.mono
                    font.pixelSize: 9
                    color: sw.fg2
                    text: "Installiert " + (ust.current || "") + (ust.latest ? "  ·  Neueste " + ust.latest : "")
                }
                NLabel {
                    width: parent.width
                    mono: sw.mono
                    font.pixelSize: 9
                    color: ust.updateAvailable ? sw.red : sw.fg2
                    elide: Text.ElideRight
                    text: ust.status || ""
                }
                NField {
                    id: repoField
                    mono: sw.mono; fg: sw.fg; fg2: sw.fg2; line: sw.line; accent: sw.red
                    placeholder: "GitHub-Repo: owner/name"
                    onAccepted: {
                        islandSettings.set("updateRepo", repoField.text)
                        updater.checkNow()
                    }
                }
                Item {
                    width: parent.width; height: 32
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 70
                        spacing: 3
                        NLabel { mono: sw.mono; text: "Automatisch prüfen"; color: sw.fg }
                        Text { width: parent.width; text: "Regelmäßig prüfen und neue Versionen automatisch installieren"; color: sw.fg2; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    NToggle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        fg: sw.fg; line: sw.line; accent: sw.red
                        checked: sw.cfg.autoUpdate !== false
                        onToggled: (v) => islandSettings.set("autoUpdate", v)
                    }
                }
                Row {
                    spacing: 8
                    NButton {
                        text: "Repo speichern"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: {
                            islandSettings.set("updateRepo", repoField.text)
                            updater.checkNow()
                        }
                    }
                    NButton {
                        text: "Prüfen"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: updater.checkNow()
                    }
                    NButton {
                        visible: ust.updateAvailable === true
                        kind: "solid"; text: "Installieren"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: updater.applyUpdate()
                    }
                    NButton {
                        visible: ust.updateAvailable === true
                        text: "Release"
                        mono: sw.mono; fg: sw.fg; bg: sw.bg; line: sw.line; accent: sw.red
                        onClicked: updater.openRelease()
                    }
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: sw.fg2
                    font.pixelSize: 11
                    text: "Ist im Release ein Setup (.exe) dabei, öffnet sich ein kleines Fortschrittsfenster und die "
                        + "Island installiert sich selbst neu. Ohne Setup wird das Quell-Archiv geladen und "
                        + "install.ps1 ausgeführt. Das Repo nach dem ersten Release eintragen (z. B. owner/name)."
                }
            }

            // ------------------------------------------------ Beenden
            Rectangle {
                width: parent.width
                height: 46
                radius: 23
                color: qTap.pressed ? sw.danger : "transparent"
                border.width: 1
                border.color: sw.danger
                opacity: sw.run ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 500 } }
                Row {
                    anchors.centerIn: parent
                    spacing: 10
                    DotIcon { name: "power"; size: 14; color: qTap.pressed ? "white" : sw.danger; anchors.verticalCenter: parent.verticalCenter }
                    NLabel { mono: sw.mono; text: "Beenden"; color: qTap.pressed ? "white" : sw.danger; anchors.verticalCenter: parent.verticalCenter }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { id: qTap; onTapped: Qt.quit() }
            }
        }
    }
}
