import SwiftUI

@main
struct TeaRoomApp: App {
    @StateObject private var store = TeaStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}
