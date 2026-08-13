# Music Streaming (Prototype)

SwiftUI music player prototype — full playback pipeline with background audio, lock-screen controls, queue management, and generated demo audio so it plays with zero bundled media.

![CI](https://github.com/ranazaid/music-player-ios/actions/workflows/ci.yml/badge.svg) ![Swift](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white) ![Platform](https://img.shields.io/badge/iOS-16%2B-blue) ![Architecture](https://img.shields.io/badge/SwiftUI-AVFoundation-orange) ![License](https://img.shields.io/badge/License-MIT-green)

| ![](Screenshots/1.png) | ![](Screenshots/2.png) | ![](Screenshots/3.png) |
|---|---|---|

## Features

- **Library & playlists** — album grid and curated playlists from a bundled mock catalog, with deterministic, programmatically generated cover art (no image assets in the repo)
- **Now-playing screen** — scrubber with elapsed/remaining time, large transport controls, shuffle and repeat (off/all/one), and the up-next queue with tap-to-jump
- **Mini player** — floating bar above the tab bar with a live progress line, expanding into the full player
- **Background audio** — `AVAudioSession` `.playback` category plus the `audio` background mode, so playback continues with the screen locked
- **Lock-screen & Control Center integration** — track metadata and artwork via `MPNowPlayingInfoCenter`; play/pause/skip/seek remote commands via `MPRemoteCommandCenter`
- **Real, generated audio** — a small `ToneGenerator` renders each catalog tone (soft chords with fades) to WAV files in Caches on first launch, so playback genuinely works offline with zero bundled media

## Architecture

**SwiftUI** for the interface, one `ObservableObject` core for playback. `PlayerEngine` owns the queue, shuffle/repeat logic, `AVAudioPlayer` and the audio session, and mirrors state to the lock screen through `NowPlayingCenter`; views only read published state and call intent methods. The catalog layer is behind `CatalogStore` — the production prototype streamed remote audio through the same interface, which is why the demo's generated tones drop in cleanly.

```
MusicPlayer/
├── App/            MusicPlayerApp (composition root)
├── Models/         Track, Album, Playlist, ToneRecipe, RepeatMode
├── Views/          RootView, LibraryView, AlbumDetailView, PlaylistsView,
│                   NowPlayingView, MiniPlayerBar
├── Services/       PlayerEngine, NowPlayingCenter, ToneGenerator,
│                   CatalogStore, ArtworkGenerator
└── Resources/      catalog.json (mock catalog: albums, playlists, tones)
```

## Getting Started

Open `MusicPlayer.xcodeproj` in Xcode 15+ and run. No dependencies, no configuration — all data is mocked locally.

Tip: background audio and lock-screen controls are best experienced on a device — start playback, lock the screen, and control the queue from there.

---

Built by [Zaid Mubbasher](https://github.com/ranazaid) · [Portfolio](https://zaid-mubbashar.vercel.app) · [LinkedIn](https://www.linkedin.com/in/zaid-mubbasher-353255199)
