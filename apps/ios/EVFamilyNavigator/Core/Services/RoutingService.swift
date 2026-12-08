import Foundation
import MapKit

public enum RoutingError: Error, LocalizedError {
    case noRoute, providerUnavailable, offlineUnavailable
    public var errorDescription: String? {
        switch self {
        case .noRoute: return "No route found."
        case .providerUnavailable: return "Routing provider unavailable."
        case .offlineUnavailable: return "No offline map for this area."
        }
    }
}

/// Route calculation facade. Primary: MapKit (MKDirections). Fallback: backend
/// routing API (Mapbox, then TomTom) when MapKit fails or is offline without a pack.
/// All routes are converted to the shared `Route` domain model.
@MainActor
public final class RoutingService: ObservableObject {
    private let api: APIClientProtocol
    private let cache: RouteCache
    private let offline: OfflineMapService
    public init(api: APIClientProtocol, cache: RouteCache = RouteCache(), offline: OfflineMapService) {
        self.api = api; self.cache = cache; self.offline = offline
    }

    public func calculate(origin: Waypoint, destination: Waypoint, via: [Waypoint] = [], avoidTolls: Bool = false, alternatives: Bool = true) async throws -> Route {
        let key = RouteCache.key(origin: origin, destination: destination, via: via, avoidTolls: avoidTolls)
        if let cached = await cache.get(key) { return cached }
        if let route = try? await calculateWithMapKit(origin: origin, destination: destination, via: via, avoidTolls: avoidTolls, alternatives: alternatives) {
            await cache.put(key, route: route)
            return route
        }
        let route = try await calculateWithBackend(origin: origin, destination: destination, via: via, avoidTolls: avoidTolls)
        await cache.put(key, route: route)
        return route
    }

    public func calculateMultiStop(_ waypoints: [Waypoint], avoidTolls: Bool = false) async throws -> Route {
        guard waypoints.count >= 2 else { throw RoutingError.noRoute }
        var legs: [RouteLeg] = []
        var polyline: [GeoCoordinate] = []
        var totalDistance = 0.0
        var totalDuration = 0
        for i in 0..<(waypoints.count - 1) {
            let legRoute = try await calculate(origin: waypoints[i], destination: waypoints[i + 1], avoidTolls: avoidTolls, alternatives: false)
            legs.append(RouteLeg(from: waypoints[i], to: waypoints[i + 1], distanceMetres: legRoute.distanceMetres, durationSeconds: legRoute.durationSeconds, instructions: legRoute.legs.flatMap { $0.instructions }))
            polyline.append(contentsOf: legRoute.polyline)
            totalDistance += legRoute.distanceMetres
            totalDuration += legRoute.durationSeconds
        }
        return Route(polyline: polyline, distanceMetres: totalDistance, durationSeconds: totalDuration, legs: legs)
    }

    private func calculateWithMapKit(origin: Waypoint, destination: Waypoint, via: [Waypoint], avoidTolls: Bool, alternatives: Bool) async throws -> Route {
        let points = [origin] + via + [destination]
        var legs: [RouteLeg] = []
        var polyline: [GeoCoordinate] = []
        var totalDistance = 0.0
        var totalDuration = 0
        var trafficDuration = 0
        var allAlternatives: [Route] = []
        for i in 0..<(points.count - 1) {
            let req = MKDirections.Request()
            req.source = MKMapItem(placemark: MKPlacemark(coordinate: points[i].coordinate.clLocation))
            req.destination = MKMapItem(placemark: MKPlacemark(coordinate: points[i + 1].coordinate.clLocation))
            req.transportType = .automobile
            req.requestsAlternateRoutes = alternatives && points.count == 2
            req.tollPreference = avoidTolls ? .avoid : .any
            req.departureDate = Date()
            let response = try await MKDirections(request: req).calculate()
            guard let mkRoute = response.routes.first else { throw RoutingError.noRoute }
            let coords = mkRoute.polyline.coordinates()
            polyline.append(contentsOf: coords.map { GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude) })
            totalDistance += mkRoute.distance
            totalDuration += Int(mkRoute.expectedTravelTime)
            trafficDuration += Int(mkRoute.expectedTravelTime)
            legs.append(RouteLeg(from: points[i], to: points[i + 1], distanceMetres: mkRoute.distance, durationSeconds: Int(mkRoute.expectedTravelTime), instructions: mkRoute.steps.map { step in
                RouteInstruction(text: step.instructions, distanceMetres: step.distance, coordinate: GeoCoordinate(latitude: step.polyline.coordinate.latitude, longitude: step.polyline.coordinate.longitude), maneuver: .straight)
            }))
            if i == 0 {
                allAlternatives = response.routes.dropFirst().map { alt in
                    Route(polyline: alt.polyline.coordinates().map { GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude) }, distanceMetres: alt.distance, durationSeconds: Int(alt.expectedTravelTime))
                }
            }
        }
        return Route(polyline: polyline, distanceMetres: totalDistance, durationSeconds: totalDuration, durationWithTrafficSeconds: trafficDuration, legs: legs, alternatives: allAlternatives.isEmpty ? nil : allAlternatives)
    }

    private func calculateWithBackend(origin: Waypoint, destination: Waypoint, via: [Waypoint], avoidTolls: Bool) async throws -> Route {
        struct Req: Encodable {
            let originLat: Double; let originLng: Double; let destLat: Double; let destLng: Double
            let via: [[Double]]; let avoidTolls: Bool
        }
        struct Resp: Decodable { let route: Route }
        let req = Req(originLat: origin.coordinate.latitude, originLng: origin.coordinate.longitude,
                      destLat: destination.coordinate.latitude, destLng: destination.coordinate.longitude,
                      via: via.map { [$0.coordinate.latitude, $0.coordinate.longitude] }, avoidTolls: avoidTolls)
        let resp: Resp = try await api.post("v1/routing/calculate", body: req)
        return resp.route
    }
}

private extension MKPolyline {
    func coordinates() -> [CLLocationCoordinate2D] {
        var coords = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
        getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
        return coords
    }
}
