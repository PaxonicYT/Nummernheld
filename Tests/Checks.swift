import Foundation

@main
struct Checks {
    struct Area: Decodable {
        let id: String
        let rings: [[Int]]
    }

    static func main() throws {
        let folder = URL(filePath: "Nummernheld", directoryHint: .isDirectory)
        let catalog = Catalog(folder: folder)
        let areas: [Area] = Catalog.load("Kreise", from: folder)
        precondition(areas.count == 401 && Set(areas.map(\.id)).count == 401)
        precondition(areas.allSatisfy { !$0.rings.isEmpty && $0.rings.allSatisfy { $0.count >= 6 && $0.count.isMultiple(of: 2) } })
        precondition(catalog.regional.count == 714 && catalog.plates.count == 793)
        precondition(catalog.states.count == 16)
        precondition(Set(areas.map(\.id)) == Set(catalog.regional.flatMap(\.areas)))
        precondition(catalog.regional.allSatisfy { !$0.states.isEmpty && !$0.areas.isEmpty && $0.areas.count == $0.districts.count })
        precondition(catalog.byCode["BK"]?.areas.count == 3)
        precondition(catalog.byCode["SNH"]?.name == "Sinsheim")
        precondition(catalog.byCode["DT"]?.name == "Detmold")
        precondition(catalog.byCode["LE"]?.name == "Lemgo")
        precondition(catalog.byCode["MU"]?.areas == ["09184"])
        for (text, code) in [("Muenchen", "M"), ("MÜ", "MÜ"), ("  mu ", "MU"), ("Köln", "K"), ("Rhein-Neckar", "SNH")] {
            precondition(catalog.search(text, in: catalog.plates).contains { $0.code == code })
        }
        let day = Round.daily("20261214", catalog: catalog)
        let codes = day.questions.map(\.plate.code)
        precondition(Set(codes).count == 10)
        precondition(codes == Round.daily("20261214", catalog: catalog).questions.map(\.plate.code))
        precondition(codes != Round.daily("20261215", catalog: catalog).questions.map(\.plate.code))
        func accepts(_ code: String, _ input: String) -> Bool {
            let question = Question(catalog.byCode[code]!, mode: .code, catalog: catalog, pool: catalog.regional)
            return question.matchingCode(input, catalog: catalog) != nil
        }
        precondition(accepts("MÜ", " mü ") && !accepts("MÜ", "MU"))
        precondition(accepts("AP", "APD") && accepts("MUC", "M"))
        precondition(!accepts("EA", "ESA") && !accepts("B", "BER") && !accepts("K", ""))
        precondition(accepts("1-1", "1-1"))
        var sameInitial = [Mode: Int]()
        for p in catalog.plates {
            if p.kind == .regional {
                let letters = Array(p.mnemonic ?? p.name)
                let abbreviation = String((p.emphasis ?? []).map { letters[$0] })
                precondition(abbreviation.uppercased() == p.code, p.code)
            }
            for mode in Mode.allCases where mode != .cards && (mode != .state || p.kind == .regional) {
                let question = Question(p, mode: mode, catalog: catalog, pool: [p])
                precondition(Set(question.options).count == 4 && question.options.contains(question.answer))
                if mode == .state {
                    precondition(Set(question.options).intersection(p.states).count == 1)
                }
                if mode == .code || mode == .origin {
                    let alternatives = catalog.plates.filter {
                        $0.kind == p.kind && $0.name != p.name &&
                        !$0.name.hasPrefix(p.name + " (") && !p.name.hasPrefix($0.name + " (") &&
                        !$0.areas.contains(where: p.areas.contains)
                    }
                    let legal = Set(alternatives.map { mode == .code ? $0.code : $0.name })
                    let wrong = Set(question.options).subtracting([question.answer])
                    precondition(wrong.count == 3 && wrong.isSubset(of: legal), p.code)
                    let initial = question.answer.first
                    let matches = wrong.count { $0.first == initial }
                    precondition(matches == min(3, legal.count { $0.first == initial }), p.code)
                    if matches == 3 && p.kind == .regional { sameInitial[mode, default: 0] += 1 }
                }
            }
        }
        for mode in [Mode.origin, .code] {
            let count = sameInitial[mode, default: 0]
            print("\(mode.rawValue) · \(count) von \(catalog.regional.count) mit vier gleichen Anfangsbuchstaben")
            precondition(count >= 700)
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let journal = Journal(url: file)
        journal.discover("HH", entry: Discovery(place: "Hamburg"))
        for _ in 1...3 { journal.answer("HH", correct: true) }
        journal.finishDaily("20261214", score: 9)
        journal.finishDaily("20261214", score: 2)
        let reopened = Journal(url: file)
        precondition(reopened.progress.dailyScores["20261214"] == 9)
        precondition(reopened.progress.discoveries["HH"]?.place == "Hamburg")
        precondition(reopened.progress.practice["HH"]?.mastered == true)
        reopened.answer("HH", correct: false)
        reopened.discover("HH", entry: nil)
        precondition(Journal(url: file).progress.discoveries.isEmpty)
        let review = Round.practice(.cards, pool: catalog.regional, progress: reopened.progress, catalog: catalog)
        precondition(review.questions.first?.plate.code == "HH")
        print("OK · Katalog, Kreisgrenzen, Suche, Quiz, Wiederholung und lokale Speicherung")
    }
}
