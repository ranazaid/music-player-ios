import SwiftUI

@main
struct MusicPlayerApp: App {

    private let catalog: CatalogStore
    @StateObject private var player: PlayerEngine

    init() {
        let catalog = CatalogStore()
        self.catalog = catalog
        _player = StateObject(wrappedValue: PlayerEngine(catalog: catalog))
    }

    var body: some Scene {
        WindowGroup {
            RootView(catalog: catalog)
                .environmentObject(player)
                .preferredColorScheme(.dark)
                .tint(.pink)
        }
    }
}
