import Foundation

enum PlaceSearchError: LocalizedError, Equatable {
    case suggestionExpired
    case noMatch

    var errorDescription: String? {
        switch self {
        case .suggestionExpired: "That suggestion is no longer available. Try searching again."
        case .noMatch: "We couldn't find that place."
        }
    }
}

/// Abstraction over the place-search backend so the view model can be tested
/// without MapKit or a network connection.
@MainActor
protocol PlaceSearching: AnyObject {
    func suggestions(for query: String) async throws -> [PlaceSuggestion]
    func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination
}
