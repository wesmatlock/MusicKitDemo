import SwiftUI
import MusicKit

struct AuthorizationView: View {
    @Bindable var service: MusicService

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 44, weight: .semibold))

            Text("Let’s get permission")
                .font(.title2)
                .fontWeight(.semibold)

            Text("MusicKit needs access so we can search Apple Music and play tracks on-device.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await service.requestAuthorization() }
            } label: {
                Text("Authorize Apple Music")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            Group {
                switch service.authorizationStatus {
                case .denied:
                    Text("Access denied. You can enable Apple Music access in Settings.")
                        .foregroundStyle(.secondary)
                case .restricted:
                    Text("Access restricted on this device.")
                        .foregroundStyle(.secondary)
                case .notDetermined:
                    Text("Waiting for authorization…")
                        .foregroundStyle(.secondary)
                case .authorized:
                    EmptyView()
                @unknown default:
                    Text("Unknown authorization state.")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.footnote)
            .padding(.top, 4)
        }
        .padding()
    }
}
