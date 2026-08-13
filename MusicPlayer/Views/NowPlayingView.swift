import SwiftUI

/// Full-screen player: artwork, scrubber, transport controls, shuffle/repeat
/// and the up-next queue.
struct NowPlayingView: View {

    @EnvironmentObject private var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss

    @State private var isScrubbing = false
    @State private var scrubTime: TimeInterval = 0

    var body: some View {
        VStack(spacing: 0) {
            grabber

            if let track = player.currentTrack {
                ScrollView {
                    VStack(spacing: 24) {
                        artwork(for: track)
                        titles(for: track)
                        scrubber
                        transportControls
                        modeControls
                        queueSection
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, 32)
                }
            } else {
                Spacer()
                Text("Nothing playing")
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .background(Color(.systemBackground))
    }

    private var grabber: some View {
        Capsule()
            .fill(Color(.tertiaryLabel))
            .frame(width: 40, height: 5)
            .padding(.top, 10)
            .padding(.bottom, 18)
    }

    private func artwork(for track: Track) -> some View {
        ArtworkView(seed: track.artworkSeed, size: 640)
            .frame(maxWidth: 320)
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
            .scaleEffect(player.isPlaying ? 1 : 0.92)
            .animation(.spring(response: 0.45, dampingFraction: 0.75), value: player.isPlaying)
            .padding(.top, 4)
    }

    private func titles(for track: Track) -> some View {
        VStack(spacing: 4) {
            Text(track.title)
                .font(.title3.weight(.bold))
                .lineLimit(1)
            Text("\(track.artist) — \(track.albumTitle)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    // MARK: - Scrubber

    private var scrubber: some View {
        VStack(spacing: 6) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubTime : player.currentTime },
                    set: { scrubTime = $0 }
                ),
                in: 0...max(player.duration, 1),
                onEditingChanged: { editing in
                    if editing {
                        scrubTime = player.currentTime
                        isScrubbing = true
                    } else {
                        player.seek(to: scrubTime)
                        isScrubbing = false
                    }
                }
            )

            HStack {
                Text((isScrubbing ? scrubTime : player.currentTime).playerFormatted)
                Spacer()
                Text("-" + max(0, player.duration - (isScrubbing ? scrubTime : player.currentTime)).playerFormatted)
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Controls

    private var transportControls: some View {
        HStack(spacing: 52) {
            Button {
                player.skipBackward()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.title)
            }

            Button {
                player.togglePlayPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 72))
            }

            Button {
                player.skipForward()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.title)
            }
        }
        .foregroundStyle(.primary)
    }

    private var modeControls: some View {
        HStack {
            Button {
                player.toggleShuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(player.isShuffling ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }

            Spacer()

            Text(player.queueTitle)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer()

            Button {
                player.cycleRepeatMode()
            } label: {
                Image(systemName: player.repeatMode.symbolName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(player.repeatMode == .off ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
            }
        }
        .padding(.horizontal, 12)
    }

    // MARK: - Queue

    @ViewBuilder
    private var queueSection: some View {
        if !player.upNext.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Up Next")
                    .font(.headline)
                    .padding(.bottom, 6)

                ForEach(Array(player.upNext.enumerated()), id: \.element.id) { offset, track in
                    let queueIndex = player.currentIndex + 1 + offset
                    TrackRow(track: track, position: queueIndex + 1, isCurrent: false) {
                        player.playTrack(at: queueIndex)
                    }
                    if track.id != player.upNext.last?.id {
                        Divider().padding(.leading, 44)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
        }
    }
}
