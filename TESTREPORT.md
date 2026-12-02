# Testreport – Clay Redesign

Stand: 02.12.2026

## Ausgeführt

- Python-Quellcode mit `compileall` syntaktisch kompiliert: **bestanden**.
- `app/di/settings.py` mit dem Python-AST-Parser geprüft: **bestanden**.
- Clay-Design-JavaScript nach Entfernen der QML-`.pragma`-Direktive mit Node.js syntaktisch geprüft: **bestanden**.
- Klammer-/String-Struktur aller QML- und JavaScript-Dateien statisch geprüft: **bestanden**.
- Design-Laufzeit-Registry geprüft: nur `clay` wird veröffentlicht; Fallback ist Clay.
- Designauswahl-Komponenten und ungenutzte QML-Prototypdateien entfernt.
- Build-/Dist-Ausgaben, Bytecode und temporäre Caches aus dem Lieferarchiv ausgeschlossen.

## Nicht ausgeführt / Einschränkungen

- Qt/QML-Laufzeitprüfung nicht ausführbar: In der Prüfungsumgebung ist PySide6/Qt nicht installiert.
- Windows-spezifische Integrationen (Windows Media Session, Benachrichtigungsdatenbank, WASAPI, WebUntis, Wetter, Hotkeys, Multi-Monitor und DPI) konnten hier nicht in einer Windows-Sitzung ausgeführt werden.
- Kein Windows-Screenshot- oder Interaktionstest der Kompakt- und Expanded-Ansichten.
- Der Windows-Installer und die EXE wurden nicht neu gebaut; der Build benötigt Windows, Python-Abhängigkeiten und optional Inno Setup.

## Empfohlene Abnahme unter Windows

1. `Installieren.bat` ausführen und Start prüfen.
2. Kompaktansicht auf 100 %, 125 %, 150 % und 200 % Windows-Skalierung prüfen.
3. Expanded View und alle sechs Tabs durchklicken.
4. Wiedergabe/Pause, Spulen, Coverwechsel und Coverfarben prüfen.
5. Wetter, Benachrichtigungen, Systemwerte, WebUntis und Timer prüfen.
6. Rechtsklick-Einstellungen, Größe, Akzent und Coverdarstellung prüfen.
7. Mehrere Monitore sowie Vollbild-Auto-Hide testen.
