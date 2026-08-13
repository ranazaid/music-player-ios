import Foundation

/// Renders the catalog's tone recipes to real WAV files in Caches on first
/// launch, so playback genuinely works with zero bundled media. Each tone is
/// a soft chord (summed sines) with a fade-in/out envelope and a slow
/// amplitude swell to keep it listenable.
///
/// The production prototype streamed remote audio here instead; this keeps
/// the demo fully offline while exercising the same playback pipeline.
final class ToneGenerator {

    static let sampleRate = 44_100.0

    private let directory: URL

    init(fileManager: FileManager = .default) {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        directory = caches.appendingPathComponent("GeneratedTones", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    /// File URL for a recipe, rendering it on demand if not cached yet.
    /// Rendering ~30s of mono 16-bit audio takes only a moment.
    func url(for recipe: ToneRecipe) throws -> URL {
        let fileURL = directory.appendingPathComponent("\(recipe.id).wav")
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            let data = render(recipe)
            try data.write(to: fileURL, options: .atomic)
        }
        return fileURL
    }

    /// Pre-renders every recipe (called once in the background at launch).
    func prepare(_ recipes: [ToneRecipe]) {
        for recipe in recipes {
            _ = try? url(for: recipe)
        }
    }

    // MARK: - Synthesis

    private func render(_ recipe: ToneRecipe) -> Data {
        let sampleCount = Int(recipe.duration * Self.sampleRate)
        var samples = [Int16]()
        samples.reserveCapacity(sampleCount)

        let attack = 0.8
        let release = 2.0
        let amplitude = 0.28 / Double(max(1, recipe.frequencies.count))

        for index in 0..<sampleCount {
            let time = Double(index) / Self.sampleRate

            // Chord: sum of sines, with a barely-detuned double per note for warmth.
            var value = 0.0
            for frequency in recipe.frequencies {
                value += sin(2 * .pi * frequency * time)
                value += 0.5 * sin(2 * .pi * (frequency * 1.003) * time)
            }
            value *= amplitude

            // Slow swell so long tones don't feel static.
            value *= 0.85 + 0.15 * sin(2 * .pi * 0.25 * time)

            // Fade in/out envelope.
            let envelope = min(1, time / attack) * min(1, (recipe.duration - time) / release)
            value *= max(0, envelope)

            samples.append(Int16(max(-1, min(1, value)) * Double(Int16.max)))
        }

        return Self.wavFile(from: samples)
    }

    /// Wraps raw PCM samples in a minimal RIFF/WAVE container
    /// (mono, 16-bit, 44.1 kHz).
    private static func wavFile(from samples: [Int16]) -> Data {
        let byteRate = UInt32(sampleRate) * 2
        let dataSize = UInt32(samples.count * 2)

        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        data.appendLittleEndian(UInt32(36 + dataSize))
        data.append(contentsOf: Array("WAVE".utf8))

        data.append(contentsOf: Array("fmt ".utf8))
        data.appendLittleEndian(UInt32(16))            // fmt chunk size
        data.appendLittleEndian(UInt16(1))             // PCM
        data.appendLittleEndian(UInt16(1))             // mono
        data.appendLittleEndian(UInt32(sampleRate))
        data.appendLittleEndian(byteRate)
        data.appendLittleEndian(UInt16(2))             // block align
        data.appendLittleEndian(UInt16(16))            // bits per sample

        data.append(contentsOf: Array("data".utf8))
        data.appendLittleEndian(dataSize)
        samples.withUnsafeBufferPointer { buffer in
            data.append(UnsafeBufferPointer(start: buffer.baseAddress, count: buffer.count))
        }
        return data
    }
}

private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        let little = value.littleEndian
        Swift.withUnsafeBytes(of: little) { append(contentsOf: $0) }
    }
}
