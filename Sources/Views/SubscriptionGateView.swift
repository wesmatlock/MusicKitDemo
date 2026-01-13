import SwiftUI

struct SubscriptionGateView: View {
    var body: some View {
        ContentUnavailableView(
            "Apple Music Required",
            systemImage: "person.crop.circle.badge.exclamationmark",
            description: Text("You can browse and search, but playback needs an active Apple Music subscription on this device/account.")
        )
        .padding()
    }
}
