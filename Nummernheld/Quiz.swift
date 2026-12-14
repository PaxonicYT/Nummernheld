import SwiftUI

struct Quiz: View {
    @State private var round: Round

    init(round: Round) {
        _round = State(initialValue: round)
    }
    @Environment(Journal.self) private var journal
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @AppStorage("typePlateCodes") private var typeCodes = false
    @State private var input = ""
    @State private var choice: String?
    @State private var flipped = false
    @State private var mistakes: [Question] = []
    @State private var stop = false
    @State private var saveFailed = false

    private var finished: Bool { index == round.questions.count }

    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 20) {
                        Color.clear.frame(height: 1).id("top")
                        if finished {
                            result
                        } else {
                            exercise(round.questions[index])
                        }
                    }
                    .padding(.horizontal, 22).padding(.bottom)
                    .frame(maxWidth: 580).frame(maxWidth: .infinity)
                }
                .onChange(of: index) { reader.scrollTo("top") }
                .safeAreaInset(edge: .bottom) {
                    if !finished {
                        let question = round.questions[index]
                        if choice != nil {
                            PrimaryAction(title: index == round.questions.count - 1 ? "Auswertung" : "Weiter") {
                                advance()
                            }.padding().frame(maxWidth: 580)
                        } else if question.mode == .cards && flipped {
                            HStack {
                                Button("Nochmal", systemImage: "arrow.uturn.backward") {
                                    if record(question, correct: false) { advance() }
                                }.buttonStyle(.glass)
                                Button("Gewusst", systemImage: "checkmark") {
                                    if record(question, correct: true) { advance() }
                                }.buttonStyle(.glassProminent)
                            }.font(.headline).controlSize(.large).padding()
                        }
                    }
                }
            }
            .background { Sky() }
            .navigationTitle(round.title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen", systemImage: "xmark") {
                        if finished || (index == 0 && choice == nil) { dismiss() } else { stop = true }
                    }
                }
            }
            .saveErrorAlert($saveFailed)
            .confirmationDialog("Runde beenden?", isPresented: $stop, titleVisibility: .visible) {
                Button("Runde beenden", role: .destructive) { dismiss() }
            } message: { Text("Deine bisherigen Antworten bleiben gespeichert.") }
        }
    }

    private func record(_ question: Question, correct: Bool, acceptedCode: String? = nil) -> Bool {
        let score = round.questions.count - mistakes.count - (correct ? 0 : 1)
        let dailyResult = index == round.questions.count - 1 ? round.day.map { ($0, score) } : nil
        do {
            try journal.answer(question.plate.code, mode: question.mode, correct: correct,
                               acceptedCode: acceptedCode, dailyResult: dailyResult)
            if !correct { mistakes.append(question) }
            return true
        } catch {
            saveFailed = true
            return false
        }
    }

    private func submit(_ value: String, for question: Question) {
        guard choice == nil else { return }
        let acceptedCode = question.matchingCode(value)?.code
        let correct = question.mode == .map
            ? question.acceptsDistrict(value)
            : value == question.answer || acceptedCode != nil
        if record(question, correct: correct, acceptedCode: acceptedCode) { choice = value }
    }

    private func advance() {
        input = ""
        choice = nil
        flipped = false
        index += 1
    }

    @ViewBuilder private func exercise(_ q: Question) -> some View {
        HStack {
            ProgressView(value: Double(index + 1), total: Double(round.questions.count))
            Text("\(index + 1) / \(round.questions.count)").font(.subheadline.bold()).monospacedDigit()
        }
        if q.mode == .map {
            MapExercise(question: q, choice: choice) { submit($0, for: q) }
                .id(q.id)
        } else {
            standardExercise(q)
        }
    }

    @ViewBuilder private func standardExercise(_ q: Question) -> some View {
        Text(q.mode.prompt).font(.title2.bold()).multilineTextAlignment(.center)
        VStack(spacing: 18) {
            if q.mode == .code {
                Text(q.plate.name).font(.largeTitle.bold()).multilineTextAlignment(.center)
                if let hint = q.districtHint {
                    Text(hint).font(.subheadline).multilineTextAlignment(.center)
                } else if q.plate.kind != .regional {
                    Text(q.plate.kind.title).font(.subheadline).foregroundStyle(.secondary)
                }
            } else {
                PlateSign(code: q.plate.code, height: 92)
            }
            if flipped { solution(q.plate) }
        }
        .padding(26).frame(maxWidth: .infinity, minHeight: 165)
        .panel()
        .contentTransition(.opacity)
        .onTapGesture {
            if q.mode == .cards { withAnimation { flipped = true } }
        }
        if q.mode == .cards {
            if !flipped {
                PrimaryAction(title: "Karte umdrehen", symbol: "arrow.triangle.2.circlepath") {
                    withAnimation { flipped = true }
                }
            }
        } else {
            if q.mode == .code && choice == nil {
                Picker("Antwortformat", selection: $typeCodes) {
                    Text("Auswahl").tag(false)
                    Text("Eintippen").tag(true)
                }.pickerStyle(.segmented)
            }
            Group {
                if q.mode == .code && typeCodes {
                    codeEntry(q)
                } else {
                    options(q)
                }
            }
            .sensoryFeedback(trigger: choice) { _, value in
                guard let value else { return nil }
                return value == q.answer || q.matchingCode(value) != nil ? .success : .error
            }
            if let choice {
                let submitted = q.matchingCode(choice)
                let correct = choice == q.answer || submitted != nil
                VStack(spacing: 6) {
                    Text(correct ? "Richtig!" : "Richtig ist \(q.answer).")
                        .foregroundStyle(correct ? Color.mintInk : Color.ink).font(.headline)
                    solution(submitted ?? q.plate)
                    if submitted != nil && submitted != q.plate {
                        Text("Auch \(q.plate.code) passt hier.").font(.subheadline)
                    }
                }.multilineTextAlignment(.center)
            }
        }
    }

    @ViewBuilder private func codeEntry(_ q: Question) -> some View {
        if let choice {
            Text("Deine Antwort: \(choice)").font(.headline)
        } else {
            let code = input.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            let valid = (1...3).contains(code.count)
            let checkInput = {
                guard valid, choice == nil else { return }
                submit(code, for: q)
            }
            TextField("Kürzel", text: $input)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center).font(.title.bold())
                .padding().panel()
                .submitLabel(.done).onSubmit(checkInput)
            PrimaryAction(title: "Prüfen", symbol: "checkmark", action: checkInput)
                .disabled(!valid)
            Button("Auflösen und als Fehler merken") {
                submit("–", for: q)
            }.font(.subheadline)
        }
    }

    private func options(_ q: Question) -> some View {
        VStack(spacing: 11) {
            ForEach(q.options, id: \.self) { option in
                let right = q.answer == option
                let active = choice != nil && (choice == option || right)
                let color: Color = right ? .mintInk : .red
                Button {
                    submit(option, for: q)
                } label: {
                    HStack(spacing: 10) {
                        if q.mode == .code {
                            PlateSign(code: option, height: 34)
                        } else {
                            Text(option).font(.headline).multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: active ? (right ? "checkmark.circle.fill" : "xmark.circle.fill") : "circle")
                            .font(.title3).foregroundStyle(active ? color : .secondary.opacity(0.35))
                    }
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .frame(minHeight: 57)
                    .panel(active ? color.opacity(0.15) : .paper, radius: 19)
                    .overlay { if active { RoundedRectangle(cornerRadius: 19).stroke(color, lineWidth: 1.5) } }
                }
                .buttonStyle(.plain)
                .accessibilityValue(active ? (right ? "Richtig" : "Falsch") : "")
            }
        }
    }

    private func solution(_ plate: Plate) -> some View {
        VStack(spacing: 5) {
            Text("\(plate.code) · \(plate.highlightedName)").font(.title3.bold())
            if plate.mnemonic != nil && plate.name != plate.region { Text(plate.name).font(.headline) }
            if plate.region != plate.name { Text(plate.region).foregroundStyle(.secondary) }
            if !plate.districts.isEmpty {
                Text(plate.districts.joined(separator: " · ")).font(.footnote).foregroundStyle(.secondary)
            }
        }.multilineTextAlignment(.center)
    }

    private var result: some View {
        VStack(spacing: 22) {
            Image(systemName: mistakes.isEmpty ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 66)).foregroundStyle(Color.orange.gradient)
            Text("Runde geschafft!").font(.largeTitle.bold())
            Text("\(round.questions.count - mistakes.count) von \(round.questions.count) richtig")
                .font(.title2.bold()).foregroundStyle(Color.brand)
            if round.day != nil {
                DailySeries(scores: journal.progress.dailyScores).padding().panel()
            }
            if !mistakes.isEmpty {
                PrimaryAction(title: "Fehler wiederholen", symbol: "arrow.clockwise") {
                    let questions = mistakes.shuffled().map {
                        Question($0.plate, mode: $0.mode, catalog: .shared, pool: Catalog.shared.plates)
                    }
                    round = Round(title: "Wiederholung", questions: questions)
                    index = 0
                    mistakes = []
                }
                ForEach(mistakes) { question in
                    HStack {
                        PlateSign(code: question.plate.code)
                        VStack(alignment: .leading) {
                            Text(question.plate.name).font(.headline)
                            Text(question.mode.title).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }.padding().panel()
                }
            }
            Button("Fertig") { dismiss() }.buttonStyle(.glass).controlSize(.large)
        }
    }
}
