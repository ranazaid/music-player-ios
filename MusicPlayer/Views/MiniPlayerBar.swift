import SwiftUI

/// Compact playback bar docked above the tab bar; tapping it opens the full
/// now-playing screen.
struct MiniPlayerBar: View {

    let onExpand: () -> Void

    @EnvironmentObject private var player: PlayerEngine

    var body: some View {
        if let track = player.currentTrack {
            HStack(spacing: 12) {
                ArtworkView(seed: track.artworkSeed, size: 100)
                    .frame(width: 42, height: 42)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(track.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                }

                Button {
                    player.skipForward()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.title3)
                }
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(alignment: .bottom) {
                // Thin progress line along the bar's bottom edge.
                GeometryReader { proxy in
                    let fraction = player.duration > 0 ? player.currentTime / player.duration : 0
                    Capsule()
                        .fill(.tint)
                        .frame(width: proxy.size.width * fraction, height: 2)
                }
                .frame(height: 2)
                .padding(.horizontal, 14)
                .padding(.bottom, 4)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
            .contentShape(Rectangle())
            .onTapGesture(perform: onExpand)
        }
    }
}
