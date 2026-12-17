import SwiftUI

@main
struct DestinationSearchApp: App {
    var body: some Scene {
        WindowGroup {
            SearchEntryView(model: SearchEntryViewModel(
                service: MapKitPlaceSearchService(),
                recentStore: RecentSearchStore()
            ))
        }
    }
}
