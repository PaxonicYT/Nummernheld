# Nummernheld

Mit Nummernheld lernst du deutsche Kfz-Kürzel und sammelst Kennzeichen, die du unterwegs gesehen hast. Die interaktive Karte zeigt die möglichen Herkunftsgebiete. Die SwiftUI-App läuft auf iPhone und iPad ab iOS 27.

## In Xcode starten

Öffne `Nummernheld.xcodeproj` in Xcode 27, wähle das Schema `Nummernheld` und einen iOS-27-Simulator. Starte die App mit ⌘R. Die Daten und Bilder liegen im Repository.

### Eigenes iPhone

Melde dich in Xcode unter **Settings → Apple Accounts** an. Verbinde das iPhone mit dem Mac und aktiviere auf dem Gerät den [Entwicklermodus](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device/). Für die [automatische Signierung](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) liest Xcode eine optionale lokale Konfiguration.

1. Falls `Config/Local.xcconfig` fehlt, kopiere `Config/Local.xcconfig.example` unter diesem Namen.
2. Trage in der lokalen Datei deine Team-ID und eine eindeutige Bundle-ID ein. Verwende für eine bestehende Installation dieselbe Bundle-ID wie bisher.
3. Wähle dein iPhone als Ziel und drücke ⌘R.

[Signing.xcconfig](Config/Signing.xcconfig) bindet die lokale Datei für Debug und Release ein. Git ignoriert sie. Wenn du das Team direkt im Xcode-Projekteditor auswählst, kann Xcode die Werte wieder in die öffentliche Projektdatei schreiben. Prüfe deshalb vor dem Commit die vorgemerkten Änderungen mit `git diff --cached`.

## Lernen und Sammeln

- Das Tagesquiz wählt pro Kalendertag zehn regionale Kürzel. Die beste Punktzahl des Tages bleibt gespeichert.
- Unter „Training“ lässt sich Deutschland, ein einzelnes Bundesland, „Sonderzeichen“ oder „Historisch“ auswählen. Die Bundesland-Fragen und das Tagesquiz verwenden immer alle regionalen Kürzel.
- Bei Orts- und Kürzelfragen beginnen die vier Antworten nach Möglichkeit mit demselben Buchstaben. Ähnliche Schreibweisen, Buchstabenfolgen und Längen werden bevorzugt. Für kleine Lerngebiete können falsche Antworten auch aus anderen Bundesländern stammen.
- Bei „Kürzel raten“ kannst du über „Eintippen“ ohne vorgegebene Antworten üben. Die App merkt sich die Auswahl. Umlaute zählen, da etwa MU und MÜ verschiedene Kürzel sind.
- Die farbigen Buchstaben in der Auflösung zeigen die Ableitung. Manche Namen beziehen sich auf frühere Kreise oder Schreibweisen. Bei mehreren gültigen Antworten erscheint nur eine davon in der Auswahl.
- Nach drei richtigen Antworten in Folge gilt ein Kürzel als gelernt. Fehler haben Vorrang. Richtige Antworten werden nach 1, 3, 7, 14 und dann 30 Tagen wieder fällig. Sind alle Kürzel geübt, sind weitere Runden jederzeit möglich.
- Über „Sammlung“ und das Pluszeichen oder direkt über die Detailansicht lässt sich pro Kürzel eine Sichtung mit Datum und optionalem Fundort anlegen, bearbeiten und entfernen. Die Karte markiert sämtliche möglichen Herkunftskreise eines gesammelten Kürzels. Auch kleine Gebiete sind über die Kreisliste erreichbar.
- Die App benötigt für die Lern- und Sammelfunktionen keine Internetverbindung und keine Standortfreigabe. Sie speichert die Daten in `Application Support/Nummernheld.json` im App-Container. Es gibt keine eigene Cloud-Synchronisierung.

## Datenstand und Lizenzen

Stand 14. Dezember 2026. Der Katalog ist ein lokaler Datenstand und aktualisiert sich nicht automatisch. Die 793 Einträge umfassen 714 aktuell ausgegebene regionale Unterscheidungszeichen, 21 zusätzliche Sonderzeichen einschließlich 0 und 1-1 sowie 58 historische Einträge. Gleiche Kürzel wie BK bleiben ein einziger Sammeleintrag. Varianten der Erkennungsnummer, Saison-, E- und H-Zusätze sind keine eigenen Ortskürzel.

Die Kennzeichendaten stehen unter [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.de). Für die Kreisdaten gilt © [BKG](https://www.bkg.bund.de) 2026 [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0) · [Datenquellen](https://sgx.geodatenzentrum.de/web_public/gdz/datenquellen/datenquellen_vg_nuts.pdf). Die Karte verwendet vereinfachte Grenzen und eine eigene Farbgebung. Zulassungsbezirke können auch nur Teile eines Kreises umfassen.

Für Quellcode und Gestaltung bleiben bestehende Rechte vorbehalten. Die [Lizenzhinweise](LICENSE.md) enthalten die vollständigen Quellen und Angaben zu den Bearbeitungen.

## Prüfungen

Im Projektordner mit installiertem Swift-Compiler ausführen.

```sh
mkdir -p .build
swiftc -O Nummernheld/Model.swift Nummernheld/Training.swift Tests/Checks.swift -o .build/Checks
.build/Checks
```

Der Test prüft den Datenbestand, die Verknüpfungen zur Karte, die Buchstabenhilfen, Suchergebnisse, Antwortoptionen, Tagesauswahl, Wiederholung und lokale Speicherung.
