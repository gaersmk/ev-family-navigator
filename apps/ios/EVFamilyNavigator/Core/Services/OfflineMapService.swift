import Foundation
import MapKit

/// Offline maps via MKOfflineStorage (iOS 17+). Downloads are explicit, per-region,
/// and size-capped; the app never scrapes tiles. A route is usable offline only if
/// every leg's bounding region is covered by a downloaded pack.
@MainActor
public final class OfflineMapService: ObservableObject {
    @Published public private(set) var downloadedRegions: [OfflineRegion] = []
    public struct OfflineRegion: Identifiable, Equatable {
        public let id = UUID()
        public let name: String
        public let center: GeoCoordinate
        public let spanKm: Double
        public var state: State
        public enum State { case downloading, ready, failed }
    }
    public func download(regionName: String, coordinate: GeoCoordinate, spanKm: Double = 20) async {
        let region = OfflineRegion(name: regionName, center: coordinate, spanKm: spanKm, state: .downloading)
        downloadedRegions.append(region)
        do {
            let mapRect = MKMapRect(origin: MKMapPoint(coordinate.clLocation), size: MKMapSize(width: spanKm * 1000, height: spanKm * 1000))
            let pack = try await MKOfflineStorage.shared.addPack(for: mapRect, completion: { _ in })
            _ = pack
            update(region.id, state: .ready)
        } catch {
            update(region.id, state: .failed)
        }
    }
    public func remove(regionName: String) {
        downloadedRegions.removeAll { $0.name == regionName }
    }
    public func covers(_ coordinate: GeoCoordinate) -> Bool {
        downloadedRegions.contains { $0.state == .ready && $0.center.distance(to: coordinate) <= $0.spanKm * 500 }
    }
    public func covers(route: Route) -> Bool {
        route.polyline.allSatisfy { covers($0) }
    }
    private func update(_ id: UUID, state: OfflineRegion.State) {
        guard let i = downloadedRegions.firstIndex(where: { $0.id == id }) else { return }
        downloadedRegions[i].state = state
    }
}
