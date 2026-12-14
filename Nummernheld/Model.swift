import Foundation
import Observation

enum Category: String, Codable, CaseIterable {
    case regional, special, historic
    var title: String {
        switch self {
        case .regional: "Regional"
        case .special: "Sonderzeichen"
        case .historic: "Historisch"
        }
    }
}

struct Plate: Codable, Identifiable, Hashable {
    let code, name: String
    let states, areas, districts: [String]
    let kind: Category
    let mnemonic: String?
    let emphasis: [Int]?
    var id: String { code }

    var region: String {
        states.isEmpty ? (kind == .historic ? "Nicht mehr vergeben" : "Bundesweit") : states.joined(separator: " / ")
    }

    var regionLabel: String {
        if region == name { return districts.joined(separator: " · ") }
        return region
    }

    var note: String? {
        switch code {
        case "B", "BN": "Auch für diplomatische Vertretungen und internationale Organisationen möglich."
        case "WÜM": "Die Buchstaben M und Ü aus Waldmünchen stehen im Kürzel in umgekehrter Reihenfolge."
        case "MUC": "Für MUC wird das Ü in München als UE geschrieben."
        case "BK": "BK geht in Baden-Württemberg auf Backnang zurück, in Sachsen-Anhalt auf den Landkreis Börde."
        case "MU": "Seit Januar 2026 eine zusätzliche Wahl im Landkreis München."
        case "DT", "LE": "Seit April 2026 im Kreis Lippe wieder erhältlich."
        case "SNH": "Seit Oktober 2026 im Rhein-Neckar-Kreis wieder erhältlich."
        case "0": "Die Ziffer 0 steht unter anderem für diplomatische Fahrzeuge. 0-1 gehört zum Bundespräsidenten, 0-2 zum Bundeskanzler."
        case "1-1": "Hier ist das vollständige Dienstkennzeichen abgebildet."
        default: nil
        }
    }
}

struct Catalog {
    static let shared = Catalog()
    let plates: [Plate]
    let regional: [Plate]
    let states: [String]
    let byCode: [String: Plate]
    private let terms: [String: String]

    static func load<T: Decodable>(_ resource: String, from folder: URL) -> T {
        do {
            let data = try Data(contentsOf: folder.appendingPathComponent(resource + ".json"))
            return try JSONDecoder().decode(T.self, from: data)
        } catch { preconditionFailure("Fehler in \(resource): \(error)") }
    }

    init(folder: URL = Bundle.main.resourceURL!) {
        let all: [Plate] = Self.load("Kennzeichen", from: folder)
        plates = Category.allCases.flatMap { kind in
            all.filter { $0.kind == kind }.sorted { $0.code.localizedStandardCompare($1.code) == .orderedAscending }
        }
        byCode = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0) })
        regional = plates.filter { $0.kind == .regional }
        states = Set(regional.flatMap(\.states)).sorted()
        terms = byCode.mapValues { plate in
            Self.normalized(([plate.code, plate.name, plate.region, plate.mnemonic ?? ""] + plate.districts).joined(separator: " "))
        }
    }

    static func normalized(_ value: String) -> String {
        value.uppercased().replacingOccurrences(of: "Ä", with: "AE")
            .replacingOccurrences(of: "Ö", with: "OE").replacingOccurrences(of: "Ü", with: "UE")
    }

    func search(_ query: String, in pool: [Plate]) -> [Plate] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !q.isEmpty else { return pool }
        let key = Self.normalized(q)
        func rank(_ p: Plate) -> Int {
            if p.code == q { return 0 }
            if Self.normalized(p.code) == key { return 1 }
            if p.code.hasPrefix(q) { return 2 }
            if Self.normalized(p.name).hasPrefix(key) { return 3 }
            return 4
        }
        var buckets = Array(repeating: [Plate](), count: 5)
        for plate in pool where terms[plate.code]?.contains(key) == true {
            buckets[rank(plate)].append(plate)
        }
        return buckets.flatMap { $0 }
    }
}

struct Discovery: Codable {
    var date = Date()
    var place = ""
}

struct Practice: Codable {
    var attempts = 0
    var correct = 0
    var streak = 0
    var last = Date.distantPast
    var mastered: Bool { streak >= 3 }
    var needsReview: Bool { attempts > 0 && streak == 0 }

    func priority(at now: Date) -> Int {
        if needsReview { return 0 }
        if attempts == 0 { return 2 }
        let days = [0, 1, 3, 7, 14, 30][min(streak, 5)]
        return now.timeIntervalSince(last) >= Double(days * 86400) ? 1 : 3
    }
}

struct ProgressData: Codable {
    var discoveries: [String: Discovery] = [:]
    var practice: [String: Practice] = [:]
    var dailyScores: [String: Int] = [:]
}

@Observable final class Journal {
    private let url: URL
    private(set) var progress = ProgressData()
    var error: String?
    private var canWrite = true

    init(url: URL = URL.applicationSupportDirectory.appendingPathComponent("Nummernheld.json")) {
        self.url = url
        if FileManager.default.fileExists(atPath: url.path) {
            do {
                progress = try JSONDecoder().decode(ProgressData.self, from: Data(contentsOf: url))
            } catch {
                canWrite = false
                self.error = "Deine Daten konnten nicht gelesen werden. Die vorhandene Datei bleibt erhalten."
            }
        }
    }

    func discover(_ code: String, entry: Discovery?) {
        progress.discoveries[code] = entry
        save()
    }

    func answer(_ code: String, correct: Bool) {
        var item = progress.practice[code, default: Practice()]
        item.attempts += 1
        item.correct += correct ? 1 : 0
        item.streak = correct ? item.streak + 1 : 0
        item.last = .now
        progress.practice[code] = item
        save()
    }

    func finishDaily(_ day: String, score: Int) {
        progress.dailyScores[day] = max(score, progress.dailyScores[day, default: 0])
        save()
    }

    private func save() {
        do {
            guard canWrite else { throw CocoaError(.fileWriteUnknown) }
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(progress).write(to: url, options: .atomic)
        } catch {
            self.error = "Die Änderung ist nur bis zum Schließen der App verfügbar. Bitte prüfe den freien Speicherplatz und die Datendatei."
        }
    }
}
