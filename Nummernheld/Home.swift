import SwiftUI

struct Home: View {
    @Environment(Journal.self) private var journal
    @Environment(\.dynamicTypeSize) private var type
    @Binding var tab: SectionTab
    @State private var round: Round?
    @State private var showStats = false
    @State private var scope = "Deutschland"
    private let catalog = Catalog.shared

    private var pool: [Plate] {
        switch scope {
        case "Deutschland": catalog.regional
        case "Sonderzeichen": catalog.plates.filter { $0.kind == .special }
        case "Historisch": catalog.plates.filter { $0.kind == .historic }
        default: catalog.regional.filter { $0.states.contains(scope) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Nummernheld")
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        .minimumScaleFactor(0.65).lineLimit(1)
                        .foregroundStyle(Color.ink)
                    Spacer()
                    Button("Statistik", systemImage: "chart.bar.fill") { showStats = true }
                        .font(.title3).labelStyle(.iconOnly)
                        .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                }
                TimelineView(.everyMinute) { context in
                    let day = Round.today(context.date)
                    DailyBanner(score: journal.progress.dailyScores[day]) {
                        round = .daily(day)
                    }
                }
                HStack(spacing: 0) {
                    Metric(title: "Gelernt", value: journal.progress.practice.values.filter(\.mastered).count,
                           icon: "graduationcap.fill", color: .brand) { showStats = true }
                    Divider().frame(height: 40)
                    Metric(title: "Gesammelt", value: journal.progress.discoveries.count,
                           icon: "rectangle.stack.fill", color: .mintInk) { tab = .album }
                }
                .padding(.vertical, 16)
                .panel()
                HStack {
                    Text("Training").heading()
                    Spacer(minLength: 4)
                    Menu {
                        Picker("Lerngebiet", selection: $scope) {
                            Text("Deutschland").tag("Deutschland")
                            Section("Bundesländer") {
                                ForEach(catalog.states, id: \.self) { Text($0) }
                            }
                            Section("Weitere") {
                                Text("Sonderzeichen").tag("Sonderzeichen")
                                Text("Historisch").tag("Historisch")
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(scope).lineLimit(1).minimumScaleFactor(0.7)
                            Image(systemName: "chevron.down").font(.caption2.bold())
                        }.font(.subheadline.bold())
                    }.buttonStyle(.glass)
                }.padding(.top, 4)
                let columns = type >= .xxxLarge ? [GridItem(.flexible())] :
                    [GridItem(.flexible(), spacing: 14), GridItem(.flexible())]
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Mode.allCases, id: \.self) { mode in
                        Button {
                            let candidates = mode == .state ? catalog.regional : pool
                            round = .practice(mode, pool: candidates, progress: journal.progress)
                        } label: {
                            ModeTile(mode: mode)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, -5)
                if scope != "Deutschland" {
                    Text("Lerngebiet mit \(pool.count) Kürzeln. Bundesländer und Tagesquiz nutzen immer ganz Deutschland.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                let review = catalog.plates.filter { journal.progress.practice[$0.id]?.needsReview == true }
                if !review.isEmpty {
                    Button {
                        round = .practice(.origin, pool: review, progress: journal.progress, title: "Fehler üben")
                    } label: {
                        HStack {
                            Label("Fehler üben (\(review.count))", systemImage: "arrow.counterclockwise")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }.font(.headline).padding().panel()
                    }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background { Sky() }
        .sheet(isPresented: $showStats) { Statistics() }
        .fullScreenCover(item: $round) { Quiz(round: $0) }
    }
}

private struct DailyBanner: View {
    let score: Int?
    let start: () -> Void
    var body: some View {
        Button(action: start) {
            Color.clear.aspectRatio(2, contentMode: .fit)
                .frame(minHeight: 166)
                .background {
                    Image("Alpen").resizable().scaledToFill()
                        .overlay { LinearGradient(colors: [.black.opacity(0.17), .clear], startPoint: .leading, endPoint: .center) }
                }
                .overlay(alignment: .leading) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(score == nil ? "10 FRAGEN" : "\(score!) / 10 RICHTIG", systemImage: "flag.checkered")
                            .font(.system(size: 12, weight: .heavy)).tracking(1)
                            .foregroundStyle(Color(red: 1, green: 0.88, blue: 0.5))
                        Text("Tagesquiz").font(.system(.title, design: .rounded, weight: .heavy))
                            .lineLimit(1).minimumScaleFactor(0.65)
                        HStack(spacing: 10) {
                            Text(score == nil ? "Starten" : "Nochmal")
                            Image(systemName: "arrow.right")
                        }
                        .font(.headline)
                        .padding(.horizontal, 19).padding(.vertical, 12)
                        .glassEffect(.clear.tint(.white.opacity(0.18)).interactive())
                        .padding(.top, 11)
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .padding(.leading, 22)
                    .frame(maxWidth: 250, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .foregroundStyle(.white)
                }
                .clipShape(.rect(cornerRadius: 28))
                .shadow(color: Color.brand.opacity(0.2), radius: 10, y: 6)
        }.buttonStyle(.plain)
    }
}

private struct Metric: View {
    let title: String
    let value: Int
    let icon: String
    let color: Color
    let action: () -> Void
    @Environment(\.dynamicTypeSize) var type

    var body: some View {
        Button(action: action) {
            let layout = type >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                ZStack {
                    Circle().stroke(color.opacity(0.14), lineWidth: 4)
                    Circle().trim(from: 0, to: Double(value) / Double(Catalog.shared.plates.count))
                        .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: icon).foregroundStyle(color)
                }.frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(value)").font(.title3.bold())
                        Text("/ \(Catalog.shared.plates.count)").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                    }.lineLimit(1).minimumScaleFactor(0.7)
                    Text(title).font(.footnote.weight(.medium)).foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }.buttonStyle(.plain)
    }
}

private struct ModeTile: View {
    let mode: Mode
    @Environment(\.colorScheme) var scheme
    var color: Color {
        switch mode {
        case .origin: .blue
        case .code: .orange
        case .state: .teal
        case .cards: .purple
        }
    }

    @ViewBuilder private var artwork: some View {
        switch mode {
        case .origin:
            PlateSign(code: "HH", height: 33).rotationEffect(.degrees(-9))
        case .code:
            Image(systemName: "mappin.and.ellipse")
                .font(.system(size: 42, weight: .bold)).foregroundStyle(.orange.gradient)
        case .state:
            Image(systemName: "map.fill")
                .font(.system(size: 38, weight: .bold)).foregroundStyle(.teal.gradient)
                .rotationEffect(.degrees(-8))
        case .cards:
            ZStack {
                RoundedRectangle(cornerRadius: 7).fill(.purple.opacity(0.4)).rotationEffect(.degrees(-15)).offset(x: -6, y: -3)
                RoundedRectangle(cornerRadius: 7).fill(.purple.gradient)
                    .overlay { Image(systemName: "questionmark").font(.title3.bold()).foregroundStyle(.white) }
                    .rotationEffect(.degrees(9)).offset(x: 4, y: 2)
            }.frame(width: 46, height: 33).padding(.leading, 7)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                artwork.shadow(color: color.opacity(0.2), radius: 4, y: 4)
                    .frame(height: 46)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.subheadline.bold())
                    .foregroundStyle(Color.ink.opacity(0.48))
            }.padding(.bottom, 8)
            Text(mode.rawValue).font(.headline.bold()).lineLimit(1).minimumScaleFactor(0.73)
            Text(mode.subtitle).font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.73)
        }
        .foregroundStyle(Color.ink)
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background {
            LinearGradient(colors: [color.opacity(scheme == .light ? 0.19 : 0.26), color.opacity(0.06)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            .clipShape(.rect(cornerRadius: 24))
        }
        .panel()
    }
}
