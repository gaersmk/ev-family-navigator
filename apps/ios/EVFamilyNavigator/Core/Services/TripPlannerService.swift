import Foundation
import MapKit
@MainActor
final class TripPlannerService: ObservableObject {
    @Published var currentTrip: Trip?
    @Published var isPlanning = false
    @Published var error: String?
    private let api: APIClientProtocol
    private let location: LocationService
    init(api: APIClientProtocol, location: LocationService) { self.api = api; self.location = location }
    func plan(origin: Waypoint, destination: Waypoint, vehicle: Vehicle, startSoc: Soc, childAges: [Int], avoidTolls: Bool) async -> Trip? {
        isPlanning = true; defer { isPlanning = false }
        error = nil
        struct Req: Encodable {
            let originName: String; let originLat: Double; let originLng: Double
            let destinationName: String; let destLat: Double; let destLng: Double
            let vehicleId: UUID; let startSocPercent: Double; let minArrivalSocPercent: Double
            let childAges: [Int]; let avoidTolls: Bool; let connectorTypes: [String]
        }
        let req = Req(originName: origin.name, originLat: origin.coordinate.latitude, originLng: origin.coordinate.longitude,
                      destinationName: destination.name, destLat: destination.coordinate.latitude, destLng: destination.coordinate.longitude,
                      vehicleId: vehicle.id, startSocPercent: startSoc.percent, minArrivalSocPercent: 20,
                      childAges: childAges, avoidTolls: avoidTolls, connectorTypes: vehicle.connectorTypes.map { $0.rawValue })
        do {
            let trip: Trip = try await api.post("v1/trips/plan", body: req)
            currentTrip = trip; return trip
        } catch {
            // Backend not deployed yet: plan locally with MapKit search/routing
            // and the on-device battery model. Estimates, not live traffic/chargers.
            return await planLocally(origin: origin, destination: destination, vehicle: vehicle,
                                     startSoc: startSoc, childAges: childAges, avoidTolls: avoidTolls)
        }
    }

    private func planLocally(origin: Waypoint, destination: Waypoint, vehicle: Vehicle,
                             startSoc: Soc, childAges: [Int], avoidTolls: Bool) async -> Trip? {
        var from = origin
        if origin.name != "Current location", let c = await geocode(origin.name, near: origin.coordinate) {
            from.coordinate = c
        }
        guard let destCoord = await geocode(destination.name, near: from.coordinate) else {
            error = "Could not find \"\(destination.name)\". Try a fuller place name, e.g. \"Kuala Lumpur\" or \"Johor Bahru\"."
            return nil
        }
        var to = destination
        to.coordinate = destCoord

        let (distanceKm, drivingMinutes, polyline, instructions) = await route(from: from.coordinate, to: to.coordinate, avoidTolls: avoidTolls)
        let whPerKm = vehicle.efficiencyWhPerKm
        let minArrival = Soc(20)

        // Simulate legs: drive down to the reserve, charge to 80%, repeat.
        var soc = startSoc
        var remainingKm = distanceKm
        var drivenKm = 0.0
        var chargingMinutes = 0
        var stops: [Waypoint] = []
        while BatteryPredictionEngine.arrivalSoc(startSoc: soc, distanceKm: remainingKm, whPerKm: whPerKm, vehicle: vehicle).percent < minArrival.percent {
            let usablePercent = max(0, soc.percent - minArrival.percent)
            let legKm = min(remainingKm, vehicle.effectiveBatteryKwh * 1000 * usablePercent / 100 / whPerKm)
            guard legKm > 1 else { break }
            drivenKm += legKm
            remainingKm -= legKm
            let arrive = BatteryPredictionEngine.arrivalSoc(startSoc: soc, distanceKm: legKm, whPerKm: whPerKm, vehicle: vehicle)
            let depart = Soc(80)
            let minutes = BatteryPredictionEngine.chargeMinutes(from: arrive, to: depart, maxKw: 120, batteryKwh: vehicle.effectiveBatteryKwh)
            chargingMinutes += minutes
            let fraction = distanceKm > 0 ? drivenKm / distanceKm : 0
            let stopCoord = GeoCoordinate(
                latitude: from.coordinate.latitude + (to.coordinate.latitude - from.coordinate.latitude) * fraction,
                longitude: from.coordinate.longitude + (to.coordinate.longitude - from.coordinate.longitude) * fraction)
            stops.append(Waypoint(kind: .chargingStop,
                                  name: "Charging stop \(stops.count + 1) (estimate) — arrive \(Int(arrive.percent))%, charge to 80%, ~\(minutes) min",
                                  coordinate: stopCoord, arrivalSoc: arrive, departureSoc: depart,
                                  dwellMinutes: minutes, order: stops.count + 1))
            soc = depart
            if stops.count > 10 { break }
        }
        let arrival = BatteryPredictionEngine.arrivalSoc(startSoc: soc, distanceKm: remainingKm, whPerKm: whPerKm, vehicle: vehicle)
        let energyKwh = ConsumptionModel.energyKwh(distanceKm: distanceKm, whPerKm: whPerKm)
        let cost = Money(minorUnits: Int(energyKwh * 60)) // demo estimate at S$0.60/kWh

        let trip = Trip(userId: LocalData.guestUserId, vehicleId: vehicle.id,
                        name: "To \(to.name) (local estimate)",
                        origin: from, destination: to,
                        waypoints: [from] + stops + [to],
                        route: Route(polyline: polyline, distanceMetres: distanceKm * 1000,
                                     durationSeconds: drivingMinutes * 60,
                                     legs: [RouteLeg(from: from, to: to, distanceMetres: distanceKm * 1000,
                                                     durationSeconds: drivingMinutes * 60, instructions: instructions)]),
                        startSoc: startSoc, minArrivalSoc: minArrival, arrivalSoc: arrival,
                        totalMinutes: drivingMinutes + chargingMinutes,
                        drivingMinutes: drivingMinutes, chargingMinutes: chargingMinutes,
                        totalCost: cost, childAges: childAges, avoidTolls: avoidTolls)
        currentTrip = trip
        return trip
    }

    private func geocode(_ name: String, near: GeoCoordinate) async -> GeoCoordinate? {
        let known: [(String, GeoCoordinate)] = [
            ("kuala lumpur", GeoCoordinate(latitude: 3.1390, longitude: 101.6869)),
            ("johor bahru", GeoCoordinate(latitude: 1.4927, longitude: 103.7414)),
            ("melaka", GeoCoordinate(latitude: 2.1896, longitude: 102.2501)),
            ("malacca", GeoCoordinate(latitude: 2.1896, longitude: 102.2501)),
            ("seremban", GeoCoordinate(latitude: 2.7297, longitude: 101.9381)),
            ("jurong", LocalData.defaultCoordinate),
            ("singapore", GeoCoordinate(latitude: 1.3521, longitude: 103.8198))
        ]
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = name
        request.region = MKCoordinateRegion(center: near.clLocation,
                                            span: MKCoordinateSpan(latitudeDelta: 5, longitudeDelta: 5))
        if let response = try? await MKLocalSearch(request: request).start(),
           let item = response.mapItems.first {
            let c = item.placemark.coordinate
            return GeoCoordinate(latitude: c.latitude, longitude: c.longitude)
        }
        let lower = name.lowercased()
        return known.first(where: { lower.contains($0.0) })?.1
    }

    private func route(from: GeoCoordinate, to: GeoCoordinate, avoidTolls: Bool) async -> (km: Double, minutes: Int, polyline: [GeoCoordinate], instructions: [RouteInstruction]) {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: from.clLocation))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: to.clLocation))
        request.transportType = .automobile
        request.tollPreference = avoidTolls ? .avoid : .any
        request.departureDate = Date()
        if let response = try? await MKDirections(request: request).calculate(),
           let route = response.routes.first {
            var coords: [GeoCoordinate] = []
            let poly = route.polyline
            var buffer = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: poly.pointCount)
            poly.getCoordinates(&buffer, range: NSRange(location: 0, length: poly.pointCount))
            coords = buffer.map { GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude) }
            let steps = route.steps.filter { !$0.instructions.isEmpty }.map { step in
                RouteInstruction(text: step.instructions, distanceMetres: step.distance,
                                 coordinate: GeoCoordinate(latitude: step.polyline.coordinate.latitude,
                                                           longitude: step.polyline.coordinate.longitude),
                                 maneuver: .straight)
            }
            return (route.distance / 1000, Int((route.expectedTravelTime / 60).rounded()), coords, steps)
        }
        // Routing unavailable (e.g. free-account limits): estimate from
        // straight-line distance with a road factor.
        let straightKm = from.distance(to: to) / 1000
        let roadKm = straightKm * 1.3
        let avgKph = roadKm > 50 ? 80.0 : 40.0
        return (roadKm, Int((roadKm / avgKph * 60).rounded()), [from, to], [])
    }

    func loadHistory() async -> [Trip] {
        (try? await api.get("v1/trips", query: [:])) ?? []
    }
    func cancel(_ trip: Trip) async {
        struct Empty: Encodable {}
        _ = try? await api.post("v1/trips/\(trip.id)/cancel", body: Empty()) as Trip
    }
}
