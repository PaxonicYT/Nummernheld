import SwiftUI

struct Album: View {
    @Environment(Journal.self) private var journal
    @State private var filter = Filter.all
    @State private var category: Category?
    @State private var state: String?
    @State private var selected: Plate?
    @State private var query = ""
    @State private var adding = false
    private let catalog = Catalog.shared

    private enum Filter: String, CaseIterable {
        case all = "Alle", found = "Gesammelt", missing = "Offen"
    }

    var body: some View {
        let found = journal.progress.discoveries
        let pool = catalog.plates.filter { plate in
            (category == nil || plate.kind == category) && (state.map { plate.states.contains($0) } ?? true)
        }
        let count = pool.count { found[$0.id] != nil }
        let matches = catalog.search(query, in: pool.filter { plate in
            filter == .all || (found[plate.id] != nil) == (filter == .found)
        })
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(count) von \(pool.count)").font(.title2.bold())
                            Spacer()
                            Text((Double(count) / Double(max(pool.count, 1))).formatted(.percent.precision(.fractionLength(1))))
                                .foregroundStyle(Color.mintInk).bold()
                        }
                        ProgressView(value: Double(count), total: Double(max(1, pool.count))).tint(.mintInk)
                        Text(state ?? category?.title ?? "Alle Kennzeichen").font(.subheadline).foregroundStyle(.secondary)
                    }.padding(18).panel()
                    Picker("Sammlung", selection: $filter) {
                        ForEach(Filter.allCases, id: \.self) { Text($0.rawValue) }
                    }.pickerStyle(.segmented)
                    if matches.isEmpty {
                        ContentUnavailableView("Keine Treffer", systemImage: "rectangle.stack",
                                               description: Text("Ändere die Filter oder füge mit + eine Sichtung hinzu."))
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 10)], spacing: 10) {
                            ForEach(matches) { plate in
                                Button { selected = plate } label: {
                                    VStack(spacing: 8) {
                                        PlateSign(code: plate.code, height: 34)
                                        Text(plate.name).font(.caption.weight(.medium))
                                            .lineLimit(2, reservesSpace: true)
                                            .foregroundStyle(Color.ink)
                                    }
                                    .padding(.horizontal, 4)
                                    .padding(.top, 20).padding(.bottom, 10)
                                    .frame(maxWidth: .infinity)
                                    .panel(found[plate.id] == nil ? .paper : .mint.opacity(0.20), radius: 18)
                                    .overlay(alignment: .topTrailing) {
                                        if found[plate.id] != nil {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Color.mintInk).font(.footnote).padding(5)
                                        }
                                    }
                                }.buttonStyle(.plain)
                                    .accessibilityValue(found[plate.id] == nil ? "Offen" : "Gesammelt")
                            }
                        }
                    }
                }
                .padding().frame(maxWidth: 820).frame(maxWidth: .infinity)
            }
            .background { Sky() }
            .navigationTitle("Sammlung")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Kürzel, Ort oder Kreis")
            .toolbar {
                ToolbarItem {
                    Menu {
                        Button("Alle Kennzeichen") { category = nil; state = nil }
                        ForEach(Category.allCases, id: \.self) { item in
                            Button(item.title) { category = item; state = nil }
                        }
                        Menu("Bundesland") {
                            ForEach(catalog.states, id: \.self) { item in
                                Button(item) { category = .regional; state = item }
                            }
                        }
                    } label: {
                        Label("Filter", systemImage: category == nil ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
                    }
                }
                ToolbarItem {
                    Button("Sichtung hinzufügen", systemImage: "plus") { adding = true }
                }
            }
            .sheet(item: $selected) { PlateDetails(plate: $0) }
            .sheet(isPresented: $adding) { SearchPage(adding: true) }
        }
    }
}

struct SearchPage: View {
    var adding = false
    @State private var query = ""
    @State private var selected: Plate?
    @Environment(Journal.self) private var journal
    @Environment(\.dismiss) private var dismiss
    private let catalog = Catalog.shared

    var body: some View {
        let results = catalog.search(query, in: catalog.plates)
        NavigationStack {
            List {
                if query.isEmpty && !journal.progress.discoveries.isEmpty && !adding {
                    Section("Zuletzt entdeckt") {
                        ForEach(journal.progress.discoveries.sorted { $0.value.date > $1.value.date }.prefix(4).compactMap {
                            catalog.byCode[$0.key]
                        }) { row($0) }
                    }
                }
                Section(query.isEmpty ? "Alle Kennzeichen" : "\(results.count) Treffer") {
                    ForEach(results) { row($0) }
                }
            }
            .overlay {
                if results.isEmpty { ContentUnavailableView.search(text: query) }
            }
            .scrollContentBackground(.hidden).background { Sky() }
            .navigationTitle(adding ? "Sichtung" : "Suche")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Kürzel, Ort oder Kreis")
            .toolbar { if adding { ToolbarItem { DismissButton() } } }
            .sheet(item: $selected) { plate in
                if adding {
                    DiscoveryForm(plate: plate) { dismiss() }
                } else {
                    PlateDetails(plate: plate)
                }
            }
        }
    }

    private func row(_ plate: Plate) -> some View {
        Button { selected = plate } label: {
            PlateRow(plate: plate)
        }
    }
}

struct PlateRow: View {
    let plate: Plate
    @Environment(Journal.self) var journal
    var body: some View {
        HStack(spacing: 14) {
            PlateSign(code: plate.code)
            VStack(alignment: .leading, spacing: 4) {
                Text(plate.name).font(.headline)
                Text(plate.kind == .regional ? plate.regionLabel : plate.kind.title)
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            if journal.progress.discoveries[plate.id] != nil {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.mintInk)
                    .accessibilityLabel("Gesammelt")
            }
            Image(systemName: "chevron.right").foregroundStyle(.tertiary).font(.caption.bold())
        }
        .foregroundStyle(Color.ink).padding(.vertical, 6).contentShape(.rect)
    }
}

struct PlateDetails: View {
    let plate: Plate
    @Environment(Journal.self) private var journal
    @State private var edit = false
    @State private var remove = false
    @State private var saveFailed = false
    var body: some View {
        let discovery = journal.progress.discoveries[plate.code]
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    PlateSign(code: plate.code, height: 94).padding(.vertical, 8)
                    VStack(spacing: 6) {
                        if plate.mnemonic != nil {
                            Text(plate.name).font(.title.bold())
                            plate.highlightedName.font(.headline)
                        } else {
                            plate.highlightedName.font(.title.bold())
                        }
                        if plate.region != plate.name {
                            Text(plate.region).foregroundStyle(.secondary)
                        }
                    }
                    if !plate.areas.isEmpty {
                        HStack {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(plate.districts.count == 1 ? "Zulassungsbezirk" : "Zulassungsbezirke").font(.headline)
                                ForEach(plate.districts, id: \.self) { name in Text(name).font(.subheadline) }
                            }
                            Spacer()
                            DistrictMap(highlights: Set(plate.areas), interactive: false)
                                .frame(width: 92, height: 130)
                        }.padding().panel()
                        MapCredit()
                    }
                    if let note = plate.note { Text(note).font(.subheadline) }
                    if let discovery {
                        VStack(spacing: 6) {
                            Label("Gesammelt", systemImage: "checkmark.circle.fill")
                                .font(.headline).foregroundStyle(Color.mintInk)
                            Text(discovery.date.formatted(date: .long, time: .omitted))
                            if !discovery.place.isEmpty { Text(discovery.place) }
                        }.frame(maxWidth: .infinity).padding().panel()
                        Button("Aus Sammlung entfernen", role: .destructive) { remove = true }
                    }
                }
                .multilineTextAlignment(.center).padding(20).frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
            .background { Sky() }
            .navigationTitle(plate.kind.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem { DismissButton() } }
            .safeAreaInset(edge: .bottom) {
                PrimaryAction(title: discovery == nil ? "Als gesehen markieren" : "Sichtung bearbeiten",
                              symbol: discovery == nil ? "plus" : "pencil") { edit = true }
                    .padding().frame(maxWidth: 620)
            }
            .sheet(isPresented: $edit) { DiscoveryForm(plate: plate) {} }
            .confirmationDialog("Sichtung von \(plate.code) löschen?", isPresented: $remove, titleVisibility: .visible) {
                Button("Entfernen", role: .destructive) {
                    do { try journal.discover(plate.code, entry: nil) }
                    catch { saveFailed = true }
                }
            }
            .saveErrorAlert($saveFailed)
        }
    }
}

private struct DiscoveryForm: View {
    let plate: Plate
    let onSave: () -> Void
    @Environment(Journal.self) private var journal
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Discovery()
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                HStack(spacing: 14) {
                    PlateSign(code: plate.code)
                    Text(plate.name).font(.headline)
                }
                Section {
                    DatePicker("Gesehen am", selection: $draft.date, in: ...Date.now, displayedComponents: .date)
                    TextField("Fundort (optional)", text: $draft.place)
                } footer: {
                    Text("Du speicherst eine Sichtung pro Kürzel auf diesem Gerät.")
                }
            }
            .navigationTitle("Sichtung").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { DismissButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern", systemImage: "checkmark") {
                        do {
                            try journal.discover(plate.id, entry: draft)
                            dismiss()
                            onSave()
                        } catch { saveFailed = true }
                    }
                }
            }
            .saveErrorAlert($saveFailed)
            .onAppear { draft = journal.progress.discoveries[plate.id] ?? Discovery() }
        }
        .presentationDetents([.medium, .large])
    }
}
