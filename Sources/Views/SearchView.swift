import SwiftUI
import MusicKit

struct SearchView: View {
    @Bindable var searchModel: MusicSearchModel
    @Bindable var player: MusicPlayer

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField("Search albums…", text: $searchModel.query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }

            if searchModel.isSearching {
                Section {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }

            if !searchModel.results.isEmpty {
                Section("Albums") {
                    ForEach(searchModel.results, id: \.id) { album in
                        Button {
                            Task { await player.play(album: album) }
                        } label: {
                            AlbumRow(album: album)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationDestination(isPresented: $player.isPresentingNowPlaying) {
            NowPlayingView(player: player)
                .navigationTitle("Now Playing")
                .navigationBarTitleDisplayMode(.inline)
        }
        .task(id: searchModel.query) {
            await searchModel.debouncedSearch()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    player.isPresentingNowPlaying = true
                } label: {
                    Image(systemName: "music.note")
                }
                .disabled(player.currentTrackTitle.isEmpty)
            }
        }
    }
}

private struct AlbumRow: View {
    let album: Album

    var body: some View {
        HStack(spacing: 12) {
            if let artwork = album.artwork {
                ArtworkImage(artwork, width: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary)
                    .frame(width: 56, height: 56)
                    .overlay {
                        Image(systemName: "music.note")
                            .foregroundStyle(.secondary)
                    }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(album.title)
                    .fontWeight(.semibold)
                Text(album.artistName)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
