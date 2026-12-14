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
                Section("Tagesquiz") {
                    DailySeries(scores: progress.dailyScores)
                }
                Section {
                    LabeledContent("Antworten", value: "\(attempts)")
                    LabeledContent("Davon richtig", value: "\(correct)")
                    LabeledContent("Gelernt", value: "\(progress.practice.values.filter(\.mastered).count)")
                    LabeledContent("Zum Wiederholen", value: "\(progress.reviewCount)")
                    LabeledContent("Tagesquiz abgeschlossen", value: "\(progress.dailyScores.count)×")
                } header: {
                    Text("Training")
                } footer: {
                    Text("Ein Kürzel gilt nach drei richtigen Antworten in Folge als gelernt, wenn kein Fehler mehr offen ist. Fehler im gewählten Modus kommen zuerst, danach fällige Wiederholungen und neue Kürzel. Auch deine Selbsteinschätzung bei Karteikarten zählt.")
                }
                Section {
                    NavigationLink { PrivacyNotice() } label: {
                        Label("Datenschutzerklärung", systemImage: "hand.raised.fill")
                    }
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

private struct PrivacyNotice: View {
    private static let paragraphs: [String] = {
        guard let url = Bundle.main.url(forResource: "Datenschutz", withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return Array(text.components(separatedBy: "\n\n").dropFirst())
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Self.paragraphs, id: \.self) { paragraph in
                    if paragraph.hasPrefix("## ") {
                        Text(paragraph.dropFirst(3)).heading().padding(.top, 6)
                    } else {
                        Text((try? AttributedString(markdown: paragraph)) ?? AttributedString(paragraph))
                    }
                }
                if Self.paragraphs.isEmpty {
                    Text("Der Datenschutzhinweis konnte nicht geladen werden.")
                }
            }.padding(20).frame(maxWidth: 650)
        }
        .background { Sky() }
        .navigationTitle("Datenschutz")
        .navigationBarTitleDisplayMode(.inline)
    }
}
