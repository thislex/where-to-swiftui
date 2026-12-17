import Foundation
import Testing
@testable import DestinationSearch

@MainActor
final class MockPlaceSearch: PlaceSearching {
    var results: [PlaceSuggestion] = []
    var resolved = Destination(name: "Seattle", subtitle: "Washington, United States", latitude: 47.6062, longitude: -122.3321)
    var error: Error?
    private(set) var receivedQueries: [String] = []

    func suggestions(for query: String) async throws -> [PlaceSuggestion] {
        receivedQueries.append(query)
        if let error { throw error }
        return results
    }

    func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination {
        if let error { throw error }
        return resolved
    }
}

@MainActor
struct SearchEntryViewModelTests {
    let service = MockPlaceSearch()
    let store = RecentSearchStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)

    func makeModel(debounce: Duration = .zero) -> SearchEntryViewModel {
        SearchEntryViewModel(service: service, recentStore: store, debounce: debounce)
    }

    @Test func shortQueryStaysIdleAndDoesNotSearch() async {
        let model = makeModel()
        model.updateQuery("s")
        await model.searchTask?.value
        #expect(model.phase == .idle)
        #expect(service.receivedQueries.isEmpty)
    }

    @Test func showsResultsForQuery() async {
        service.results = [PlaceSuggestion(title: "Seattle", subtitle: "WA, United States")]
        let model = makeModel()
        model.updateQuery("sea")
        await model.searchTask?.value
        #expect(model.phase == .results(service.results))
    }

    @Test func emptyResultsShowNoResults() async {
        let model = makeModel()
        model.updateQuery("zzzz")
        await model.searchTask?.value
        #expect(model.phase == .noResults)
    }

    @Test func fastTypingOnlySearchesLatestQuery() async {
        let model = makeModel(debounce: .milliseconds(50))
        model.updateQuery("se")
        model.updateQuery("sea")
        model.updateQuery("seat")
        await model.searchTask?.value
        #expect(service.receivedQueries == ["seat"])
    }

    @Test func whitespaceIsTrimmedBeforeSearching() async {
        let model = makeModel()
        model.updateQuery("  paris  ")
        await model.searchTask?.value
        #expect(service.receivedQueries == ["paris"])
    }

    @Test func serviceErrorShowsFailure() async {
        service.error = URLError(.notConnectedToInternet)
        let model = makeModel()
        model.updateQuery("tokyo")
        await model.searchTask?.value
        guard case .failed = model.phase else {
            Issue.record("Expected .failed, got \(model.phase)")
            return
        }
    }

    @Test func selectingSuggestionSavesRecentAndNavigates() async {
        let model = makeModel()
        await model.select(PlaceSuggestion(title: "Seattle", subtitle: "WA"))
        #expect(model.selected == service.resolved)
        #expect(model.recents == [service.resolved])
    }

    @Test func clearingRecentsEmptiesList() {
        let model = makeModel()
        model.choose(Destination.popular[0])
        model.clearRecents()
        #expect(model.recents.isEmpty)
        #expect(store.load().isEmpty)
    }
}

struct RecentSearchStoreTests {
    let store = RecentSearchStore(defaults: UserDefaults(suiteName: UUID().uuidString)!, limit: 3)

    @Test func newestFirstWithoutDuplicates() {
        let tokyo = Destination.popular[2]
        let paris = Destination.popular[3]
        store.add(tokyo)
        store.add(paris)
        let recents = store.add(tokyo)
        #expect(recents == [tokyo, paris])
    }

    @Test func trimsToLimit() {
        for destination in Destination.popular {
            store.add(destination)
        }
        #expect(store.load().count == 3)
        #expect(store.load().first == Destination.popular.last)
    }
}

struct PlaceSuggestionTests {
    @Test func highlightsMatchedRange() {
        let suggestion = PlaceSuggestion(title: "Seattle", subtitle: "", titleHighlights: [NSRange(location: 0, length: 3)])
        let runs = suggestion.highlightedTitle.runs.filter { $0.inlinePresentationIntent == .stronglyEmphasized }
        #expect(runs.count == 1)
        #expect(String(suggestion.highlightedTitle[runs.first!.range].characters) == "Sea")
    }
}
