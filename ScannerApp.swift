import SwiftUI

@main
struct ScannerApp: App {
    @StateObject private var store = ListStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(.light)
                .tint(Theme.red)
        }
    }
}
