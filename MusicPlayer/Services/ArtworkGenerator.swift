import UIKit

/// Programmatic cover art: a deterministic gradient + glyph derived from an
/// album's artwork seed, so the same album always gets the same cover.
/// Rendered images are cached by seed and size.
enum ArtworkGenerator {

    private static let cache = NSCache<NSString, UIImage>()

    private static let palettes: [(UIColor, UIColor)] = [
        (UIColor(red: 0.91, green: 0.30, blue: 0.42, alpha: 1), UIColor(red: 0.35, green: 0.09, blue: 0.45, alpha: 1)),
        (UIColor(red: 0.16, green: 0.62, blue: 0.86, alpha: 1), UIColor(red: 0.05, green: 0.15, blue: 0.42, alpha: 1)),
        (UIColor(red: 0.98, green: 0.66, blue: 0.22, alpha: 1), UIColor(red: 0.75, green: 0.19, blue: 0.28, alpha: 1)),
        (UIColor(red: 0.30, green: 0.79, blue: 0.62, alpha: 1), UIColor(red: 0.03, green: 0.31, blue: 0.36, alpha: 1)),
        (UIColor(red: 0.66, green: 0.45, blue: 0.94, alpha: 1), UIColor(red: 0.18, green: 0.10, blue: 0.44, alpha: 1)),
        (UIColor(red: 0.94, green: 0.44, blue: 0.69, alpha: 1), UIColor(red: 0.36, green: 0.05, blue: 0.31, alpha: 1))
    ]

    private static let glyphs = [
        "music.note", "waveform", "music.quarternote.3",
        "pianokeys", "guitars.fill", "headphones"
    ]

    static func image(seed: Int, size: CGFloat) -> UIImage {
        let key = "\(seed)-\(Int(size))" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let palette = palettes[abs(seed) % palettes.count]
        let glyph = glyphs[abs(seed / 3) % glyphs.count]
        let bounds = CGRect(x: 0, y: 0, width: size, height: size)

        let renderer = UIGraphicsImageRenderer(size: bounds.size)
        let image = renderer.image { context in
            let colors = [palette.0.cgColor, palette.1.cgColor] as CFArray
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 1]
            )!
            // Diagonal direction varies with the seed for extra variety.
            let flip = seed.isMultiple(of: 2)
            context.cgContext.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: flip ? 0 : size),
                end: CGPoint(x: size, y: flip ? size : 0),
                options: []
            )

            let config = UIImage.SymbolConfiguration(pointSize: size * 0.34, weight: .medium)
            if let symbol = UIImage(systemName: glyph, withConfiguration: config)?
                .withTintColor(.white.withAlphaComponent(0.85), renderingMode: .alwaysOriginal) {
                let symbolRect = CGRect(
                    x: (size - symbol.size.width) / 2,
                    y: (size - symbol.size.height) / 2,
                    width: symbol.size.width,
                    height: symbol.size.height
                )
                symbol.draw(in: symbolRect)
            }
        }

        cache.setObject(image, forKey: key)
        return image
    }
}
