import SwiftUI

@main
struct NummernheldApp: App {
    @State private var journal = Journal()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(journal)
                .environment(\.locale, Locale(identifier: "de_DE"))
                .fontDesign(.rounded)
                .tint(.brand)
                .alert("Speicherfehler", isPresented: Binding(
                    get: { journal.error != nil },
                    set: { if !$0 { journal.error = nil } }
                )) { Button("OK") {} } message: { Text(journal.error ?? "") }
        }
    }
}
