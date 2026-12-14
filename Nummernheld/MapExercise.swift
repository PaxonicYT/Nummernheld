import SwiftUI

struct MapExercise: View {
    let question: Question
    let choice: String?
    let submit: (String) -> Void

    @State private var selection: District?
    @State private var showList = false
    @State private var query = ""

    var body: some View {
        let plate = question.plate
        HStack(spacing: 16) {
            PlateSign(code: plate.code, height: 54)
            Text(question.mode.prompt).font(.headline)
            Spacer(minLength: 0)
        }
        .sensoryFeedback(trigger: choice) { _, value in
            guard let value else { return nil }
            return question.acceptsDistrict(value) ? .success : .error
        }
        .sheet(isPresented: $showList) {
            NavigationStack {
                List(District.all.filter { query.isEmpty || $0.name.localizedStandardContains(query) }) { item in
                    Button {
                        selection = item
                        showList = false
                    } label: {
                        HStack {
                            Text(item.name).foregroundStyle(Color.ink)
                            if selection?.id == item.id { Image(systemName: "checkmark") }
                        }
                    }
                }
                .navigationTitle("Gebiet wählen")
                .searchable(text: $query, prompt: "Kreis oder Stadt suchen")
                .toolbar { ToolbarItem { DismissButton() } }
            }
        }
        DistrictMap(highlights: choice == nil ? [] : Set(plate.areas),
                    interactive: true, selectedID: selection?.id) { district in
            if choice == nil { selection = district }
        }
        .id(choice != nil)
        .containerRelativeFrame(.vertical) { height, _ in min(420, max(260, height * 0.51)) }
        .padding(.vertical, 8).panel()
        .accessibilityLabel("Deutschlandkarte. Alternativ ein Gebiet über die Liste wählen.")
        MapCredit().padding(.top, -12)
        if let choice {
            let correct = question.acceptsDistrict(choice)
            VStack(spacing: 7) {
                Label(correct ? "Richtig!" : "Deine Wahl war falsch",
                      systemImage: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.headline).foregroundStyle(correct ? Color.mintInk : Color.red)
                if let selection { Text(selection.name).font(.subheadline) }
                Text("\(plate.code) · \(plate.highlightedName)").font(.title3.bold())
                Text(plate.districts.joined(separator: " · ")).font(.subheadline)
                Text(plate.region).font(.footnote).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
        } else {
            Button { showList = true } label: {
                Label(selection?.name ?? "Gebiet aus Liste wählen", systemImage: "list.bullet")
                    .font(.headline)
            }
            .buttonStyle(.glass)
            if let selection {
                PrimaryAction(title: "Prüfen", symbol: "checkmark") { submit(selection.id) }
            } else {
                Text("Tippe auf einen Kreis oder eine Stadt. Bei mehreren passenden Gebieten genügt eines.")
                    .multilineTextAlignment(.center).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
