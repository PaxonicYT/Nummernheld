import SwiftUI

struct DailySeries: View {
    let scores: [String: Int]
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        TimelineView(.everyMinute) { context in
            let history = DailyHistory(scores: scores, now: context.date)
            let done = history.week.last?.score != nil
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "flame.fill")
                        .font(.title2)
                        .foregroundStyle(history.current > 0 ? Color.orange : .secondary)
                        .frame(width: 44, height: 44)
                        .background(.orange.opacity(0.13), in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(history.current == 0 ? "Starte deine Serie" : days(history.current) + " in Folge")
                            .font(.headline)
                        Text("Rekord · " + days(history.record))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                if type.isAccessibilitySize {
                    ForEach(history.week) { day in
                        LabeledContent(day.date.formatted(.dateTime.weekday(.wide)), value: result(day))
                    }
                } else {
                    HStack(spacing: 3) {
                        ForEach(history.week) { day in
                            let today = day.id == history.week.last?.id
                            VStack(spacing: 5) {
                                Text(day.date, format: .dateTime.weekday(.abbreviated))
                                    .font(.caption.bold()).foregroundStyle(today ? Color.brand : .secondary)
                                Text(day.score.map(String.init) ?? "–")
                                    .font(.subheadline.bold().monospacedDigit())
                                    .foregroundStyle(day.score == nil ? .secondary : Color.mintInk)
                                    .frame(width: 32, height: 32)
                                    .background(day.score == nil ? .secondary.opacity(0.10) : Color.mintInk.opacity(0.14), in: .circle)
                                    .overlay { if today { Circle().stroke(Color.brand, lineWidth: 1.5) } }
                            }
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day().month()))
                            .accessibilityValue(result(day))
                        }
                    }
                }
                Text(done ? "Heute geschafft! Die Zahlen zeigen deine Tagesbestwerte von 10 Punkten."
                     : "Schließe täglich das Tagesquiz ab. Jeder Tag zählt einmal, egal wie viele Punkte du holst.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func days(_ value: Int) -> String { value == 1 ? "1 Tag" : "\(value) Tage" }

    private func result(_ day: DailyHistory.Day) -> String {
        day.score.map { "\($0) von 10" } ?? "Offen"
    }
}
