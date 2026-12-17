import Foundation

/// Persists the traveler's most recent destinations, newest first.
final class RecentSearchStore {
    private let defaults: UserDefaults
    private let key: String
    let limit: Int

    init(defaults: UserDefaults = .standard, key: String = "recentDestinations", limit: Int = 5) {
        self.defaults = defaults
        self.key = key
        self.limit = limit
    }

    func load() -> [Destination] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([Destination].self, from: data)) ?? []
    }

    /// Moves `destination` to the front, drops duplicates and trims to `limit`.
    @discardableResult
    func add(_ destination: Destination) -> [Destination] {
        var recents = load().filter { $0.id != destination.id }
        recents.insert(destination, at: 0)
        recents = Array(recents.prefix(limit))
        save(recents)
        return recents
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }

    private func save(_ recents: [Destination]) {
        if let data = try? JSONEncoder().encode(recents) {
            defaults.set(data, forKey: key)
        }
    }
}
