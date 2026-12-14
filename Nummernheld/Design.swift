import SwiftUI

extension Color {
    static let brand = Color(light: Color(red: 0.02, green: 0.34, blue: 0.84), dark: Color(red: 0.35, green: 0.71, blue: 1))
    static let ink = Color(light: Color(red: 0.055, green: 0.12, blue: 0.24), dark: .white)
    static let mintInk = Color(light: Color(red: 0, green: 0.49, blue: 0.37), dark: .mint)
    static let paper = Color(light: .white.opacity(0.82), dark: .white.opacity(0.085))
}

struct Sky: View {
    @Environment(\.colorScheme) var scheme
    var body: some View {
        LinearGradient(colors: scheme == .light
                       ? [Color(red: 0.85, green: 0.92, blue: 1), Color(red: 0.95, green: 0.97, blue: 1), Color(red: 0.91, green: 0.94, blue: 0.99)]
                       : [Color(red: 0.04, green: 0.11, blue: 0.22), Color(red: 0.035, green: 0.045, blue: 0.08)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
        .ignoresSafeArea()
    }
}

extension View {
    func panel(_ color: Color = .paper, radius: CGFloat = 24) -> some View {
        background(color, in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(.white.opacity(0.32), lineWidth: 0.7) }
            .shadow(color: .black.opacity(0.035), radius: 8, y: 4)
    }

    func heading() -> some View {
        font(.title2.bold()).foregroundStyle(Color.ink)
    }
}

struct PlateSign: View {
    let code: String
    var height: CGFloat = 36

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: height * 0.055) {
                Canvas { context, size in
                    for i in 0..<12 {
                        let angle = Double(i) * .pi / 6
                        let square = CGRect(x: (0.445 + cos(angle) * 0.44) * size.width,
                                            y: (0.445 + sin(angle) * 0.44) * size.height,
                                            width: size.width * 0.11, height: size.height * 0.11)
                        context.fill(Path(ellipseIn: square), with: .color(.yellow))
                    }
                }
                .frame(width: height * 0.26, height: height * 0.26)
                Text("D").font(.system(size: height * 0.28, weight: .bold)).foregroundStyle(.white)
            }
            .frame(width: height * 0.39, height: height)
            .background(Color(red: 0.01, green: 0.19, blue: 0.64))
            Text(code)
                .font(.system(size: height * 0.72, weight: .bold, design: .default).width(.condensed))
                .lineLimit(1).minimumScaleFactor(0.65)
                .foregroundStyle(Color(white: 0.07))
                .padding(.horizontal, height * 0.085)
                .frame(width: height * 1.58)
        }
        .background(LinearGradient(colors: [.white, Color(white: 0.93)], startPoint: .top, endPoint: .bottom))
        .clipShape(.rect(cornerRadius: height * 0.14))
        .overlay {
            RoundedRectangle(cornerRadius: height * 0.14)
                .strokeBorder(Color(white: 0.12), lineWidth: max(1.2, height * 0.046))
        }
        .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Kennzeichen \(code)")
    }
}

struct DismissButton: View {
    @Environment(\.dismiss) var dismiss
    var body: some View {
        Button("Schließen", systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly)
    }
}

struct PrimaryAction: View {
    let title: String
    var symbol = "arrow.right"
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Image(systemName: symbol)
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 34)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
    }
}

extension Color {
    init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { traits in
            UIColor(traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension Plate {
    /// Only reveal the source letters once the learner has answered.
    var highlightedName: Text {
        let source = mnemonic ?? name
        var hint = AttributedString(source)
        for index in emphasis ?? [] where source.indices.count > index {
            let start = hint.characters.index(hint.startIndex, offsetBy: index)
            let end = hint.characters.index(after: start)
            hint[start..<end].foregroundColor = .brand
            hint[start..<end].inlinePresentationIntent = .stronglyEmphasized
        }
        return Text(hint)
    }
}

extension View {
    func saveErrorAlert(_ failed: Binding<Bool>) -> some View {
        alert("Änderung nicht gespeichert", isPresented: failed) {
            Button("OK") {}
        } message: {
            Text("Dein bisheriger Stand bleibt erhalten. Prüfe den freien Speicherplatz und versuche es erneut.")
        }
    }
}
