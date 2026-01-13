# MusicKit SwiftUI Player

A sample iOS app demonstrating how to build a real Apple Music player using MusicKit and SwiftUI.

**Blog Post:** [MusicKit in SwiftUI — Building a Real Apple Music Player](https://medium.com/@wesleymatlock/musickit-in-swiftui-building-a-real-apple-music-player-without-losing-your-mind-5e70a7f1ce88)

## Features

- MusicKit authorization + Apple Music subscription check
- Album search with debounced input
- Full playback via `ApplicationMusicPlayer.shared`
- Progress tracking with scrubbing
- Shuffle and repeat modes
- Track auto-advance detection via Combine observation

## Requirements

- Xcode 16+
- iOS 17+ (uses `@Observable`)
- **Physical device** (MusicKit does not work in Simulator)
- Apple Music subscription (for playback)

## Setup

1. Generate the Xcode project:
   ```bash
   brew install xcodegen
   xcodegen generate
   open MusicKitSwiftUIPlayer.xcodeproj
   ```

2. In Xcode: Target → **Signing & Capabilities** → **+ Capability** → **MusicKit**

3. Set your Team + Bundle ID

4. Run on a **real device**

## Project Structure

```
Sources/
├── MusicKitSwiftUIPlayerApp.swift   # App entry point
├── RootView.swift                    # Navigation & auth flow
├── Models/
│   └── MusicModels.swift
│       ├── MusicService              # Auth & subscription
│       ├── MusicSearchModel          # Debounced search
│       └── MusicPlayer               # Playback & queue
└── Views/
    ├── AuthorizationView.swift
    ├── SubscriptionGateView.swift
    ├── SearchView.swift
    └── NowPlayingView.swift
```

## Key Implementation Details

### Track Change Detection

Uses Combine to observe queue changes for immediate UI updates:

```swift
queueObserver = player.queue.objectWillChange
    .receive(on: DispatchQueue.main)
    .sink { [weak self] _ in
        Task { @MainActor in
            self?.detectTrackChange()
        }
    }
```

### Progress Tracking

Timer-based polling (MusicKit doesn't provide a playback-time publisher):

```swift
timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
    Task { @MainActor in
        self?.updateState()
    }
}
```

## Gotchas

- **Simulator won't work** — MusicKit requires a physical device
- **Check subscription first** — `canPlayCatalogContent` must be true before playback
- **Track changes are silent** — observe `queue.objectWillChange` to catch auto-advances
- **Manage your own state** — MusicKit's queue isn't SwiftUI-friendly

## Author

Wesley Matlock
- [wesleymatlock.com](https://wesleymatlock.com)
- [@wesleymatlock](https://medium.com/@wesleymatlock)

## License

MIT
