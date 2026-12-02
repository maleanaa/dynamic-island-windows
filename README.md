# Dynamic Island für Windows – Clay Edition

Eine schwebende Dynamic Island für Windows 10/11 mit einem einheitlichen Claymorphism-Design. Die Oberfläche nutzt weiche, plastische Flächen, mehrschichtige Schatten, Pastellkarten und adaptive Akzentfarben. Es gibt keine Designauswahl und keine alternativen Themes mehr.

## Installation

1. Projektordner entpacken.
2. `Installieren.bat` ausführen.
3. Die Island erscheint am oberen Bildschirmrand.

Für einen Build aus dem Quellcode: `build.ps1` in PowerShell ausführen. Der Build benötigt Python 3.10+ (empfohlen 3.12), Internetzugriff zum Installieren der Build-Abhängigkeiten und optional Inno Setup 6 für den Installer.

## Bedienung

| Aktion | Funktion |
|---|---|
| Linksklick | Island erweitern |
| Rechtsklick | Einstellungen öffnen |
| Mausrad / Pfeiltasten | Zwischen den Bereichen wechseln |
| Leertaste im Medienbereich | Wiedergabe/Pause |
| Esc | Island schließen |
| Strg+Umschalt+Leertaste | Standard-Hotkey zum Ein-/Ausblenden |

## Bereiche und Integrationen

- **Medien:** Windows-Media-Session, Spotify-Steuerung, Cover, Songtext und Audio-Reaktion.
- **Wetter:** Open-Meteo mit Standortsuche und Tagesinformationen.
- **Mitteilungen:** Windows-Benachrichtigungen als Banner und Übersicht.
- **System:** CPU, RAM, Akku und Netzwerk.
- **Stundenplan:** WebUntis.
- **Timer:** Countdown und Pomodoro.
- **Updates:** GitHub-Releases.

## Clay-Farbwelt

- Hintergrund: `#E9E6F2`
- Oberfläche: `#F6F2FA`
- Primärtext: `#302B43`
- Sekundärtext: `#716A83`
- Akzent: `#7357C8`
- Zweitakzent: `#4E9BAA`
- Statusfarben: Mint `#287A68`, Koralle `#D77B91`, Sand `#D59B55`

Die fünf Cover-Hauptfarben werden für die Akzent- und Kartenpalette verwendet. Das Coverbild selbst bleibt unverändert. Ohne Cover bleibt die feste Clay-Palette aktiv.

## Projektstruktur

- `app/di/` – Windows-Integrationen und Python-Logik
- `app/qml/` – Oberfläche und QML-Komponenten
- `app/fonts/` – lokal eingebundene Schriftdateien
- `build.ps1`, `dynamic_island.spec`, `installer.iss` – Build und Installer

## Hinweise

Der Quellcode enthält Windows-spezifische Integrationen. Die vollständige Laufzeitprüfung muss daher unter Windows erfolgen. Siehe `TESTREPORT.md` für den Status der in dieser Umgebung möglichen Prüfungen.
