import CarPlay
import MapKit
/// Navigation template: CPMapTemplate with trip preview, maneuvers, and ETA.
/// Voice-first: no typing, no lists >12 rows, no images that distract.
/// Manoeuvre instructions come from NavigationSession; ETA from ETAService.
final class CarPlayNavigationTemplate {
    static func mapTemplate(trip: Trip) -> CPMapTemplate {
        let template = CPMapTemplate()
        template.showTripPreviews([CPTrip(origin: MKMapItemForWaypoint(trip.origin), destination: MKMapItemForWaypoint(trip.destination), routeChoices: [])], textConfiguration: CPTripPreviewTextConfiguration(startButtonTitle: "To \(trip.destination.name)", additionalRoutesButtonTitle: nil, overviewButtonTitle: nil))
        return template
    }
}
func MKMapItemForWaypoint(_ w: Waypoint) -> MKMapItem {
    MKMapItem(placemark: MKPlacemark(coordinate: w.coordinate.clLocation, addressDictionary: ["Name": w.name]))
}
