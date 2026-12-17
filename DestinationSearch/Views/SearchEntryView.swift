import SwiftUI

struct SearchEntryView: View {
    @State private var model: SearchEntryViewModel

    init(model: SearchEntryViewModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Where to?")
                .searchable(
                    text: Binding(get: { model.query }, set: { model.updateQuery($0) }),
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "City, airport, hotel or landmark"
                )
                .autocorrectionDisabled()
                .navigationDestination(item: $model.selected) { destination in
                    DestinationDetailView(destination: destination)
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .idle:
            List {
                if !model.recents.isEmpty {
                    Section {
                        ForEach(model.recents) { destination in
                            destinationButton(destination, systemImage: "clock.arrow.circlepath")
                        }
                    } header: {
                        HStack {
                            Text("Recent searches")
                            Spacer()
                            Button("Clear", action: model.clearRecents)
                                .font(.footnote)
                                .textCase(nil)
                        }
                    }
                }
                Section("Popular destinations") {
                    ForEach(model.popular) { destination in
                        destinationButton(destination, systemImage: "star")
                    }
                }
            }

        case .loading:
            ProgressView("Searching…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .results(let suggestions):
            List(suggestions) { suggestion in
                Button {
                    Task { await model.select(suggestion) }
                } label: {
                    SuggestionRow(suggestion: suggestion)
                }
                .tint(.primary)
            }

        case .noResults:
            ContentUnavailableView.search(text: model.query)

        case .failed(let message):
            ContentUnavailableView(
                "Search unavailable",
                systemImage: "wifi.exclamationmark",
                description: Text(message)
            )
        }
    }

    private func destinationButton(_ destination: Destination, systemImage: String) -> some View {
        Button {
            model.choose(destination)
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(destination.name)
                    Text(destination.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: systemImage)
                    .foregroundStyle(.secondary)
            }
        }
        .tint(.primary)
        .accessibilityElement(children: .combine)
    }
}

struct SuggestionRow: View {
    let suggestion: PlaceSuggestion

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(suggestion.highlightedTitle)
                if !suggestion.subtitle.isEmpty {
                    Text(suggestion.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: "mappin.and.ellipse")
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
