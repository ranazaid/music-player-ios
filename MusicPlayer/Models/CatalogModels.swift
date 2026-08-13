import Foundation

/// Recipe for a generated demo tone: a chord rendered to WAV at first launch.
struct ToneRecipe: Codable, Identifiable, Hashable {
    let id: String
    let frequencies: [Double]
    let duration: TimeInterval
}

struct Track: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let toneID: String

    // Filled in when the catalog is resolved.
    var artist: String = ""
    var albumTitle: String = ""
    var artworkSeed: Int = 0
    var duration: TimeInterval = 0

    private enum CodingKeys: String, CodingKey {
        case id, title, toneID
    }
}

struct Album: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let artist: String
    let artworkSeed: Int
    var tracks: [Track]
}

struct Playlist: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let trackIDs: [String]
}

struct Catalog: Codable {
    let tones: [ToneRecipe]
    var albums: [Album]
    let playlists: [Playlist]
}

enum RepeatMode: CaseIterable {
    case off
    case all
    case one

    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }

    var symbolName: String {
        switch self {
        case .off, .all: return "repeat"
        case .one: return "repeat.1"
        }
    }
}

extension TimeInterval {
    /// "3:07"-style display for track times.
    var playerFormatted: String {
        let total = Int(self.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
