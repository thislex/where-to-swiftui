# Where to? — SwiftUI destination search

A travel-style search entry screen built with SwiftUI and MapKit. You type a city, airport, hotel or landmark, pick from live typeahead suggestions, and see the place on a map.

## Features

- **Debounced typeahead.** Search waits for a pause in typing, and each new keystroke cancels the previous search, so results never arrive out of order.
- **Highlighted matches.** The part of each suggestion that matched your query is shown in bold.
- **Recent searches.** The last five destinations are kept on device, newest first, with no duplicates.
- **Popular destinations.** Shown before you start typing.
- **Clear empty and error states.** Built with `ContentUnavailableView`.
- **Map detail view.** Uses SwiftUI `Map` with a marker.

## Architecture

```
SearchEntryView ──▶ SearchEntryViewModel (@Observable, @MainActor)
                         │            │
                         ▼            ▼
                 PlaceSearching   RecentSearchStore
                  (protocol)       (UserDefaults)
                         │
                         ▼
             MapKitPlaceSearchService
   (MKLocalSearchCompleter bridged to async/await)
```

- `PlaceSearching` hides MapKit behind a protocol, so the view model can be unit tested with a mock and no network connection.
- `MapKitPlaceSearchService` wraps the delegate-based `MKLocalSearchCompleter` in a checked continuation. A newer query or task cancellation finishes any search still in flight, so a continuation is never leaked.
- The view model models screen state as one `Phase` enum (idle, loading, results, no results, failed) instead of several booleans that could contradict each other.

## Tests

The tests use Swift Testing and cover debounce and cancellation, trimming, empty and error states, recents ordering and limits, and match highlighting.

## Running it

Requirements: Xcode 16 or later, iOS 17 or later.

**With XcodeGen**

```sh
brew install xcodegen
xcodegen generate
open DestinationSearch.xcodeproj
```

**Without XcodeGen**

1. In Xcode, create a new iOS App project named `DestinationSearch` (SwiftUI interface, Swift Testing).
2. Delete the generated `ContentView.swift` and app file.
3. Drag in the `DestinationSearch/` source folders and the `DestinationSearchTests/` file.
4. Build and run. Press ⌘U to run the tests.

## Ideas to extend

- Use the user's location to bias results (`MKLocalSearchCompleter.region`).
- Group suggestions by type: cities, airports, hotels.
- Use a CoreML text classifier to infer intent, such as "beach weekend", and suggest destinations.
