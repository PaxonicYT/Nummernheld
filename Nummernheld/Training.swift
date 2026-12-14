import Foundation

enum Mode: String, CaseIterable, Codable {
    case origin, code, state, cards, map

    var regionalOnly: Bool { self == .map || self == .state }

    var title: String {
        switch self {
        case .origin: "Orte raten"
        case .code: "Kürzel raten"
        case .state: "Bundesländer"
        case .cards: "Karteikarten"
        case .map: "Kartenquiz"
        }
    }

    var subtitle: String {
        switch self {
        case .origin: "Vom Schild zum Ort"
        case .code: "Vom Ort zum Schild"
        case .state: "Das Land zuordnen"
        case .cards: "Im eigenen Tempo"
        case .map: "Finde den Kreis auf der Karte"
        }
    }

    var prompt: String {
        switch self {
        case .origin: "Wofür steht dieses Kürzel?"
        case .code: "Welches Kürzel passt?"
        case .state: "In welchem Bundesland wird dieses Kürzel vergeben?"
        case .cards: "Kennst du die Bedeutung?"
        case .map: "Woher kommt dieses Kürzel?"
        }
    }
}

enum TrainingScope: Hashable {
    case germany, state(String), special, historic, collection

    var title: String {
        switch self {
        case .germany: "Deutschland"
        case .state(let name): name
        case .special: "Sonderzeichen"
        case .historic: "Historisch"
        case .collection: "Meine Sammlung"
        }
    }

    func plates(in catalog: Catalog, progress: ProgressData) -> [Plate] {
        switch self {
        case .germany: catalog.regional
        case .state(let name): catalog.regional.filter { $0.states.contains(name) }
        case .special: catalog.plates.filter { $0.kind == .special }
        case .historic: catalog.plates.filter { $0.kind == .historic }
        case .collection: catalog.plates.filter { progress.discoveries[$0.code] != nil }
        }
    }
}

struct Question: Identifiable {
    let id = UUID()
    let plate: Plate
    let mode: Mode
    let answer: String
    let options: [String]
    let districtHint: String?

    init(_ plate: Plate, mode: Mode, catalog: Catalog, pool: [Plate]) {
        self.plate = plate
        self.mode = mode
        let ambiguous = mode == .code && catalog.regional.contains {
            $0.name == plate.name && $0.districts != plate.districts && $0.kind == plate.kind
        }
        districtHint = ambiguous ? plate.districts.joined(separator: " · ") : nil
        let correct: String
        var other: [String] = []
        switch mode {
        case .state:
            correct = plate.states.randomElement()!
            other = catalog.states.filter { !plate.states.contains($0) }.shuffled()
        case .code, .origin:
            correct = mode == .code ? plate.code : plate.name
            other = Self.alternatives(for: plate, mode: mode, catalog: catalog, pool: pool)
        case .map, .cards:
            correct = plate.name
        }
        answer = correct
        options = mode == .map || mode == .cards ? [] : ([correct] + other.prefix(3)).shuffled()
    }

    // Free entry can produce a valid second code that wasn't in the four choices.
    func matchingCode(_ input: String, catalog: Catalog = .shared) -> Plate? {
        let code = input.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard mode == .code, let submitted = catalog.byCode[code],
              submitted.kind == plate.kind else { return nil }
        if submitted.name == plate.name && submitted.districts == plate.districts { return submitted }
        if Set([submitted.code, plate.code]) == ["M", "MUC"] { return submitted }
        return nil
    }

    func acceptsDistrict(_ id: String) -> Bool {
        mode == .map && plate.areas.contains(id)
    }

    private static func alternatives(for target: Plate, mode: Mode, catalog: Catalog, pool: [Plate]) -> [String] {
        let showCode = mode == .code
        let answer = showCode ? target.code : target.name
        let scope = Set(pool.map(\.code))
        let candidates = catalog.plates.filter { candidate in
            guard candidate.kind == target.kind, candidate.name != target.name,
                  !candidate.name.hasPrefix(target.name + " ("),
                  !target.name.hasPrefix(candidate.name + " (") else { return false }
            // Shared districts can make a second answer defensible.
            return !candidate.areas.contains { target.areas.contains($0) }
        }
        let matches = candidates.filter { (showCode ? $0.code : $0.name).first == answer.first }
        // Only widen the search for rare initials such as Ö, Ü and Q.
        let shortlist = Set(matches.map { showCode ? $0.code : $0.name }).count >= 3 ? matches : candidates
        let reference = Array(answer.uppercased())
        let clue = Array((showCode ? target.name : target.code).uppercased())
        let ranked = shortlist.map { candidate -> (value: String, score: Int) in
            let value = showCode ? candidate.code : candidate.name
            let letters = Array(value.uppercased())
            let code = showCode ? letters : clue
            let place = showCode ? clue : letters
            let prefix = zip(reference, letters).prefix { $0 == $1 }.count
            let shared = code.count { place.contains($0) }
            var score = Int.random(in: 0...12)
            if value.first == answer.first { score += 200 }
            else if equivalentInitial(letters.first, reference.first) { score += 90 }
            if spells(code, in: place) { score += 35 }
            score += min(prefix, 4) * 7
            score += 18 * shared / max(1, code.count)
            score -= min(12, abs(letters.count - reference.count)) * (showCode ? 9 : 1)
            if scope.contains(candidate.code) { score += 12 }
            if candidate.states.contains(where: target.states.contains) { score += 5 }
            return (value, score)
        }
        var result: [String] = []
        for option in ranked.sorted(by: { $0.score > $1.score }) {
            if !result.contains(option.value) { result.append(option.value) }
            if result.count == 3 { break }
        }
        return result
    }

    private static func equivalentInitial(_ a: Character?, _ b: Character?) -> Bool {
        guard let a, let b else { return false }
        let base: [Character: Character] = ["Ä": "A", "Ö": "O", "Ü": "U"]
        return (base[a] ?? a) == (base[b] ?? b)
    }

    // Could the displayed name also produce this abbreviation, in order?
    private static func spells(_ code: [Character], in place: [Character]) -> Bool {
        guard !code.isEmpty else { return false }
        var index = 0
        for letter in place where letter == code[index] {
            index += 1
            if index == code.count { return true }
        }
        return false
    }
}

struct Round: Identifiable {
    let id = UUID()
    let title: String
    let questions: [Question]
    var day: String?

    static func today(_ now: Date = .now, calendar: Calendar = .init(identifier: .gregorian)) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d%02d%02d", c.year!, c.month!, c.day!)
    }

    static func daily(_ day: String, catalog: Catalog = .shared) -> Round {
        let pool = catalog.regional
        // Shuffle deterministically so the ten target codes remain the same all day.
        var seed = UInt64(day) ?? 1
        var order = pool
        for i in 0..<10 {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            order.swapAt(i, i + Int((seed >> 16) % UInt64(order.count - i)))
        }
        let modes: [Mode] = [.origin, .code, .state]
        return Round(title: "Tagesquiz", questions: (0..<10).map {
            Question(order[$0], mode: modes[$0 % modes.count], catalog: catalog, pool: pool)
        }, day: day)
    }

    static func review(progress: ProgressData, catalog: Catalog = .shared) -> Round {
        let pending = progress.practice.flatMap { code, item -> [(Plate, Mode)] in
            guard let plate = catalog.byCode[code] else { return [] }
            return item.reviews.compactMap { mode in
                if mode.regionalOnly && plate.kind != .regional { return nil }
                return (plate, mode)
            }
        }
        let questions = pending.shuffled().prefix(10).map {
            Question($0.0, mode: $0.1, catalog: catalog, pool: catalog.plates)
        }
        return Round(title: "Fehler üben", questions: questions)
    }

    static func practice(_ mode: Mode, pool: [Plate], progress: ProgressData,
                         title: String? = nil, catalog: Catalog = .shared) -> Round {
        let now = Date()
        let candidates = mode.regionalOnly ? pool.filter { $0.kind == .regional } : pool
        let ranked = candidates.shuffled().map { plate in
            (plate, progress.practice[plate.id, default: Practice()].priority(at: now, mode: mode))
        }
        let selected = ranked.sorted { $0.1 < $1.1 }.prefix(10)
        return Round(title: title ?? mode.title, questions: selected.map {
            Question($0.0, mode: mode, catalog: catalog, pool: pool)
        })
    }
}

struct DailyHistory {
    struct Day: Identifiable {
        let date: Date
        let score: Int?
        var id: Date { date }
    }

    let week: [Day]
    let current: Int
    let record: Int

    init(scores: [String: Int], now: Date = .now, calendar: Calendar = .init(identifier: .gregorian)) {
        let today = calendar.startOfDay(for: now)
        week = (-6...0).map { offset in
            let date = calendar.date(byAdding: .day, value: offset, to: today)!
            return Day(date: date, score: scores[Round.today(date, calendar: calendar)])
        }

        // Use the local calendar for adjacency, including 23- and 25-hour days.
        var previous: Date?
        var run = 0, longest = 0
        for key in scores.keys.sorted() {
            guard key.count == 8, let year = Int(key.prefix(4)), let month = Int(key.dropFirst(4).prefix(2)),
                  let day = Int(key.suffix(2)),
                  let date = calendar.date(from: DateComponents(year: year, month: month, day: day)),
                  date <= today, Round.today(date, calendar: calendar) == key else { continue }
            let consecutive = previous.map { calendar.dateComponents([.day], from: $0, to: date).day == 1 }
            run = consecutive == true ? run + 1 : 1
            longest = max(longest, run)
            previous = date
        }
        // Today's quiz is still available, so yesterday's run remains active.
        current = week.suffix(2).contains { $0.score != nil } ? run : 0
        record = longest
    }
}
