import SwiftUI

/// Album grid built from the bundled mock catalog, with programmatically
/// generated cover art.
struct LibraryView: View {

    let catalog: CatalogStore

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(catalog.albums) { album in
                        NavigationLink(value: album) {
                            AlbumTile(album: album)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .navigationTitle("Library")
            .navigationDestination(for: Album.self) { album in
                AlbumDetailView(album: album)
            }
        }
    }
}

private struct AlbumTile: View {

    let album: Album

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ArtworkView(seed: album.artworkSeed, size: 200)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(album.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(album.artist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

/// Reusable wrapper around the generated cover art.
struct ArtworkView: View {

    let seed: Int
    let size: CGFloat

    var body: some View {
        Image(uiImage: ArtworkGenerator.image(seed: seed, size: size))
            .resizable()
            .scaledToFit()
    }
}
