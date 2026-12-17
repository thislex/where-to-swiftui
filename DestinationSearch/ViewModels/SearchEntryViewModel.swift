import Foundation
import Observation

/// Drives the search entry screen: debounced typeahead, recents and selection.
@MainActor
@Observable
final class SearchEntryViewModel {
    enum Phase: Equatable {
        /// No query yet: show recents and popular destinations.
        case idle
        case loading
        case results([PlaceSuggestion])
        case noResults
        case failed(String)
    }

    static let minimumQueryLength = 2

    private(set) var query = ""
    private(set) var phase: Phase = .idle
    private(set) var recents: [Destination]
    let popular: [Destination]
    /// The destination the traveler picked; drives navigation to the detail screen.
    var selected: Destination?

    @ObservationIgnored private let service: PlaceSearching
    @ObservationIgnored private let recentStore: RecentSearchStore
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?

    init(
        service: PlaceSearching,
        recentStore: RecentSearchStore,
        popular: [Destination] = Destination.popular,
        debounce: Duration = .milliseconds(250)
    ) {
        self.service = service
        self.recentStore = recentStore
        self.popular = popular
        self.debounce = debounce
        self.recents = recentStore.load()
    }

    /// Call on every keystroke. Waits for typing to pause, then searches,
    /// cancelling any search for an older query.
    func updateQuery(_ newValue: String) {
        query = newValue
        searchTask?.cancel()

        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= Self.minimumQueryLength else {
            phase = .idle
            return
        }

        // Keep showing old results while the next ones load, to avoid flicker.
        if case .results = phase {} else { phase = .loading }

        let delay = debounce
        let service = service
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            do {
                let suggestions = try await service.suggestions(for: trimmed)
                guard !Task.isCancelled, let self else { return }
                self.phase = suggestions.isEmpty ? .noResults : .results(suggestions)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, let self else { return }
                self.phase = .failed("Search is unavailable right now. Check your connection and try again.")
            }
        }
    }

    func select(_ suggestion: PlaceSuggestion) async {
        do {
            let destination = try await service.resolve(suggestion)
            choose(destination)
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// Used for recents and popular rows, which are already resolved.
    func choose(_ destination: Destination) {
        recents = recentStore.add(destination)
        selected = destination
    }

    func clearRecents() {
        recentStore.clear()
        recents = []
    }
}
