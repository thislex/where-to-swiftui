import CoreLocation
import Foundation

/// A resolved place the traveler can search for: a city, airport, hotel or landmark.
struct Destination: Codable, Hashable, Identifiable, Sendable {
    let name: String
    let subtitle: String
    let latitude: Double
    let longitude: Double

    var id: String { "\(name)|\(latitude),\(longitude)" }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension Destination {
    /// Shown before the traveler types anything.
    static let popular: [Destination] = [
        Destination(name: "Honolulu", subtitle: "Hawaii, United States", latitude: 21.3069, longitude: -157.8583),
        Destination(name: "Las Vegas", subtitle: "Nevada, United States", latitude: 36.1716, longitude: -115.1391),
        Destination(name: "Tokyo", subtitle: "Japan", latitude: 35.6764, longitude: 139.6500),
        Destination(name: "Paris", subtitle: "Île-de-France, France", latitude: 48.8566, longitude: 2.3522),
        Destination(name: "Cancún", subtitle: "Quintana Roo, Mexico", latitude: 21.1619, longitude: -86.8515)
    ]
}
