import SwiftUI
import MusicKit

struct RootView: View {
    @State private var service = MusicService()
    @State private var searchModel = MusicSearchModel()
    @State private var player = MusicPlayer()

    var body: some View {
        NavigationStack {
            Group {
                if service.authorizationStatus != .authorized {
                    AuthorizationView(service: service)
                } else if service.hasSubscription == false {
                    SubscriptionGateView()
                } else {
                    SearchView(searchModel: searchModel, player: player)
                }
            }
            .navigationTitle("MusicKit Player")
        }
        .task {
            service.authorizationStatus = MusicAuthorization.currentStatus
            if service.authorizationStatus == .authorized {
                await service.checkSubscription()
            }
        }
    }
}
