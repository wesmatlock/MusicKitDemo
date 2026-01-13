import Combine
import Foundation
import MusicKit
import Observation
import OSLog

@MainActor
@Observable
final class MusicService {
    var authorizationStatus: MusicAuthorization.Status = .notDetermined
    var hasSubscription = false

    func requestAuthorization() async {
        authorizationStatus = await MusicAuthorization.request()
        if authorizationStatus == .authorized {
            await checkSubscription()
        }
    }

    func checkSubscription() async {
        do {
            let subscription = try await MusicSubscription.current
            hasSubscription = subscription.canPlayCatalogContent
        } catch {
            hasSubscription = false
        }
    }
}

@MainActor
@Observable
final class MusicSearchModel {
    var query: String = ""
    var results: [Album] = []
    var isSearching = false

    private var lastSearchTerm: String = ""
    private var debounceTask: Task<Void, Never>?

    func debouncedSearch() async {
        debounceTask?.cancel()
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)

        guard term.count >= 2 else {
            results = []
            return
        }

        debounceTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            await self?.performSearch(term: term)
        }
    }

    func performSearch(term: String) async {
        guard term != lastSearchTerm else { return }
        lastSearchTerm = term

        isSearching = true
        defer { isSearching = false }

        do {
            var request = MusicCatalogSearchRequest(term: term, types: [Album.self])
            request.limit = 20
            let response = try await request.response()
            results = Array(response.albums)
        } catch {
            results = []
        }
    }
}

@MainActor
@Observable
final class MusicPlayer {
    var isPlaying = false
    var currentTrackTitle = ""
    var currentArtistName = ""
    var currentArtwork: Artwork?

    var playbackProgress: Double = 0
    var currentTime: TimeInterval = 0
    var totalDuration: TimeInterval = 0

    var isPresentingNowPlaying = false

    var isShuffleOn: Bool = false
    private(set) var repeatMode: MusicKit.MusicPlayer.RepeatMode = MusicKit.MusicPlayer.RepeatMode.none

    private var tracks: MusicItemCollection<Track>?
    private var storedTrackTitles: [String] = []
    private var currentIndex: Int = 0
    private var timer: Timer?
    private var queueObserver: AnyCancellable?

    private let logger = Logger(subsystem: "com.wesleymatlock.musickitplayer", category: "MusicPlayer")

    var repeatModeIconName: String {
        switch repeatMode {
        case MusicKit.MusicPlayer.RepeatMode.none: return "repeat"
        case .one: return "repeat.1"
        case .all: return "repeat.circle"
        @unknown default: return "repeat"
        }
    }

    func play(album: Album) async {
        do {
            let detailedAlbum = try await album.with([.tracks])
            guard let albumTracks = detailedAlbum.tracks else { return }

            tracks = albumTracks
            storedTrackTitles = albumTracks.map { $0.title }
            currentIndex = 0

            let player = ApplicationMusicPlayer.shared
            player.queue = .init(for: albumTracks)

            try await player.play()
            isPresentingNowPlaying = true

            updateTrackInfo()
            startProgressTracking()

            logger.info("Now playing album: \(album.title, privacy: .public)")
        } catch {
            logger.error("Playback failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func togglePlayPause() {
        let player = ApplicationMusicPlayer.shared
        switch player.state.playbackStatus {
        case .playing:
            player.pause()
        default:
            Task { try? await player.play() }
        }
    }

    func seek(to progress: Double) {
        let player = ApplicationMusicPlayer.shared
        guard totalDuration > 0 else { return }

        let clamped = min(1.0, max(0.0, progress))
        let target = totalDuration * clamped

        player.playbackTime = target
        currentTime = target
        playbackProgress = clamped
    }

    func skipToNext() async {
        let total = tracks?.count ?? 0
        guard currentIndex < max(0, total - 1) else { return }

        do {
            try await ApplicationMusicPlayer.shared.skipToNextEntry()
            currentIndex += 1
            updateTrackInfo()
            logger.info("Skipped to track \(self.currentIndex + 1, privacy: .public)/\(total, privacy: .public)")
        } catch {
            logger.error("Skip failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func skipToPrevious() async {
        guard currentIndex > 0 else { return }

        do {
            try await ApplicationMusicPlayer.shared.skipToPreviousEntry()
            currentIndex -= 1
            updateTrackInfo()
        } catch {
            logger.error("Skip back failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func toggleShuffle() {
        let player = ApplicationMusicPlayer.shared
        if player.state.shuffleMode == .off {
            player.state.shuffleMode = .songs
            isShuffleOn = true
        } else {
            player.state.shuffleMode = .off
            isShuffleOn = false
        }
    }

    func toggleRepeat() {
        let player = ApplicationMusicPlayer.shared
        let current = player.state.repeatMode ?? MusicKit.MusicPlayer.RepeatMode.none
        switch current {
        case MusicKit.MusicPlayer.RepeatMode.none:
            player.state.repeatMode = .all
        case .all:
            player.state.repeatMode = .one
        case .one:
            player.state.repeatMode = MusicKit.MusicPlayer.RepeatMode.none
        @unknown default:
            player.state.repeatMode = MusicKit.MusicPlayer.RepeatMode.none
        }
        repeatMode = player.state.repeatMode ?? MusicKit.MusicPlayer.RepeatMode.none
    }

    func startProgressTracking() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateState()
            }
        }

        // Observe queue changes for track advancement
        let player = ApplicationMusicPlayer.shared
        queueObserver = player.queue.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.detectTrackChange()
                }
            }
    }

    func stopProgressTracking() {
        timer?.invalidate()
        timer = nil
        queueObserver?.cancel()
        queueObserver = nil
    }

    private func updateState() {
        let player = ApplicationMusicPlayer.shared
        currentTime = player.playbackTime
        isPlaying = player.state.playbackStatus == .playing

        if totalDuration > 0 {
            playbackProgress = min(1.0, max(0.0, currentTime / totalDuration))
        }
    }

    // Detect track changes via queue observation
    private func detectTrackChange() {
        let player = ApplicationMusicPlayer.shared
        guard let currentEntry = player.queue.currentEntry else { return }

        let nowPlayingTitle = currentEntry.title

        guard nowPlayingTitle != currentTrackTitle else { return }

        logger.info("Track changed: '\(self.currentTrackTitle, privacy: .public)' → '\(nowPlayingTitle, privacy: .public)'")

        if let newIndex = storedTrackTitles.firstIndex(of: nowPlayingTitle) {
            currentIndex = newIndex
            updateTrackInfo()
        }
    }

    private func updateTrackInfo() {
        guard let track = tracks?[currentIndex] else { return }
        currentTrackTitle = track.title
        currentArtistName = track.artistName
        currentArtwork = track.artwork
        totalDuration = track.duration ?? 0
    }

    func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "--:--" }
        let total = Int(seconds.rounded(.down))
        let m = total / 60
        let s = total % 60
        return String(format: "%d:%02d", m, s)
    }
}
