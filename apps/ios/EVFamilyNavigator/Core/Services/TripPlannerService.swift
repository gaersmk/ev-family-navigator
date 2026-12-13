import Foundation
import MapKit

/// One selectable route alternative with its own planned Trip (v8).
struct RouteOption: Identifiable {
    let id = UUID()
    let trip: Trip
    let tolls: TollData.Summary
    var label: String {
        let mins = trip.totalMinutes.map { "\($0) min" } ?? "— min"
        let km = trip.route.map { String(format: "%.0f km", $0.distanceKm) } ?? ""
        let soc = trip.arrivalSoc.map { "arrive \(Int($0.percent))%" } ?? ""
        return [mins, km, tolls.headline, soc].filter { !$0.isEmpty }.joined(separator: " • ")
    }
}
@MainActor
final class TripPlannerService: ObservableObject {
    @Published var currentTrip: Trip?
    @Published var routeOptions: [RouteOption] = []
    @Published var selectedOptionIndex = 0
    @Published var isPlanning = false
    @Published var error: String?
    private let api: APIClientProtocol
    private let location: LocationService
    init(api: APIClientProtocol, location: LocationService) { self.api = api; self.location = location }
    func selectOption(_ index: Int) {
        guard routeOptions.indices.contains(index) else { return }
        selectedOptionIndex = index
        currentTrip = routeOptions[index].trip
    }
    /// exactDestination: plan to destination.coordinate as-is instead of
    /// geocoding its name — required for a chosen carpark, whose name
    /// search could land on a different place.
    func plan(origin: Waypoint, destination: Waypoint, vehicle: Vehicle, startSoc: Soc, childAges: [Int], avoidTolls: Bool, exactDestination: Bool = false, viaStops: [FamilyStop] = []) async -> Trip? {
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
                      vehicleId: vehicle.id, startSocPercent: startSoc.percent, minArrivalSocPercent: VehicleService.storedReserveSoc.percent,
                      childAges: childAges, avoidTolls: avoidTolls, connectorTypes: vehicle.connectorTypes.map { $0.rawValue })
        if !viaStops.isEmpty { return await planLocally(origin: origin, destination: destination, vehicle: vehicle, startSoc: startSoc, childAges: childAges, avoidTolls: avoidTolls, exactDestination: exactDestination, viaStops: viaStops) }
        do {
            let trip: Trip = try await api.post("v1/trips/plan", body: req)
            currentTrip = trip
            routeOptions = [RouteOption(trip: trip, tolls: TollData.summary(polyline: trip.route?.polyline ?? []))]
            selectedOptionIndex = 0
            return trip
        } catch {
            // Backend not deployed yet: plan locally with MapKit search/routing
            // and the on-device battery model. Estimates, not live traffic/chargers.
            return await planLocally(origin: origin, destination: destination, vehicle: vehicle,
                                     startSoc: startSoc, childAges: childAges, avoidTolls: avoidTolls,
                                     exactDestination: exactDestination, viaStops: viaStops)
        }
    }

    private func planLocally(origin: Waypoint, destination: Waypoint, vehicle: Vehicle,
                             startSoc: Soc, childAges: [Int], avoidTolls: Bool,
                             exactDestination: Bool = false, viaStops: [FamilyStop] = []) async -> Trip? {
        var from = origin
        if origin.name != "Current location", let c = await geocode(origin.name, near: origin.coordinate) {
            from.coordinate = c
        }
        let destCoord: GeoCoordinate
        if exactDestination {
            destCoord = destination.coordinate
        } else if let geocoded = await geocode(destination.name, near: from.coordinate) {
            destCoord = geocoded
        } else {
            routeOptions = []
            error = "Could not find \"\(destination.name)\". Try a fuller place name, e.g. \"Kuala Lumpur\" or \"Johor Bahru\"."
            return nil
        }
        var to = destination
        to.coordinate = destCoord

        if viaStops.isEmpty {
            let routes = await routes(from: from.coordinate, to: to.coordinate, avoidTolls: avoidTolls)
            routeOptions = routes.map { data in
                let trip = makeTrip(from: from, to: to, data: data, vehicle: vehicle,
                                    startSoc: startSoc, childAges: childAges, avoidTolls: avoidTolls)
                return RouteOption(trip: trip, tolls: TollData.summary(polyline: data.polyline))
            }
        } else {
            // Multi-leg: origin -> stops in order -> destination.
            let points = [from.coordinate] + viaStops.map { $0.coordinate } + [to.coordinate]
            var km = 0.0; var mins = 0; var poly: [GeoCoordinate] = []; var instr: [RouteInstruction] = []
            for i in 0..<(points.count - 1) {
                guard let leg = await routes(from: points[i], to: points[i + 1], avoidTolls: avoidTolls).first else { continue }
                km += leg.km; mins += leg.minutes; poly += leg.polyline
                if i < viaStops.count {
                    instr += leg.instructions + [RouteInstruction(text: "Arrive at \(viaStops[i].name) (\(viaStops[i].durationMinutes ?? 20) min stop)", distanceMetres: 0, coordinate: viaStops[i].coordinate, maneuver: .straight)]
                } else { instr += leg.instructions }
            }
            let dwell = viaStops.reduce(0) { $0 + ($1.durationMinutes ?? 20) }
            let data = RouteData(km: km, minutes: mins, polyline: poly, instructions: instr)
            let trip = makeTrip(from: from, to: to, data: data, vehicle: vehicle,
                                startSoc: startSoc, childAges: childAges, avoidTolls: avoidTolls,
                                familyStops: viaStops, dwellMinutes: dwell)
            routeOptions = [RouteOption(trip: trip, tolls: TollData.summary(polyline: poly))]
        }
        selectedOptionIndex = 0
        currentTrip = routeOptions.first?.trip
        return currentTrip
    }

    private struct RouteData {
        let km: Double
        let minutes: Int
        let polyline: [GeoCoordinate]
        let instructions: [RouteInstruction]
    }

    private func makeTrip(from: Waypoint, to: Waypoint, data: RouteData, vehicle: Vehicle,
                          startSoc: Soc, childAges: [Int], avoidTolls: Bool,
                          familyStops: [FamilyStop] = [], dwellMinutes: Int = 0) -> Trip {
        let distanceKm = data.km
        let drivingMinutes = data.minutes
        let polyline = data.polyline
        let instructions = data.instructions
        let whPerKm = vehicle.efficiencyWhPerKm
        let minArrival = VehicleService.storedReserveSoc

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
            let minutes = BatteryPredictionEngine.chargeMinutes(from: arrive, to: depart, maxKw: min(120, vehicle.maxChargeKw), batteryKwh: vehicle.effectiveBatteryKwh)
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

        return Trip(userId: LocalData.guestUserId, vehicleId: vehicle.id,
                        name: "To \(to.name) (local estimate)",
                        origin: from, destination: to,
                        waypoints: [from] + familyStops.enumerated().map { Waypoint(kind: .familyStop, name: $0.element.name, coordinate: $0.element.coordinate, address: $0.element.address, dwellMinutes: $0.element.durationMinutes ?? 20, order: $0.offset + 1) } + stops + [to],
                        route: Route(polyline: polyline, distanceMetres: distanceKm * 1000,
                                     durationSeconds: drivingMinutes * 60,
                                     legs: [RouteLeg(from: from, to: to, distanceMetres: distanceKm * 1000,
                                                     durationSeconds: drivingMinutes * 60, instructions: instructions)]),
                        startSoc: startSoc, minArrivalSoc: minArrival, arrivalSoc: arrival,
                        totalMinutes: drivingMinutes + chargingMinutes + dwellMinutes,
                        drivingMinutes: drivingMinutes, chargingMinutes: chargingMinutes,
                        totalCost: cost, childAges: childAges, avoidTolls: avoidTolls)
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

    /// Alternate routes from MapKit (v8); straight-line estimate fallback.
    private func routes(from: GeoCoordinate, to: GeoCoordinate, avoidTolls: Bool) async -> [RouteData] {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: from.clLocation))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: to.clLocation))
        request.transportType = .automobile
        request.tollPreference = avoidTolls ? .avoid : .any
        request.departureDate = Date()
        request.requestsAlternateRoutes = true
        if let response = try? await MKDirections(request: request).calculate(), !response.routes.isEmpty {
            return response.routes.map { route in
                var buffer = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: route.polyline.pointCount)
                route.polyline.getCoordinates(&buffer, range: NSRange(location: 0, length: route.polyline.pointCount))
                let coords = buffer.map { GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude) }
                let steps = route.steps.filter { !$0.instructions.isEmpty }.map { step in
                    RouteInstruction(text: step.instructions, distanceMetres: step.distance,
                                     coordinate: GeoCoordinate(latitude: step.polyline.coordinate.latitude,
                                                               longitude: step.polyline.coordinate.longitude),
                                     maneuver: .straight)
                }
                return RouteData(km: route.distance / 1000,
                                 minutes: Int((route.expectedTravelTime / 60).rounded()),
                                 polyline: coords, instructions: steps)
            }
        }
        let straightKm = from.distance(to: to) / 1000
        let roadKm = straightKm * 1.3
        let avgKph = roadKm > 50 ? 80.0 : 40.0
        return [RouteData(km: roadKm, minutes: Int((roadKm / avgKph * 60).rounded()),
                          polyline: [from, to], instructions: [])]
    }

    func loadHistory() async -> [Trip] {
        (try? await api.get("v1/trips", query: [:])) ?? []
    }
    func cancel(_ trip: Trip) async {
        struct Empty: Encodable {}
        _ = try? await api.post("v1/trips/\(trip.id)/cancel", body: Empty()) as Trip
    }
}
