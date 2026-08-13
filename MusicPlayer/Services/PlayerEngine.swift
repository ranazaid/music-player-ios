import AVFoundation
import Combine
import Foundation

/// The playback core: owns the queue, shuffle/repeat state, AVAudioPlayer and
/// the audio session, and mirrors everything to the lock screen. All mutable
/// state is touched on the main thread; callbacks from other contexts
/// (remote commands, player delegate) hop over explicitly.
///
/// Audio comes from tone WAVs generated into Caches at first launch
/// (`ToneGenerator`), so playback genuinely works offline; the production
/// prototype streamed remote audio through the same interface.
final class PlayerEngine: NSObject, ObservableObject {

    // MARK: - Published state

    @Published private(set) var queue: [Track] = []
    @Published private(set) var queueTitle = ""
    @Published private(set) var currentIndex = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var isShuffling = false
    @Published private(set) var repeatMode: RepeatMode = .off

    var currentTrack: Track? {
        queue.indices.contains(currentIndex) ? queue[currentIndex] : nil
    }

    var duration: TimeInterval {
        player?.duration ?? currentTrack?.duration ?? 0
    }

    var upNext: [Track] {
        guard !queue.isEmpty, currentIndex + 1 < queue.count else { return [] }
        return Array(queue[(currentIndex + 1)...])
    }

    // MARK: - Private

    private let catalog: CatalogStore
    private let toneGenerator = ToneGenerator()
    private let nowPlaying = NowPlayingCenter()
    private var player: AVAudioPlayer?
    private var progressTimer: Timer?
    private var originalQueue: [Track] = []

    init(catalog: CatalogStore) {
        self.catalog = catalog
        super.init()
        configureAudioSession()
        configureRemoteCommands()

        // Pre-render all demo tones off the main thread at launch.
        DispatchQueue.global(qos: .utility).async { [toneGenerator] in
            toneGenerator.prepare(catalog.tones)
        }
    }

    // MARK: - Session / remote setup

    /// `.playback` keeps audio running with the screen locked; paired with
    /// the `audio` background mode declared in the target's Info.plist keys.
    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            assertionFailure("Audio session configuration failed: \(error)")
        }
    }

    private func configureRemoteCommands() {
        var handlers = NowPlayingCenter.Handlers()
        handlers.onPlay = { [weak self] in self?.onMain { $0.resume() } }
        handlers.onPause = { [weak self] in self?.onMain { $0.pause() } }
        handlers.onToggle = { [weak self] in self?.onMain { $0.togglePlayPause() } }
        handlers.onNext = { [weak self] in self?.onMain { $0.skipForward() } }
        handlers.onPrevious = { [weak self] in self?.onMain { $0.skipBackward() } }
        handlers.onSeek = { [weak self] time in self?.onMain { $0.seek(to: time) } }
        nowPlaying.configure(handlers: handlers)
    }

    private func onMain(_ work: @escaping (PlayerEngine) -> Void) {
        if Thread.isMainThread {
            work(self)
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                work(self)
            }
        }
    }

    // MARK: - Queue control

    func play(album: Album, startingAt index: Int = 0) {
        startQueue(album.tracks, title: album.title, at: index)
    }

    func play(tracks: [Track], title: String, startingAt index: Int = 0) {
        startQueue(tracks, title: title, at: index)
    }

    private func startQueue(_ tracks: [Track], title: String, at index: Int) {
        guard !tracks.isEmpty else { return }
        originalQueue = tracks
        queueTitle = title

        if isShuffling {
            let anchor = tracks[min(index, tracks.count - 1)]
            queue = [anchor] + tracks.filter { $0.id != anchor.id }.shuffled()
            currentIndex = 0
        } else {
            queue = tracks
            currentIndex = min(index, tracks.count - 1)
        }
        loadAndPlayCurrentTrack()
    }

    /// Reshuffles the remaining queue around the current track, or restores
    /// the original album/playlist order.
    func toggleShuffle() {
        isShuffling.toggle()
        guard let current = currentTrack else { return }

        if isShuffling {
            queue = [current] + originalQueue.filter { $0.id != current.id }.shuffled()
            currentIndex = 0
        } else {
            queue = originalQueue
            currentIndex = originalQueue.firstIndex(of: current) ?? 0
        }
    }

    func cycleRepeatMode() {
        repeatMode = repeatMode.next
    }

    // MARK: - Transport

    func togglePlayPause() {
        isPlaying ? pause() : resume()
    }

    func resume() {
        guard let player else {
            loadAndPlayCurrentTrack()
            return
        }
        player.play()
        isPlaying = true
        startProgressTimer()
        pushNowPlayingInfo()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        stopProgressTimer()
        pushNowPlayingInfo()
    }

    func skipForward() {
        guard !queue.isEmpty else { return }
        if currentIndex + 1 < queue.count {
            currentIndex += 1
            loadAndPlayCurrentTrack()
        } else if repeatMode == .all {
            currentIndex = 0
            loadAndPlayCurrentTrack()
        } else {
            // End of queue: stop, parked at the start of the last track.
            pause()
            seek(to: 0)
        }
    }

    func skipBackward() {
        // Standard behaviour: restart the track unless we're near its start.
        if currentTime > 3 || currentIndex == 0 {
            seek(to: 0)
        } else {
            currentIndex -= 1
            loadAndPlayCurrentTrack()
        }
    }

    func playTrack(at index: Int) {
        guard queue.indices.contains(index) else { return }
        currentIndex = index
        loadAndPlayCurrentTrack()
    }

    func seek(to time: TimeInterval) {
        guard let player else { return }
        player.currentTime = max(0, min(time, player.duration))
        currentTime = player.currentTime
        pushNowPlayingInfo()
    }

    // MARK: - Loading

    private func loadAndPlayCurrentTrack() {
        guard let track = currentTrack,
              let recipe = catalog.tone(withID: track.toneID) else { return }

        do {
            let url = try toneGenerator.url(for: recipe)
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.prepareToPlay()
            newPlayer.play()

            player = newPlayer
            currentTime = 0
            isPlaying = true
            startProgressTimer()
            pushNowPlayingInfo()
        } catch {
            assertionFailure("Failed to load tone for \(track.title): \(error)")
        }
    }

    private func handleTrackFinished() {
        if repeatMode == .one {
            seek(to: 0)
            resume()
        } else {
            skipForward()
        }
    }

    // MARK: - Progress + lock screen

    private func startProgressTimer() {
        stopProgressTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self, let player = self.player else { return }
            self.currentTime = player.currentTime
        }
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func pushNowPlayingInfo() {
        nowPlaying.update(track: currentTrack, currentTime: currentTime, isPlaying: isPlaying)
    }
}

// MARK: - AVAudioPlayerDelegate

extension PlayerEngine: AVAudioPlayerDelegate {

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onMain { $0.handleTrackFinished() }
    }
}
