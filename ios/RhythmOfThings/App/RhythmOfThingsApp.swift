import SwiftUI

@main
struct RhythmOfThingsApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(appState)
                .environment(\.locale, appState.languageManager.locale)
        }
    }
}
