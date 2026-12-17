import MapKit
import SwiftUI

struct DestinationDetailView: View {
    let destination: Destination

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Map(initialPosition: .region(MKCoordinateRegion(
                center: destination.coordinate,
                latitudinalMeters: 20_000,
                longitudinalMeters: 20_000
            ))) {
                Marker(destination.name, coordinate: destination.coordinate)
            }
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 4) {
                Text(destination.name)
                    .font(.title2.bold())
                Text(destination.subtitle)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle(destination.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
