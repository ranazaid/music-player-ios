import SwiftUI

/// Tab shell with the mini player floating above the tab bar and the
/// now-playing screen presented as a sheet.
struct RootView: View {

    let catalog: CatalogStore

    @EnvironmentObject private var player: PlayerEngine
    @State private var isShowingNowPlaying = false

    var body: some View {
        TabView {
            LibraryView(catalog: catalog)
                .tabItem { Label("Library", systemImage: "square.stack.fill") }

            PlaylistsView(catalog: catalog)
                .tabItem { Label("Playlists", systemImage: "music.note.list") }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if player.currentTrack != nil {
                MiniPlayerBar {
                    isShowingNowPlaying = true
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: player.currentTrack)
        .sheet(isPresented: $isShowingNowPlaying) {
            NowPlayingView()
        }
    }
}
