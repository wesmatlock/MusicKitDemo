import SwiftUI
import MusicKit

struct NowPlayingView: View {
    @Bindable var player: MusicPlayer

    var body: some View {
        VStack(spacing: 24) {
            if let artwork = player.currentArtwork {
                ArtworkImage(artwork, width: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 10)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.quaternary)
                    .frame(width: 300, height: 300)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
            }

            VStack(spacing: 4) {
                Text(player.currentTrackTitle.isEmpty ? "—" : player.currentTrackTitle)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)

                Text(player.currentArtistName.isEmpty ? " " : player.currentArtistName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 10) {
                Slider(value: $player.playbackProgress, in: 0...1) { editing in
                    if !editing {
                        player.seek(to: player.playbackProgress)
                    }
                }

                HStack {
                    Text(player.formatTime(player.currentTime))
                    Spacer()
                    Text(player.formatTime(player.totalDuration))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            HStack(spacing: 44) {
                Button { Task { await player.skipToPrevious() } } label: {
                    Image(systemName: "backward.fill")
                        .font(.title2)
                }

                Button { player.togglePlayPause() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.largeTitle)
                }

                Button { Task { await player.skipToNext() } } label: {
                    Image(systemName: "forward.fill")
                        .font(.title2)
                }
            }

            HStack(spacing: 16) {
                Button {
                    player.toggleShuffle()
                } label: {
                    Label("Shuffle", systemImage: player.isShuffleOn ? "shuffle.circle.fill" : "shuffle.circle")
                }
                .buttonStyle(.bordered)

                Button {
                    player.toggleRepeat()
                } label: {
                    Label("Repeat", systemImage: player.repeatModeIconName)
                }
                .buttonStyle(.bordered)
            }

            Spacer(minLength: 0)
        }
        .padding()
        .task { player.startProgressTracking() }
        .onDisappear { player.stopProgressTracking() }
    }
}
