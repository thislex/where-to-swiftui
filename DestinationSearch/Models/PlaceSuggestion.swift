import Foundation

/// One typeahead row. It is not yet a full destination: selecting it resolves
/// coordinates through `PlaceSearching.resolve(_:)`.
struct PlaceSuggestion: Hashable, Identifiable, Sendable {
    let title: String
    let subtitle: String
    /// Ranges of `title` that matched the query, used to bold the match.
    let titleHighlights: [NSRange]

    var id: String { "\(title)|\(subtitle)" }

    init(title: String, subtitle: String, titleHighlights: [NSRange] = []) {
        self.title = title
        self.subtitle = subtitle
        self.titleHighlights = titleHighlights
    }

    /// The title with matched characters in bold.
    var highlightedTitle: AttributedString {
        var text = AttributedString(title)
        for nsRange in titleHighlights {
            if let range = Range<AttributedString.Index>(nsRange, in: text) {
                text[range].inlinePresentationIntent = .stronglyEmphasized
            }
        }
        return text
    }
}
