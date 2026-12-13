import SwiftUI
import MapKit

struct PlaceSuggestion: Identifiable {
    enum Kind { case saved, frequent, apple }
    let id = UUID()
    let kind: Kind
    let title: String
    let subtitle: String
    var coordinate: GeoCoordinate?
    var completion: MKLocalSearchCompletion?
    var icon: String {
        switch kind {
        case .saved: return "bookmark.fill"
        case .frequent: return "clock.arrow.circlepath"
        case .apple: return "mappin.circle.fill"
        }
    }
}

/// MKLocalSearchCompleter wrapper, SG/MY-biased, debounced by caller.
@MainActor
final class PlaceCompleter: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var completions: [MKLocalSearchCompletion] = []
    private let completer = MKLocalSearchCompleter()
    private var debounce: Task<Void, Never>?

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func update(query: String, near centre: GeoCoordinate) {
        debounce?.cancel()
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { completions = []; return }
        debounce = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled, let self else { return }
            // Wide SG/MY bias (Johor–KL corridor), centred near user.
            self.completer.region = MKCoordinateRegion(
                center: centre.clLocation,
                span: MKCoordinateSpan(latitudeDelta: 2.5, longitudeDelta: 2.5))
            self.completer.queryFragment = q
        }
    }

    func clear() { debounce?.cancel(); completions = [] }

    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let results = Array(completer.results.prefix(6))
        Task { @MainActor in self.completions = results }
    }
    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        Task { @MainActor in self.completions = [] }
    }

    /// Resolve an Apple completion to a coordinate.
    static func resolve(_ completion: MKLocalSearchCompletion) async -> GeoCoordinate? {
        let request = MKLocalSearch.Request(completion: completion)
        guard let response = try? await MKLocalSearch(request: request).start(),
              let item = response.mapItems.first else { return nil }
        let c = item.placemark.coordinate
        return GeoCoordinate(latitude: c.latitude, longitude: c.longitude)
    }
}

/// Text field with place dropdown: saved places, frequent/recent, then
/// Apple completions. Empty + focused shows saved + frequent.
struct PlaceAutocompleteField: View {
    let placeholder: String
    @Binding var text: String
    var submitLabel: SubmitLabel = .search
    var onSubmit: (() -> Void)? = nil
    var onSelect: (PlaceSuggestion) -> Void

    @EnvironmentObject var container: AppContainer
    @StateObject private var completer = PlaceCompleter()
    @FocusState private var focused: Bool
    @State private var suppressedFor: String?

    private var suggestions: [PlaceSuggestion] {
        guard focused, suppressedFor != text else { return [] }
        let q = text.trimmingCharacters(in: .whitespaces).lowercased()
        var out: [PlaceSuggestion] = []
        let saved = container.favoritesService.favorites.filter {
            q.isEmpty || $0.name.lowercased().contains(q) || ($0.address?.lowercased().contains(q) ?? false)
        }
        out += saved.prefix(4).map {
            PlaceSuggestion(kind: .saved, title: $0.name, subtitle: $0.address ?? "Saved place", coordinate: $0.coordinate)
        }
        let savedNames = Set(saved.map { $0.name.lowercased() })
        out += container.placeHistory.matching(text)
            .filter { !savedNames.contains($0.name.lowercased()) }
            .map { PlaceSuggestion(kind: .frequent, title: $0.name,
                                   subtitle: $0.count > 1 ? "Frequent • \($0.count) trips" : "Recent",
                                   coordinate: $0.coordinate) }
        out += completer.completions.map {
            PlaceSuggestion(kind: .apple, title: $0.title, subtitle: $0.subtitle, completion: $0)
        }
        return Array(out.prefix(6))
    }

    var body: some View {
        // Dropdown is an overlay so it never expands the parent row and
        // displaces/covers sibling controls (e.g. the Go button).
        HStack(spacing: 6) {
                TextField(placeholder, text: $text)
                    .focused($focused)
                    .submitLabel(submitLabel)
                    .autocorrectionDisabled()
                    .onSubmit {
                        suppressedFor = text
                        completer.clear()
                        onSubmit?()
                    }
                    .onChange(of: text) { _, new in
                        if suppressedFor != new {
                            completer.update(query: new,
                                             near: container.locationService.coordinate ?? LocalData.defaultCoordinate)
                        }
                    }
                if !text.isEmpty {
                    Button {
                        text = ""
                        suppressedFor = nil
                        completer.clear()
                        focused = true
                    } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear")
                }
        }
        .overlay(alignment: .topLeading) {
            if !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(suggestions) { s in
                        Button { select(s) } label: {
                            HStack(spacing: 10) {
                                Image(systemName: s.icon).foregroundStyle(.green).frame(width: 22)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(s.title).lineLimit(1)
                                    if !s.subtitle.isEmpty {
                                        Text(s.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                }
                                Spacer()
                            }
                            .padding(.vertical, 8).padding(.horizontal, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if s.id != suggestions.last?.id { Divider() }
                    }
                }
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(radius: 8)
                .offset(y: 40)
            }
        }
        .zIndex(10)
    }

    private func select(_ s: PlaceSuggestion) {
        text = s.title
        suppressedFor = s.title
        completer.clear()
        focused = false
        if s.coordinate != nil || s.completion == nil {
            onSelect(s)
        } else if let completion = s.completion {
            Task {
                var resolved = s
                resolved.coordinate = await PlaceCompleter.resolve(completion)
                onSelect(resolved)
            }
        }
    }
}
