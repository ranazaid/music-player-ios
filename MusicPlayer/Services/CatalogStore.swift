import Foundation

/// Loads the bundled mock catalog and resolves cross-references so every
/// `Track` carries its artist, album and duration. In the production
/// prototype this layer fronted a streaming catalog API.
final class CatalogStore {

    let albums: [Album]
    let playlists: [Playlist]
    let tones: [ToneRecipe]

    private let tracksByID: [String: Track]

    init(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: "catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              var catalog = try? JSONDecoder().decode(Catalog.self, from: data) else {
            fatalError("catalog.json is missing or malformed")
        }

        let tonesByID = Dictionary(uniqueKeysWithValues: catalog.tones.map { ($0.id, $0) })

        // Denormalise album context onto each track.
        for albumIndex in catalog.albums.indices {
            let album = catalog.albums[albumIndex]
            for trackIndex in album.tracks.indices {
                var track = catalog.albums[albumIndex].tracks[trackIndex]
                track.artist = album.artist
                track.albumTitle = album.title
                track.artworkSeed = album.artworkSeed
                track.duration = tonesByID[track.toneID]?.duration ?? 0
                catalog.albums[albumIndex].tracks[trackIndex] = track
            }
        }

        albums = catalog.albums
        playlists = catalog.playlists
        tones = catalog.tones
        tracksByID = Dictionary(
            uniqueKeysWithValues: catalog.albums.flatMap(\.tracks).map { ($0.id, $0) }
        )
    }

    func track(withID id: String) -> Track? {
        tracksByID[id]
    }

    func tracks(in playlist: Playlist) -> [Track] {
        playlist.trackIDs.compactMap { tracksByID[$0] }
    }

    func tone(withID id: String) -> ToneRecipe? {
        tones.first { $0.id == id }
    }
}
