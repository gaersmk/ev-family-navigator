import Foundation
import Combine

/// Composition root. No singletons in features — everything is injected here.
/// Swift 6: @MainActor container, services are Sendable / actors where they own state.
@MainActor
final class AppContainer: ObservableObject {
    // MARK: - Core
    let keychain = KeychainStore()
    lazy var tokenStore = TokenStore(keychain: keychain)
    lazy var api: APIClientProtocol = APIClient(baseURL: AppConfig.apiBaseURL, tokenStore: tokenStore)
    lazy var cache = DiskCache()
    // MARK: - Services
    lazy var authService = AuthService(api: api, tokenStore: tokenStore)
    lazy var locationService = LocationService()
    lazy var vehicleService = VehicleService(api: api, cache: cache)
    lazy var tripService = TripPlannerService(api: api, location: locationService)
    lazy var chargingService = ChargingService(api: api)
    lazy var parkingService = ParkingService(api: api)
    lazy var destinationParking = DestinationParkingStore(parkingService: parkingService)
    lazy var trafficService = TrafficService(api: api)
    lazy var familyService = FamilyService(api: api)
    lazy var notificationService = NotificationService(api: api)
    lazy var favoritesService = FavoritesService(api: api)
    lazy var placeHistory = PlaceHistoryStore()
    lazy var offlineMapService = OfflineMapService()
    lazy var routeCache = RouteCache()
    lazy var routingService = RoutingService(api: api, offline: offlineMapService)
    lazy var etaService = ETAService(routing: routingService)
    lazy var rerouteService = TrafficRerouteService(routing: routingService)
    lazy var navigationSession = NavigationSession(etaService: etaService, rerouteService: rerouteService)

    @Published var session: SessionState = .signedOut
    @Published var selectedTab = 0
    @Published var activeTrip: Trip?
    func bootstrap() async {
        // UI tests launch with -uiTestSignedIn to skip Sign in with Apple,
        // which cannot complete in a simulator. Never set in production.
        if ProcessInfo.processInfo.arguments.contains("-uiTestSignedIn") {
            session = .signedIn
            // CI screenshots: -initialTab 0...4 opens that tab.
            if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-initialTab"),
               i + 1 < ProcessInfo.processInfo.arguments.count,
               let tab = Int(ProcessInfo.processInfo.arguments[i + 1]) {
                selectedTab = min(4, max(0, tab))
            }
            return
        }
        session = await authService.restoreSession() ? .signedIn : .signedOut
    }
}
enum SessionState { case signedOut, signedIn, needsOnboarding }
enum AppConfig {
    static var apiBaseURL: URL {
        URL(string: ProcessInfo.processInfo.environment["EVFN_API_URL"] ?? "https://api.evfamilynavigator.sg")!
    }
}
