<p align="center">
  <img src="Nummernheld/Assets.xcassets/AppIcon.appiconset/Icon.png" width="100" alt="Nummernheld App-Icon">
</p>

<h1 align="center">Nummernheld</h1>

<p align="center">
  <strong>Deutsche Kfz-Kennzeichen lernen, unterwegs entdecken und auf der Karte sammeln.</strong>
</p>

<p align="center">
  iPhone &amp; iPad · iOS 27+ · SwiftUI · Liquid Glass · Offline
</p>

<p align="center">
  <a href="#training">Training</a> ·
  <a href="#sammlung">Sammlung</a> ·
  <a href="#installation">Installation</a> ·
  <a href="Nummernheld/Datenschutz.md">Datenschutz</a> ·
  <a href="LICENSE.md">Lizenzen</a>
</p>

<p align="center">
  <img src="Docs/Lernen.jpg" width="31%" alt="Startseite mit Tagesquiz und Trainingsarten">
  <img src="Docs/Kuerzel.jpg" width="31%" alt="Kürzel raten für Wismar mit vier ähnlichen Kennzeichen">
  <img src="Docs/Sammlung.jpg" width="31%" alt="Karte mit grün markierten Herkunftsgebieten der Sammlung im Dunkelmodus">
</p>

<p align="center">
  <sub>Beispielstand aus dem iOS-Simulator · Vereinfachte Kreisgrenzen © <a href="https://www.bkg.bund.de">BKG</a> 2026 · <a href="https://www.govdata.de/dl-de/by-2-0">dl-de/by-2-0</a> · <a href="https://sgx.geodatenzentrum.de/web_public/gdz/datenquellen/datenquellen_vg_nuts.pdf">Datenquellen</a></sub>
</p>

## Training

Wusstest du, dass **BK** sowohl für Backnang als auch für den Landkreis Börde stehen kann? Im [Kartenquiz](Docs/Kartenquiz.jpg) zählt jedes passende Gebiet. In der Auflösung siehst du alle zugehörigen Bezirke.

| Modus | Aufgabe |
| --- | --- |
| **Orte raten** | Erkenne den Ort oder die Region hinter einem Kürzel. Die Antwortmöglichkeiten beginnen möglichst mit demselben Buchstaben. |
| **Kürzel raten** | Wähle das passende Schild oder tippe das Kürzel aus dem Gedächtnis ein. Bei MU und MÜ zählt der Umlaut. |
| **Bundesländer** | Ordne ein regionales Kennzeichen einem passenden Bundesland zu. |
| **Karteikarten** | Decke die Lösung auf und schätze selbst ein, ob du sie gewusst hast. |
| **Kartenquiz** | Vergrößere die Karte und tippe auf den passenden Kreis oder die kreisfreie Stadt. Alternativ kannst du die Gebietsliste durchsuchen. |

Das **Tagesquiz** mischt jeden Tag zehn regionale Fragen aus ganz Deutschland. Jede abgeschlossene Tagesrunde zählt für deine Serie, auch mit null Punkten. Spielst du mehrmals, zählt der Tag einmal und dein bestes Ergebnis bleibt stehen. In der **Statistik** siehst du die letzten sieben Tage, deine aktuelle Serie und deinen Rekord.

Unter **Training** kannst du ein Bundesland, ganz Deutschland, Sonderzeichen, historische Kürzel oder **Meine Sammlung** wählen. Im Sammlungstraining stammen die gesuchten Kürzel aus deinen Sichtungen. Für das Kartenquiz und die Bundeslandfragen zählen dabei nur regionale Kennzeichen. In allen anderen Lerngebieten greifen Bundeslandfragen auf ganz Deutschland zurück.

**Fehler üben** wiederholt offene Aufgaben im ursprünglichen Fragetyp. Nach drei richtigen Antworten in Folge ohne offene Fehler gilt ein Kürzel als gelernt. Wiederholungen werden nach 1, 3, 7, 14 und schließlich 30 Kalendertagen fällig.

## Sammlung

1. Öffne **Sammlung → +** oder suche direkt nach Kürzel, Ort oder Kreis.
2. Speichere das Sichtungsdatum und auf Wunsch einen Fundort. Pro Kürzel gibt es einen bearbeitbaren Eintrag.
3. Öffne die **Karte**. Grün markiert die möglichen Herkunftsgebiete der gesammelten Schilder. Dein persönlicher Fundort bleibt im Eintrag.

Alle Übungen und die Sammlung funktionieren ohne Konto, Internetverbindung oder Standortfreigabe. Die App speichert deinen Fortschritt lokal. Informationen zu Gerätesicherungen und zum Löschen findest du unter **Statistik → Datenschutzerklärung** und in den [Datenschutzhinweisen](Nummernheld/Datenschutz.md).

## Installation

Öffne das Projekt in **Xcode 27**, wähle das Schema **Nummernheld** und einen Simulator ab **iOS 27**. Starte die App mit **⌘R**. Alle Daten und Bilder sind enthalten.

```sh
git clone https://github.com/PaxonicYT/Nummernheld.git
cd Nummernheld
open Nummernheld.xcodeproj
```

<details>
<summary><strong>Auf dem eigenen iPhone installieren</strong></summary>

1. Melde dich in Xcode unter **Settings → Apple Accounts** an. Verbinde das iPhone mit dem Mac und aktiviere den [Entwicklermodus](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device/).
2. Lege die lokale Konfiguration an, falls sie noch fehlt.

   ```sh
   cp -n Config/Local.xcconfig.example Config/Local.xcconfig
   ```

3. Trage in `Config/Local.xcconfig` deine Team-ID und eine eindeutige Bundle-ID ein. Für eine vorhandene Installation behältst du die bisherige Bundle-ID bei.
4. Wähle dein iPhone als Ziel und drücke **⌘R**. [Apples Anleitung zur Signierung](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) erklärt die Einrichtung.

[Signing.xcconfig](Config/Signing.xcconfig) bindet die lokale Datei für Debug und Release ein. Git ignoriert sie. Wenn du das Team direkt im Projekteditor änderst, kann Xcode die Werte in der öffentlichen Projektdatei speichern. Prüfe deshalb vor dem Commit die vorgemerkten Änderungen mit `git diff --cached`.

</details>

<details>
<summary><strong>Automatische Prüfungen ausführen</strong></summary>

Auf dem Mac im Projektordner mit installiertem Swift-Compiler ausführen.

```sh
mkdir -p .build
swiftc -O Nummernheld/DistrictShape.swift Nummernheld/Model.swift Nummernheld/Training.swift Tests/Checks.swift -o .build/Checks
.build/Checks
```

Die Prüfungen decken den Katalog, alle 401 Kartenmarkierungen, die Suche, das Sammlungstraining, Tagesquiz-Serien, Zeitumstellungen, die Fehlerwiederholung sowie das Laden älterer Spielstände und fehlgeschlagene Schreibvorgänge ab.

</details>

## Daten und Lizenzen

Stand 14. Dezember 2026. Der lokale Katalog enthält **793 Einträge** aus 714 aktuellen regionalen Kürzeln, 21 zusätzlichen Sonderzeichen und 58 historischen Kennzeichen. Mehrfach vergebene Kürzel zählen einmal. Saison-, E- und H-Zusätze sind keine eigenen Ortskürzel. Aktualisierungen erfolgen mit der App.

Die Karte zeigt 401 Kreise und kreisfreie Städte. Einzelne Zulassungsbezirke decken nur Teile eines Kreises ab. Die Kennzeichendaten stehen unter [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.de). Für Quellcode und Gestaltung bleiben bestehende Rechte vorbehalten. Die [Lizenzhinweise](LICENSE.md) enthalten die Quellen und Angaben zu den Bearbeitungen.
