import Foundation
import CoreGraphics

@main
struct Checks {
    private static func checkCalendar() {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin")!
        func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
            berlin.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }
        let first = date(2027, 1, 1)
        precondition(Round.today(first, calendar: berlin) == "20270101")
        let empty = DailyHistory(scores: [:], now: first, calendar: berlin)
        precondition(empty.current == 0 && empty.record == 0 && empty.week.count == 7)
        var scores = ["20261229": 4, "20261230": 5, "20261231": 0, "20270105": 8, "20260230": 3]
        let open = DailyHistory(scores: scores, now: first, calendar: berlin)
        precondition(open.current == 3 && open.record == 3 && open.week.last?.score == nil)
        let gap = DailyHistory(scores: scores, now: date(2027, 1, 2), calendar: berlin)
        precondition(gap.current == 0 && gap.record == 3)
        scores["20270101"] = 9
        let newYear = DailyHistory(scores: scores, now: first, calendar: berlin)
        precondition(newYear.current == 4 && newYear.record == 4)
        precondition(newYear.week.compactMap(\.score) == [4, 5, 0, 9])
        scores["20270103"] = 0
        let restart = DailyHistory(scores: scores, now: date(2027, 1, 3), calendar: berlin)
        precondition(restart.current == 1 && restart.record == 4)
        for (start, end) in [(date(2026, 3, 29), date(2026, 3, 30)),
                             (date(2026, 10, 25), date(2026, 10, 26)),
                             (date(2024, 2, 29, 23), date(2024, 3, 1))] {
            let days = [Round.today(start, calendar: berlin): 6, Round.today(end, calendar: berlin): 10]
            let history = DailyHistory(scores: days, now: end, calendar: berlin)
            precondition(history.current == 2 && history.week.compactMap(\.score) == [6, 10])
            let item = Practice(attempts: 1, correct: 1, streak: 1, last: start)
            precondition(item.priority(at: end.addingTimeInterval(-1), mode: .code, calendar: berlin) == 3)
            precondition(item.priority(at: end, mode: .code, calendar: berlin) == 1)
        }
        let missed = Practice(attempts: 1, last: first, pendingModes: [.map])
        precondition(missed.priority(at: first, mode: .map, calendar: berlin) == 0)
        precondition(missed.priority(at: first, mode: .code, calendar: berlin) == 3)
    }

    static func main() throws {
        checkCalendar()
        let folder = URL(filePath: "Nummernheld", directoryHint: .isDirectory)
        let catalog = Catalog(folder: folder)
        let areas: [DistrictShape] = Catalog.load("Kreise", from: folder)
        precondition(areas.count == 401 && Set(areas.map(\.id)).count == 401)
        precondition(areas.allSatisfy { !$0.rings.isEmpty && $0.rings.allSatisfy { $0.count >= 6 && $0.count.isMultiple(of: 2) } })
        for district in areas {
            let path = CGMutablePath()
            for ring in district.rings {
                path.move(to: CGPoint(x: ring[0], y: ring[1]))
                for i in stride(from: 2, to: ring.count, by: 2) {
                    path.addLine(to: CGPoint(x: ring[i], y: ring[i + 1]))
                }
                path.closeSubpath()
            }
            precondition(path.contains(district.marker, using: .evenOdd), district.name)
        }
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
        let buesingen = catalog.search("Buesingen", in: catalog.plates)
        precondition(buesingen.map(\.code) == ["BÜS"])
        precondition(catalog.search("Wismar", in: catalog.plates).allSatisfy { !["GDB", "GVM", "NWM"].contains($0.code) })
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
        for pair in [("WIS", "HWI"), ("GW", "HGW"), ("ROS", "HRO")] {
            for (right, wrong) in [pair, (pair.1, pair.0)] {
                let question = Question(catalog.byCode[right]!, mode: .code, catalog: catalog, pool: catalog.regional)
                precondition(question.districtHint != nil && accepts(right, right) && !accepts(right, wrong))
            }
        }
        var collection = ProgressData()
        precondition(TrainingScope.collection.plates(in: catalog, progress: collection).isEmpty)
        for code in ["HH", "BK", "0", "ESA"] { collection.discoveries[code] = Discovery() }
        let mine = TrainingScope.collection.plates(in: catalog, progress: collection)
        precondition(Set(mine.map(\.code)) == Set(collection.discoveries.keys))
        for mode in Mode.allCases {
            let session = Round.practice(mode, pool: mine, progress: collection, catalog: catalog)
            let expected = mode.regionalOnly ? Set(["HH", "BK"]) : Set(collection.discoveries.keys)
            precondition(Set(session.questions.map(\.plate.code)) == expected)
            precondition(session.questions.count == expected.count)
        }
        let special = TrainingScope.special.plates(in: catalog, progress: collection)
        precondition(Round.practice(.state, pool: special, progress: collection, catalog: catalog).questions.isEmpty)
        var sameInitial = [Mode: Int]()
        for p in catalog.plates {
            if p.kind == .regional {
                let letters = Array(p.mnemonic ?? p.name)
                let abbreviation = String((p.emphasis ?? []).map { letters[$0] })
                precondition(abbreviation.uppercased() == p.code, p.code)
            }
            if p.kind == .regional {
                let q = Question(p, mode: .map, catalog: catalog, pool: catalog.regional)
                precondition(q.options.isEmpty)
                precondition(Set(areas.filter { q.acceptsDistrict($0.id) }.map(\.id)) == Set(p.areas))
            }
            for mode in [Mode.origin, .code, .state] where mode != .state || p.kind == .regional {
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
            print("\(mode.title) · \(count) von \(catalog.regional.count) mit vier gleichen Anfangsbuchstaben")
            precondition(count >= 700)
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let journal = Journal(url: file)
        try journal.discover("HH", entry: Discovery(place: "Hamburg"))
        for _ in 1...3 { try journal.answer("HH", mode: .origin, correct: true) }
        try journal.answer("B", mode: .state, correct: true, dailyResult: ("20261214", 9))
        try journal.answer("K", mode: .state, correct: true, dailyResult: ("20261214", 2))
        let reopened = Journal(url: file)
        precondition(reopened.progress.dailyScores["20261214"] == 9)
        precondition(reopened.progress.discoveries["HH"]?.place == "Hamburg")
        precondition(reopened.progress.practice["HH"]?.mastered == true)
        try reopened.answer("HH", mode: .cards, correct: false)
        try reopened.discover("HH", entry: nil)
        precondition(Journal(url: file).progress.discoveries.isEmpty)
        let review = Round.practice(.cards, pool: catalog.regional, progress: reopened.progress, catalog: catalog)
        precondition(review.questions.first?.plate.code == "HH")
        try reopened.answer("HH", mode: .state, correct: false)
        try reopened.answer("HH", mode: .map, correct: false)
        try reopened.answer("HH", mode: .origin, correct: true)
        let pending = Round.review(progress: Journal(url: file).progress, catalog: catalog)
        precondition(Set(pending.questions.map(\.mode)) == [.cards, .state, .map])
        try reopened.answer("HH", mode: .state, correct: true)
        precondition(reopened.progress.reviewCount == 2)

        try reopened.answer("AP", mode: .code, correct: false)
        try reopened.answer("AP", mode: .code, correct: true, acceptedCode: "APD")
        let alternative = Journal(url: file).progress
        precondition(alternative.reviewCount == 2)
        precondition(alternative.practice["AP"]?.attempts == 1 && alternative.practice["AP"]?.needsReview == false)
        precondition(alternative.practice["APD"]?.correct == 1)

        // Existing saves have no record of the original mode.
        let oldSave = #"{"discoveries":{},"practice":{"F":{"attempts":2,"correct":1,"streak":0,"last":0}},"dailyScores":{"20261213":7}}"#
        try Data(oldSave.utf8).write(to: file)
        let migrated = Journal(url: file)
        precondition(migrated.progress.practice["F"]?.reviews == [.origin])
        try migrated.answer("F", mode: .origin, correct: true)
        let loaded = Journal(url: file).progress
        precondition(loaded.reviewCount == 0 && loaded.dailyScores["20261213"] == 7)
        precondition(loaded.practice["F"]?.attempts == 3)

        // A regular file as parent reliably simulates an unwritable destination.
        let blocked = Journal(url: file.appendingPathComponent("invalid.json"))
        do {
            try blocked.discover("HH", entry: Discovery())
            preconditionFailure("Sichtung hätte fehlschlagen müssen")
        } catch { precondition(blocked.progress.discoveries.isEmpty) }
        do {
            try blocked.answer("HH", mode: .map, correct: false, dailyResult: ("20261214", 1))
            preconditionFailure("Antwort hätte fehlschlagen müssen")
        } catch { precondition(blocked.progress.practice.isEmpty && blocked.progress.dailyScores.isEmpty) }

        let damaged = Data("invalid".utf8)
        try damaged.write(to: file)
        let protected = Journal(url: file)
        precondition(protected.error != nil)
        do {
            try protected.discover("K", entry: Discovery())
            preconditionFailure("Defekte Datei überschrieben")
        } catch {
            let untouched = try Data(contentsOf: file)
            precondition(untouched == damaged)
        }
        print("OK · Katalog, 401 Kartenpunkte, Suche, Antwortoptionen, Tagesquiz-Serien, Sammlungstraining, Fehlertraining, alte Spielstände und Schreibfehler")
    }
}
