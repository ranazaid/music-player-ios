import SwiftUI

struct AlbumDetailView: View {

    let album: Album

    @EnvironmentObject private var player: PlayerEngine

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                VStack(spacing: 0) {
                    ForEach(Array(album.tracks.enumerated()), id: \.element.id) { index, track in
                        TrackRow(
                            track: track,
                            position: index + 1,
                            isCurrent: player.currentTrack?.id == track.id
                        ) {
                            player.play(album: album, startingAt: index)
                        }
                        if track.id != album.tracks.last?.id {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 24)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: 12) {
            ArtworkView(seed: album.artworkSeed, size: 480)
                .frame(width: 220, height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: .black.opacity(0.4), radius: 18, y: 10)

            VStack(spacing: 4) {
                Text(album.title)
                    .font(.title2.weight(.bold))
                Text(album.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                Button {
                    player.play(album: album)
                } label: {
                    Label("Play", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    player.play(album: album, startingAt: Int.random(in: 0..<album.tracks.count))
                    if !player.isShuffling {
                        player.toggleShuffle()
                    }
                } label: {
                    Label("Shuffle", systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 32)
            .padding(.top, 6)
        }
        .padding(.top, 12)
    }
}

struct TrackRow: View {

    let track: Track
    let position: Int
    let isCurrent: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                if isCurrent {
                    Image(systemName: "waveform")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tint)
                        .frame(width: 30)
                } else {
                    Text("\(position)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 30)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.body)
                        .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        .lineLimit(1)
                    Text(track.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Text(track.duration.playerFormatted)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
