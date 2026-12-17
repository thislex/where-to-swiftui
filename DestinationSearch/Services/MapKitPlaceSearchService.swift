import Foundation
import MapKit

/// `PlaceSearching` backed by `MKLocalSearchCompleter` for typeahead and
/// `MKLocalSearch` to resolve a chosen suggestion to coordinates.
///
/// The completer is delegate based; this type bridges it to async/await so
/// each call returns the results for exactly the query it asked for.
@MainActor
final class MapKitPlaceSearchService: NSObject, PlaceSearching {
    private let completer = MKLocalSearchCompleter()
    private var pending: CheckedContinuation<[MKLocalSearchCompletion], Error>?
    /// Completions from the latest results, so `resolve` can search by completion.
    private var completionsByID: [String: MKLocalSearchCompletion] = [:]

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func suggestions(for query: String) async throws -> [PlaceSuggestion] {
        // A newer query replaces any in-flight one.
        finishPending(with: .failure(CancellationError()))

        let completions = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                pending = continuation
                completer.queryFragment = query
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.finishPending(with: .failure(CancellationError()))
            }
        }

        let suggestions = completions.map { completion in
            PlaceSuggestion(
                title: completion.title,
                subtitle: completion.subtitle,
                titleHighlights: completion.titleHighlightRanges.map(\.rangeValue)
            )
        }
        completionsByID = Dictionary(
            zip(suggestions.map(\.id), completions),
            uniquingKeysWith: { first, _ in first }
        )
        return suggestions
    }

    func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination {
        guard let completion = completionsByID[suggestion.id] else {
            throw PlaceSearchError.suggestionExpired
        }
        let response = try await MKLocalSearch(request: MKLocalSearch.Request(completion: completion)).start()
        guard let item = response.mapItems.first else {
            throw PlaceSearchError.noMatch
        }
        let coordinate = item.placemark.coordinate
        return Destination(
            name: item.name ?? suggestion.title,
            subtitle: suggestion.subtitle,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
        )
    }

    private func finishPending(with result: Result<[MKLocalSearchCompletion], Error>) {
        guard let continuation = pending else { return }
        pending = nil
        continuation.resume(with: result)
    }
}

extension MapKitPlaceSearchService: MKLocalSearchCompleterDelegate {
    // MapKit calls these on the main thread.
    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        MainActor.assumeIsolated {
            finishPending(with: .success(completer.results))
        }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        MainActor.assumeIsolated {
            finishPending(with: .failure(error))
        }
    }
}
