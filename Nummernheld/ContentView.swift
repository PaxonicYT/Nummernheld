import SwiftUI

enum SectionTab: Hashable { case learn, album, map, search }

struct ContentView: View {
    @State private var tab = SectionTab.learn
    var body: some View {
        TabView(selection: $tab) {
            Tab("Lernen", systemImage: "graduationcap.fill", value: .learn) {
                Home(tab: $tab)
            }
            Tab("Sammlung", systemImage: "rectangle.stack.fill", value: .album) {
                Album()
            }
            Tab("Karte", systemImage: "map.fill", value: .map) {
                Atlas()
            }
            Tab("Suche", systemImage: "magnifyingglass", value: .search, role: .search) {
                SearchPage()
            }
        }
    }
}

#Preview {
    ContentView().environment(Journal())
}
