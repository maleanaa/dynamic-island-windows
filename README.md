# Dynamic Island für Windows

Eine **Dynamic Island für Windows 10 und 11** – schwebende Overlay-Leiste mit 34 wählbaren Designs, von Nothing OS über Material You bis zu animierten Liquid-Glass-Varianten. Optional im Nothing-Stil: Punkt-Matrix-Uhr, Tiefschwarz oder Hellgrau, Monospace-Labels in Großbuchstaben.

**Downloads und Updates gibt es auf der [Releases-Seite](https://github.com/maleanaa/dynamic-island-windows/releases).** Die App prüft neue Releases von selbst und installiert sie im Hintergrund (Einstellungen → Update).

## Installation

**Empfohlen – fertiges Setup:**

1. Auf der [Releases-Seite](https://github.com/maleanaa/dynamic-island-windows/releases) die `DynamicIsland-Setup.exe` herunterladen.
2. Ausführen – Installation pro Benutzer, Autostart und Startmenü werden eingerichtet, die Island startet danach von selbst.

**Alternative – aus dem Quellcode:**

1. Ordner entpacken bzw. klonen.
2. **`Installieren.bat`** doppelklicken.

Das Script erledigt alles:

- installiert Python 3.12 über `winget`, falls nötig
- legt eine eigene Umgebung in `%LOCALAPPDATA%\DynamicIsland` an
- installiert PySide6, psutil und die Windows-Medien-API (`winrt`)
- lädt die Schrift Space Mono
- richtet Autostart und einen Startmenü-Eintrag ein
- startet die Island

Entfernen: `Deinstallieren.bat`.

## Bedienung

| Aktion | Was passiert |
|---|---|
| Linksklick | Aufklappen |
| Mausrad / Pfeiltasten | Tabs: Medien, Wetter, Mitteilungen, System, Stundenplan, Timer |
| Globaler Hotkey | Island ein-/ausblenden (Standard: Strg+Umschalt+Leertaste, änderbar in den Einstellungen) |
| Leertaste (Medien) | Play/Pause |
| Esc / Klick daneben | Zuklappen |
| Rechtsklick | Einstellungen |

## Design-Elemente

- **Punkt-Uhr:** Der Doppelpunkt blinkt im Sekundentakt rot. Ändert sich eine Ziffer, rieseln die Punkte zur neuen Ziffer um. Das lässt sich unter „Punkt-Animation“ abschalten.
- **Punkt-Icons:** Wetter, Steuerung und Tabs sind aus 9×9 Punkten gebaut. Play und Pause morphen ineinander.
- **Cover-Stile:**
  - **Punkte:** das Cover als Halbton-Raster, die Punkte wachsen von der Mitte nach außen
  - **Foto:** das Cover als abgerundetes Bild
  - **Platte:** die drehende Schallplatte
- **Thema:** Dunkel (Schwarz) oder Hell, dazu wählbare Akzentfarbe. Standard ist Nothing-Rot.
- **Form:** schwebende Pille oder Notch an der oberen Kante.

## Funktionen

- **Medien:** Alles, was im Windows-Medien-Overlay erscheint, also Spotify, YouTube im Browser, Apple Music, VLC usw. Mit Cover, Fortschritt zum Spulen, Steuerung, Spotify-„Gefällt mir“ und Songtexten über LRCLIB im Medien-Tab.
- **Mitteilungen:** Die Island liest neue Windows-Mitteilungen aus der Mitteilungs-Datenbank von Windows mit, nur lesend und ohne Admin-Rechte. Sie erscheinen als Banner und im Tab.
  - Sollen sie **nur** in der Island erscheinen, schalte in Windows **„Nicht stören“** ein. Die Mitteilungen landen dann weiter in der Datenbank, Windows zeigt aber keine eigenen Popups mehr.
- **System:** CPU, RAM und Akku als Punkt-Ringe, dazu Netzwerk-Geschwindigkeit. Mit **Windows Phone Link (Link to Windows)** auch Status und Basis-Aktionen fürs Handy.
- **Audio-Reaktion:** die Island misst den System-Audiopegel (WASAPI-Loopback) – der Wellen-Fortschritt im Medien-Tab und die Glas-Effekte bewegen sich mit der Musik. Abschalten: Einstellungen → Verhalten → *Audio-Reaktion*.
- **Version:** die installierte Version steht in den Headern der aufgeklappten Ansicht und im Einstellungsfenster.
- **Stundenplan:** dein Wochenplan aus WebUntis, siehe unten.
- **Timer & Pomodoro:** Tab mit Countdown (5–60 min auf Knopfdruck) und Pomodoro-Modus (25/5, alle 4. Runde 15 min Pause). Phasenwechsel kommen als Banner.
- **Wetter:** Open-Meteo mit stündlicher Regenwahrscheinlichkeit, Sonnenzeiten, UV, AQI/PM2,5 und Wetterwarnungen. Stadt per Suche wählbar.
- **Update:** prüft GitHub-Releases für dein Repo (`owner/name` in den Einstellungen). Ist ein Setup (`.exe`) im Release, zeigt die Island ein Fortschrittsfenster und installiert sich selbst neu; sonst wird das Quell-Archiv + `install.ps1` genutzt.
- **Multi-Monitor:** Die Island liegt auf dem Bildschirm, auf dem sie ausgelöst wird – Maus an den oberen Rand oder der globale Hotkey holen sie auf den jeweiligen Monitor.
- **Auto-Hide:**
  - Überdeckt ein Fenster die Island, verschwindet sie. Mit der Maus ganz oben in der Mitte holst du sie zurück.
  - Bei Spielen und Videos im Vollbild bleibt sie komplett weg. Spiele erkennt sie an Exklusiv-Vollbild, Steam- und Epic-Ordnern und bekannten Emulatoren. Videos erkennt sie an Video-Playern und an Browsern im Vollbild, die gerade abspielen.

## Designs

Unter Einstellungen → **Design** wählst du aus 34 Designs. Die ersten drei stehen als Kacheln da, der Pfeil darunter klappt die übrigen als scrollbare Liste auf. Jede Kachel zeigt eine kleine Vorschau der Island. Alle Funktionen gibt es in jedem Design. Die Designs unterscheiden sich nicht nur in Farben und Schrift, sondern auch im Aufbau:

| Design | Kleine Island | Aufgeklappt | Fläche |
|---|---|---|---|
| iOS 26 | Uhr links, Wetter rechts | Uhr oben, Tab-Kapsel oben rechts | Schwarz, Glas oder Liquid Glass |
| Nothing | Punkt-Matrix-Uhr | Punkt-Icons, roter Punkt unter dem Tab | Schwarz mit feiner Kante |
| Material You | Uhr und Wetter in Farb-Chips | großer Seitentitel, Navigationsleiste mit Beschriftung unten | dunkel, mit der Cover-Farbe getönt |
| One UI | Wetter im farbigen Kreis links, fette Uhr rechts | riesiger Titel, Text-Tabs darunter | Schwarz, graue Karten mit großen Rundungen |
| Fluent | Wetter links, Uhrzeit über Datum wie in der Taskleiste | Navigationsleiste links mit Akzentbalken | Mica-Grau, eckiger, feine Kante |
| Neo-Brutal | Uhr in schräger schwarzer Box | Tabs in Kästen | Gelb, dicke schwarze Kante, harter Schatten |
| Frutiger Aero | Uhr links, Wetter rechts | glänzende Tab-Blase | Himmelblau mit Glanzlicht und Textschatten |
| Neon | Uhr in Orbitron, flackert ab und zu wie eine Leuchtröhre | leuchtende Tab-Linie | Violett-Schwarz, Magenta-Kante, Inhalt leuchtet cyan |
| LCD | 7-Segment-Ziffern mit schwach sichtbaren Geister-Segmenten | Tabs als dunkle Kästen | grün-graues Taschenrechner-LCD |
| Braun | analoge Uhr mit orangem Sekundenzeiger | oranger Punkt unter dem Tab | Creme, Helvetica, weiße Karten |
| E-Ink | Uhr in Serifenschrift | Seiten blättern ohne Gleiten, mit kurzem Schwarz-Weiß-Blitz | Papier, dünne schwarze Kante |
| Aurora | Uhr links, Wetter rechts | Tab-Kapsel | Verlauf wandert langsam zwischen Violett, Pink und Grün, **mit Musik in den fünf Cover-Farben** |
| Clay | **Knete-Leiste unten**, Pastell-Kacheln als Karten | **Sockelleiste knetet beim Tabwechsel**, leise Kapsel mit Uhr + Wetter | Pastell-Lila mit Licht oben und Schatten unten, **Tag/Nacht-Färbung, Wetter-Reaktion, atmet mit der Musik** |
| Chrome | fette Uhr | Tab-Kapsel | Metall-Verlauf, **ein Lichtstreif wandert alle paar Sekunden darüber** |
| Retro 98 | Uhr in Tahoma | **Fenster mit blauer Titelleiste und _ □ × Knöpfen** | Grau mit 3D-Kanten |
| Vaporwave | Uhr links, Wetter rechts | leuchtende Tab-Linie | **Sonnenuntergang mit gestreifter Sonne und wanderndem Neon-Gitter** |
| 8-Bit | Pixelschrift | Tabs in Kästen | **Treppen-Ecken wie aus Pixeln**, Röhren-Zeilen |
| Cyberpunk | **Uhr mit RGB-Glitch** | Tabs in Kästen | Gelb, **abgeschrägte Ecken**, cyanfarbener harter Schatten |
| HUD | Uhr in Orbitron | leuchtende Tab-Linie | **Eckwinkel und Scan-Strahl** wie in Sci-Fi-Anzeigen |
| Fallblatt | **Klappziffern, die beim Minutenwechsel umklappen** | Tab-Kapsel | Anthrazit |
| Nixie | **orange glühende Glimmröhren mit Geister-Ziffern** | leuchtende Tab-Linie | Rauchglas mit Kupferkante |
| Holz | Uhr in Serifen | Tab-Kapsel | **Echtholz-Maserung**, Messing-Akzent |
| Kreidetafel | **Uhr in Kreide-Handschrift** | Linie unter dem Tab | Tafelgrün mit **Kreidestaub** und dickem Holzrahmen |
| Comic | Uhr in Comic-Schrift | Tabs in Kästen | **Rasterpunkte, „POW!“-Stern beim Blättern**, dicke Kanten |
| Himmel | Uhr links, Wetter rechts | Tab-Kapsel | **Live-Wetter in der Island: Regen, Schnee, Sonnenstrahlen, Sterne, Wolken, Blitze** |
| IndyBot | **IndyBot-Logo als Plakette in der Mitte, schwebt leicht, Schein wechselt Orange ↔ Blau** | Logo vor der Uhr, großes Logo als Wasserzeichen, aktiver Tab im Verlauf Orange → Blau | **links Orange, rechts Blau geteilt wie das Logo**, blaues Leuchten, Leiste unten „denkt“ abwechselnd |
| Aurora Glass | Uhr links, Wetter rechts | leuchtende Tab-Kapsel | Dunkles Glas, **Polarlicht fließt in Violett/Cyan/Pink**, weiche Farbfelder |
| Crystal Glass | Uhr und Wetter in Chips | Tab-Kapsel | **Helles Milchglas** mit Regenbogen-Schimmer und Glanzkante |
| Neon Glass | Uhr in leuchtender Schrift | leuchtende Tab-Linie | Tiefschwarz-Glas, **cyanfarbene Neon-Kante, magenta Glow, Inhalt leuchtet** |
| Midnight Glass | Wetter im Badge links, fette Uhr rechts | Tab-Kapsel | Tiefes Indigo-Glas mit violett-blauem Fluss |
| Pastel Glass | Uhr links, Wetter rechts | Blasen-Tabs | **Zarte Pastelle** (Rosa, Lavendel, Mint, Hellblau), dunkle Schrift |
| Prism Glass | Uhr links, Wetter rechts | leuchtende Tab-Linie | **Irisierendes Glas**, Regenbogen-Verlauf fließt langsam |
| Ocean Glass | Uhr links, Wetter rechts | Kästen als Tabs | **Tiefes Blau-Grün** wie offenes Wasser, cyan Glow |
| Sunset Glass | Uhr links, Wetter rechts | Tab-Kapsel | **Warmer Glas-Verlauf** Orange → Koralle → Pink → Violett |

**Nothing** ist der Standard dieser Version und sieht genauso aus wie bisher. Helles Thema, eigene Akzentfarbe und Punkt-Cover gehören zum Nothing-Design. In den anderen Designs werden aus Punkt-Uhr, Punkt-Icons und Punkt-Ringen normale Schrift, Vektor-Icons und Bögen.

Die Schriften (Space Mono, Roboto Flex, Space Grotesk, Orbitron, Manrope, Nunito, Literata, Press Start 2P, Rajdhani, Nixie One, Caveat, Bangers, Fredoka) lädt der Installer von Google Fonts (Open Font License). Jedes Design hat eine Schrift-Kette: Fehlt eine Schrift, nimmt es die nächste vorhandene (z. B. Roboto, Liberation Sans, DejaVu Serif). Beim Start steht im Terminal `[font] geladen: …` bzw. `[font] fehlt: …`.

### Cover-Farben

Läuft Musik, holt die Island die **fünf Hauptfarben des Covers** und jedes Design reagiert darauf, Wechselt der Song, gleiten die Farben weich hinüber. Abschalten: Einstellungen → Design → *Farben vom Musik-Cover*.

| Design | Was sich mit dem Cover ändert |
|---|---|
| iOS 26 | feine Kante in Cover-Farbe |
| Nothing | Kante und roter Punkt werden zur Cover-Farbe (ohne Musik wieder deine eigene Akzentfarbe) |
| Material You | Akzent und Karten in Cover-Tönen |
| One UI | Wetter-Kreis, Tab-Kapsel und Akzente |
| Fluent | Mica nimmt den Farbton des Covers an, Akzentbalken |
| Neo-Brutal | harter Schatten in kräftiger Cover-Farbe |
| Frutiger Aero | Himmel und Glanzkante färben sich |
| Neon | Röhren, Kante und Leuchten in Cover-Farben |
| LCD | farbige Hintergrundbeleuchtung |
| Braun | Sekundenzeiger und Punkte |
| E-Ink | Papier ganz leicht getönt |
| **Aurora** | **leuchtet in allen fünf Cover-Farben, die langsam seitlich durchwandern und weich ineinander verlaufen, mit farbigem Schein** |
| Clay | Knete in Pastell-Cover-Farbe |
| Chrome | eloxiertes Metall in Cover-Farbe |
| Retro 98 | Titelleiste im Cover-Verlauf |
| Vaporwave | Sonne und Akzent in Cover-Farben |
| 8-Bit | Akzent |
| Cyberpunk | harter Schatten |
| HUD | Linien, Eckwinkel und Scan-Strahl |
| Fallblatt | Klappen leicht getönt, Akzent |
| Nixie | anderes „Röhrengas“: Glimmfarbe aus dem Cover |
| Holz | Einlage (Akzent) |
| Kreidetafel | farbige Kreide |
| Comic | Rasterpunkte und POW-Stern |
| Himmel | Himmelsfarbe |
| IndyBot | Leuchten um die Island in Cover-Farbe (Orange/Blau bleibt) |
| **Alle Glass-Designs** | **die fließende Glasfläche trägt die fünf Cover-Farbtöne** (dunkle Gläser tief und satt, helle Gläser als weiche Pastelle); Glow und Kante folgen der Cover-Farbe |

Alle Kombinationen sind auf Lesbarkeit geprüft: zu helle oder zu dunkle Cover-Farben werden automatisch angepasst.

### Liquid Glass

Die acht Glass-Designs (Aurora, Crystal, Neon, Midnight, Pastel, Prism, Ocean, Sunset) teilen sich ein gemeinsames Glas-System: eine langsam fließende Mehrfarbenfläche, weiche Lichtfelder, einen diagonalen Specular-Schein und eine leuchtende Kante. Einstellungen → **Liquid Glass**:

- **Licht-Felder und Schimmer** – Farbfelder, Glanz und Schein an/aus
- **Beat-Puls bei Musik** – die Farbfelder atmen leicht, solange etwas abgespielt wird
- **Intensität** – Stärke der Glass-Effekte
- **Glow** – Leuchtstärke des farbigen Schattens
- **Eigene Farben** – zwei Hex-Farben (z. B. `#7c6cff`, `#38bdf8`) ersetzen Design- und Cover-Palette; leer = automatisch
- **Design-Profile** – Design, Farben, Deckkraft und Glass-Werte unter einem Namen speichern und jederzeit wieder laden

Deckkraft der Fläche stelle unter Einstellungen → **Darstellung** → *Deckkraft* ein (`bgOpacity`).

## Daueranzeige

Unter Einstellungen → **Daueranzeige** wählst du, was die kleine Island zeigt:

| Option | Anzeige |
|---|---|
| Zeit+Wetter | Punkt-Uhr und Wetter (Standard) |
| Nur Zeit | nur die Punkt-Uhr, kleine Pille |
| Stundenplan | laufende oder nächste Stunde mit Raum und „Noch/In X min“ |
| Plan+Zeit | Punkt-Uhr und Stundenplan nebeneinander |

Läuft Musik, zeigt die Island immer die Musik, egal was eingestellt ist. Mitteilungen erscheinen weiterhin kurz als Banner. Nach Schulschluss zeigt der Stundenplan die erste Stunde des nächsten Schultags („Morgen · M · um 07:50“). Ohne Untis-Daten, z. B. in den Ferien, erscheint die Uhr.

## Stundenplan (WebUntis)

Der Tab **Stundenplan** zeigt deinen **Wochenplan** wie in WebUntis: die ganze Woche untereinander, heute zuerst. Pro Tag Uhrzeit, Fach, Raum und Lehrer. Doppelstunden werden zusammengefasst. Hat ein Fach zur selben Zeit mehrere Gruppen (z. B. `D_G1` und `D_G2`, `E1` und `E2`), erscheint es als **eine normale Stunde** mit allen Räumen und Lehrern. Entfällt nur eine der Gruppen, steht das als Hinweis dabei („1 von 2 Gruppen entfallen“).

- **Entfall**, **Vertretung** und **Raumänderung** sind rot markiert. Neue Änderungen kommen zusätzlich als Banner.
- Die laufende Stunde hat einen Punkt-Fortschrittsbalken und ein „Noch X min“-Tag, vergangene Stunden werden abgeblendet.
- Aktualisiert wird alle 5 Minuten.

**Einrichten:** Einstellungen → **Stundenplan · WebUntis**. Der Server `sz-ybbs.webuntis.com` ist schon eingetragen, der Schulname wird automatisch ermittelt.

- **Mit Untis-Passwort:** Benutzername und Passwort eintragen, „Verbinden“.
- **Anmeldung über Microsoft/Schulkonto:** WebUntis im Browser öffnen → unten links auf dein Profil → Reiter „Freigaben“ → bei „Zugriff über Untis Mobile“ auf „Anzeigen“ (evtl. vorher „Aktivieren“). Dort stehen Schule, Benutzer und Schlüssel. Diese eintragen, das Passwort leer lassen. Alternativ den QR-Link (`untis://…`) einfügen.

„Anmeldung fehlgeschlagen“ heißt fast immer, dass es kein Untis-Passwort gibt, weil du dich über Microsoft anmeldest. Dann den Schlüssel nehmen. Nach einer abgelehnten Anmeldung versucht die Island es nicht automatisch weiter, damit dein Konto nicht gesperrt wird.

Die Zugangsdaten liegen in `%APPDATA%\dynamic-island\untis.json` und gehen ausschließlich an den WebUntis-Server deiner Schule.

## Spotify „Gefällt mir“

Einmalig einrichten:
1. Auf [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard) eine App anlegen und „Web API“ auswählen.
2. Als Redirect-URI `http://127.0.0.1:8898/callback` eintragen.
3. Einstellungen → Spotify → Client-ID einfügen → „Mit Spotify verbinden“.

Spotify verlangt für eigene Apps ein Premium-Konto.

## Fertige EXE / Installer bauen

`build.ps1` baut die App mit PyInstaller zu `dist\DynamicIsland\DynamicIsland.exe` – keine Python-Installation nötig. Ist **Inno Setup 6** installiert, entsteht zusätzlich `dist\DynamicIsland-Setup.exe` (Installation pro Benutzer nach `%LOCALAPPDATA%\DynamicIsland`, Autostart + Startmenü werden eingerichtet, die App startet danach von selbst).

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
```

Für ein Update muss das GitHub-Release die `DynamicIsland-Setup.exe` als Asset enthalten – der Updater erkennt und installiert sie dann mit Fortschrittsanzeige.

## Fehlersuche

Starte die Island mit Konsole, dann siehst du alle Meldungen:

```
%LOCALAPPDATA%\DynamicIsland\venv\Scripts\python.exe "%LOCALAPPDATA%\DynamicIsland\app\dynamic_island.py"
```

Die Zeile `[wm] Island überdeckt von Fensterklasse: …` zeigt, welches Fenster die Island verdrängt.

## Lizenz

Inoffizielles Fan-Projekt, alle Rechte vorbehalten. Nutzung nur aus dem offiziellen Repository und dessen Releases – Weiterverbreitung auf Drittseiten und veränderte Weitergaben sind untersagt. Details: [LICENSE](LICENSE).
