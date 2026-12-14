import SwiftUI

struct District: Identifiable {
    let id: String
    let name: String
    let path: Path
    let marker: CGPoint

    static let all: [District] = {
        let data: [DistrictShape] = Catalog.load("Kreise", from: Bundle.main.resourceURL!)
        return data.map { district in
            var path = Path()
            for ring in district.rings {
                path.move(to: CGPoint(x: ring[0], y: ring[1]))
                for i in stride(from: 2, to: ring.count, by: 2) {
                    path.addLine(to: CGPoint(x: ring[i], y: ring[i + 1]))
                }
                path.closeSubpath()
            }
            return District(id: district.id, name: district.name, path: path, marker: district.marker)
        }
    }()
}

struct Atlas: View {
    @Environment(Journal.self) private var journal
    @Environment(\.verticalSizeClass) private var verticalSize
    @State private var district: District?
    @State private var list = false
    @State private var query = ""

    var body: some View {
        let highlights = Set(journal.progress.discoveries.keys.flatMap { Catalog.shared.byCode[$0]?.areas ?? [] })
        NavigationStack {
            let compact = verticalSize == .compact
            let layout = compact ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 10))
            layout {
                if compact {
                    DistrictMap(highlights: highlights, interactive: true) { district = $0 }
                }
                VStack(spacing: 10) {
                    HStack {
                        Label("\(highlights.count) von \(District.all.count) Gebieten", systemImage: "square.fill")
                            .font(.subheadline.bold()).foregroundStyle(Color.mintInk)
                        Spacer()
                        Button("Kreisliste", systemImage: "list.bullet") { list = true }.buttonStyle(.glass)
                    }.padding(.horizontal)
                    if !compact {
                        DistrictMap(highlights: highlights, interactive: true) { district = $0 }
                    }
                    Text("Tippe auf ein Gebiet, um seine Kürzel zu sehen. Grün zeigt alle möglichen Herkunftsgebiete deiner Sammlung.")
                        .multilineTextAlignment(.center).font(.footnote).foregroundStyle(.secondary)
                        .padding(.horizontal)
                    MapCredit().padding(.bottom, 6)
                }.frame(maxWidth: compact ? 300 : .infinity)
            }
            .background { Sky() }
            .navigationTitle("Karte").navigationBarTitleDisplayMode(.inline)
            .sheet(item: $district) { DistrictSheet(district: $0) }
            .sheet(isPresented: $list) {
                NavigationStack {
                    List(District.all.filter { query.isEmpty || $0.name.localizedStandardContains(query) }) { item in
                        NavigationLink {
                            DistrictList(district: item)
                        } label: {
                            Text(item.name)
                            if highlights.contains(item.id) { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.mintInk) }
                        }
                    }
                    .navigationTitle("Kreise und Städte")
                    .searchable(text: $query, prompt: "Gebiet suchen")
                    .toolbar { ToolbarItem { DismissButton() } }
                }
            }
        }
    }
}

private struct DistrictSheet: View {
    let district: District
    var body: some View {
        NavigationStack {
            DistrictList(district: district)
                .toolbar { ToolbarItem { DismissButton() } }
        }.presentationDetents([.medium, .large])
    }
}

private struct DistrictList: View {
    let district: District
    @State private var selected: Plate?
    var body: some View {
        List {
            Section(district.name) {
                ForEach(Catalog.shared.regional.filter { $0.areas.contains(district.id) }) { p in
                    Button { selected = p } label: { PlateRow(plate: p) }
                }
            }
        }
        .navigationTitle("Kennzeichen").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selected) { PlateDetails(plate: $0) }
    }
}

struct DistrictMap: View {
    let highlights: Set<String>
    let interactive: Bool
    var selectedID: String?
    var select: (District) -> Void = { _ in }
    @Environment(\.colorScheme) var scheme
    @State private var zoom: CGFloat = 1
    @State private var offset = CGSize.zero
    @GestureState private var drag = CGSize.zero
    @GestureState private var pinch: CGFloat = 1

    // Coordinates in Kreise.json are projected in 100-metre units, with north at the top.
    private let bounds = CGSize(width: 6409, height: 8656)

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let factor = min(16, max(1, zoom * pinch))
            let scale = min(size.width / bounds.width, size.height / bounds.height) * 0.96 * factor
            let origin = CGPoint(x: (size.width - bounds.width * scale) / 2 + offset.width + drag.width,
                                 y: (size.height - bounds.height * scale) / 2 + offset.height + drag.height)
            let transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: origin.x, ty: origin.y)
            Canvas { ctx, _ in
                ctx.concatenate(transform)
                let empty = scheme == .light ? Color(red: 0.68, green: 0.79, blue: 0.93) : Color(red: 0.18, green: 0.31, blue: 0.47)
                for district in District.all {
                    let hit = highlights.contains(district.id)
                    let selected = district.id == selectedID
                    let color: Color = hit ? .mintInk : selected ? (highlights.isEmpty ? .brand : .red) : empty
                    ctx.fill(district.path, with: .color(color), style: FillStyle(eoFill: true))
                    ctx.stroke(district.path, with: .color(.white.opacity(scheme == .light ? 0.92 : 0.5)),
                               lineWidth: (interactive ? 0.8 : 0.28) / scale)
                }
                if !interactive || selectedID != nil {
                    for d in District.all where highlights.contains(d.id) || selectedID == d.id {
                        let r = 3.5 / scale
                        let dot = Path(ellipseIn: CGRect(x: d.marker.x - r, y: d.marker.y - r, width: 2*r, height: 2*r))
                        let color: Color = highlights.contains(d.id) ? .mintInk : highlights.isEmpty ? .brand : .red
                        ctx.fill(dot, with: .color(color))
                        ctx.stroke(dot, with: .color(.white), lineWidth: 1 / scale)
                    }
                }
            }
            .clipped()
            .contentShape(.rect)
            .onTapGesture { point in
                let location = point.applying(transform.inverted())
                if let district = District.all.first(where: { $0.path.contains(location, eoFill: true) }) { select(district) }
            }
            .gesture(DragGesture().updating($drag) { value, state, _ in
                if zoom > 1 { state = value.translation }
            }.onEnded { value in
                offset = bounded(CGSize(width: offset.width + value.translation.width,
                                        height: offset.height + value.translation.height), size: size)
            }, isEnabled: zoom > 1)
            .simultaneousGesture(MagnifyGesture().updating($pinch) { value, state, _ in
                state = value.magnification
            }.onEnded { value in
                resize(zoom * value.magnification, size: size)
            })
            .onChange(of: size) { resize(1, size: size) }
            .allowsHitTesting(interactive)
            .overlay(alignment: .bottomTrailing) {
                if interactive {
                    VStack(spacing: 8) {
                        Button("Vergrößern", systemImage: "plus") { resize(zoom * 2, size: size) }.disabled(zoom >= 16)
                        Button("Verkleinern", systemImage: "minus") { resize(zoom / 2, size: size) }.disabled(zoom <= 1)
                        if zoom > 1 { Button("Zurücksetzen", systemImage: "arrow.counterclockwise") { resize(1, size: size) } }
                    }
                    .font(.headline).buttonStyle(.glass).buttonBorderShape(.circle).controlSize(size.height < 270 ? .regular : .large)
                    .labelStyle(.iconOnly).padding(.trailing, 12)
                }
            }
        }
    }

    private func bounded(_ value: CGSize, size: CGSize) -> CGSize {
        let fit = min(size.width / bounds.width, size.height / bounds.height)
        let x = max(0, (fit * bounds.width * zoom - size.width) / 2)
        let y = max(0, (fit * bounds.height * zoom - size.height) / 2)
        return CGSize(width: min(x, max(-x, value.width)), height: min(y, max(-y, value.height)))
    }

    private func resize(_ value: CGFloat, size: CGSize) {
        let old = zoom
        zoom = min(max(value, 1), 16)
        offset = bounded(CGSize(width: offset.width * zoom / old, height: offset.height * zoom / old), size: size)
    }
}

struct MapCredit: View {
    var body: some View {
        Text("© [BKG](https://www.bkg.bund.de) 2026 · [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0) · [Datenquellen](https://sgx.geodatenzentrum.de/web_public/gdz/datenquellen/datenquellen_vg_nuts.pdf) · vereinfacht")
            .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
    }
}
