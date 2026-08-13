import SwiftUI

struct PlaylistsView: View {

    let catalog: CatalogStore

    @EnvironmentObject private var player: PlayerEngine

    var body: some View {
        NavigationStack {
            List {
                ForEach(catalog.playlists) { playlist in
                    NavigationLink(value: playlist) {
                        PlaylistRow(playlist: playlist, catalog: catalog)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Playlists")
            .navigationDestination(for: Playlist.self) { playlist in
                PlaylistDetailView(playlist: playlist, catalog: catalog)
            }
        }
    }
}

private struct PlaylistRow: View {

    let playlist: Playlist
    let catalog: CatalogStore

    var body: some View {
        HStack(spacing: 14) {
            // Stacked artwork from the playlist's first tracks.
            ZStack {
                ForEach(Array(artworkSeeds.enumerated()), id: \.offset) { index, seed in
                    ArtworkView(seed: seed, size: 100)
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .offset(x: CGFloat(index) * 8 - 8)
                        .opacity(index == artworkSeeds.count - 1 ? 1 : 0.55)
                }
            }
            .frame(width: 64, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(playlist.name)
                    .font(.body.weight(.semibold))
                Text("\(playlist.trackIDs.count) tracks · \(totalDuration.playerFormatted)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var artworkSeeds: [Int] {
        Array(catalog.tracks(in: playlist).prefix(3).map(\.artworkSeed).uniqued().prefix(2))
    }

    private var totalDuration: TimeInterval {
        catalog.tracks(in: playlist).reduce(0) { $0 + $1.duration }
    }
}

private struct PlaylistDetailView: View {

    let playlist: Playlist
    let catalog: CatalogStore

    @EnvironmentObject private var player: PlayerEngine

    private var tracks: [Track] { catalog.tracks(in: playlist) }

    var body: some View {
        List {
            Section {
                Button {
                    player.play(tracks: tracks, title: playlist.name)
                } label: {
                    Label("Play All", systemImage: "play.fill")
                        .font(.body.weight(.semibold))
                }
            }

            Section {
                ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                    TrackRow(
                        track: track,
                        position: index + 1,
                        isCurrent: player.currentTrack?.id == track.id
                    ) {
                        player.play(tracks: tracks, title: playlist.name, startingAt: index)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(playlist.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private extension Sequence where Element: Hashable {
    /// Order-preserving de-duplication.
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
