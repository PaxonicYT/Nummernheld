import SwiftUI

struct Statistics: View {
    @Environment(Journal.self) private var journal
    let catalog = Catalog.shared

    var body: some View {
        let progress = journal.progress
        let attempts = progress.practice.values.reduce(0) { $0 + $1.attempts }
        let correct = progress.practice.values.reduce(0) { $0 + $1.correct }
        NavigationStack {
            List {
                Section {
                    LabeledContent("Antworten", value: "\(attempts)")
                    LabeledContent("Davon richtig", value: "\(correct)")
                    LabeledContent("Gelernt", value: "\(progress.practice.values.filter(\.mastered).count)")
                    LabeledContent("Zum Wiederholen", value: "\(progress.practice.values.filter(\.needsReview).count)")
                    LabeledContent("Tagesquiz abgeschlossen", value: "\(progress.dailyScores.count)×")
                } footer: {
                    Text("Drei richtige Antworten in Folge markieren ein Kürzel als gelernt. Fehler kommen zuerst, danach fällige Wiederholungen und neue Kürzel. Auch deine Selbsteinschätzung bei Karteikarten zählt.")
                }
                Section("Sammlung nach Bundesland") {
                    ForEach(catalog.states, id: \.self) { state in
                        let plates = catalog.regional.filter { $0.states.contains(state) }
                        let seen = plates.count { progress.discoveries[$0.code] != nil }
                        VStack {
                            LabeledContent(state, value: "\(seen) / \(plates.count)")
                            ProgressView(value: Double(seen), total: Double(plates.count)).tint(.mintInk)
                        }
                    }
                }
                Section("Daten und Lizenzen") {
                    Text("Stand 14. Dezember 2026 · 714 regionale Kürzel, 21 zusätzliche Sonderzeichen und 58 historische Einträge. Mehrfach vergebene Kürzel zählen einmal. Die Namen zeigen die Herkunft der Buchstaben. Der heutige Zulassungsbezirk kann davon abweichen.")
                    Text("Die Karte zeigt die möglichen Herkunftskreise einschließlich kreisfreier Städte. Einzelne Zulassungsstellen können nur für Teilgebiete zuständig sein. Dein Fundort bleibt privat und wird nicht auf der Karte angezeigt.")
                    Text("Kennzeichen und Zuordnungen nach den folgenden Listen der Wikipedia-Autorinnen und -Autoren, gekürzt, vereinheitlicht und ergänzt. Kennzeichendaten unter [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.de).")
                    Link("Aktuelle Kennzeichen", destination: URL(string: "https://de.wikipedia.org/w/index.php?oldid=273002130")!)
                    Link("Historische Kennzeichen", destination: URL(string: "https://de.wikipedia.org/w/index.php?oldid=270958337")!)
                    Link("Sonderzeichen · FZV Anlage 2", destination: URL(string: "https://www.gesetze-im-internet.de/fzv_2023/anlage_2.html")!)
                    Text("VG250 · Kreisgrenzen vom 01.01.2026, vereinfacht und eingefärbt.")
                    MapCredit()
                }.font(.footnote)
            }
            .navigationTitle("Statistik")
            .toolbar { ToolbarItem { DismissButton() } }
        }
    }
}
