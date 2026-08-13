import Foundation
import MediaPlayer
import UIKit

/// Lock-screen / Control Center integration: publishes track metadata to
/// MPNowPlayingInfoCenter and routes remote commands (play/pause/skip/seek)
/// back into the player.
final class NowPlayingCenter {

    struct Handlers {
        var onPlay: () -> Void = {}
        var onPause: () -> Void = {}
        var onToggle: () -> Void = {}
        var onNext: () -> Void = {}
        var onPrevious: () -> Void = {}
        var onSeek: (TimeInterval) -> Void = { _ in }
    }

    private let commandCenter = MPRemoteCommandCenter.shared()
    private let infoCenter = MPNowPlayingInfoCenter.default()

    func configure(handlers: Handlers) {
        commandCenter.playCommand.addTarget { _ in
            handlers.onPlay()
            return .success
        }
        commandCenter.pauseCommand.addTarget { _ in
            handlers.onPause()
            return .success
        }
        commandCenter.togglePlayPauseCommand.addTarget { _ in
            handlers.onToggle()
            return .success
        }
        commandCenter.nextTrackCommand.addTarget { _ in
            handlers.onNext()
            return .success
        }
        commandCenter.previousTrackCommand.addTarget { _ in
            handlers.onPrevious()
            return .success
        }
        commandCenter.changePlaybackPositionCommand.addTarget { event in
            guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            handlers.onSeek(positionEvent.positionTime)
            return .success
        }
    }

    func update(track: Track?, currentTime: TimeInterval, isPlaying: Bool) {
        guard let track else {
            infoCenter.nowPlayingInfo = nil
            return
        }

        let artworkImage = ArtworkGenerator.image(seed: track.artworkSeed, size: 600)
        let artwork = MPMediaItemArtwork(boundsSize: artworkImage.size) { _ in artworkImage }

        infoCenter.nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.albumTitle,
            MPMediaItemPropertyPlaybackDuration: track.duration,
            MPMediaItemPropertyArtwork: artwork,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
    }
}
