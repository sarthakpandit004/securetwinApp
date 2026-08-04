import SwiftUI

@main
struct SecureWealthTwinApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .preferredColorScheme(appState.darkMode ? .dark : .light)
        }
    }
}
