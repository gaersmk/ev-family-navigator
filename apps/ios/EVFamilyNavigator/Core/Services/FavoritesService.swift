import Foundation
@MainActor
final class FavoritesService: ObservableObject {
    @Published var favorites: [FavoriteLocation] = []
    private let api: APIClientProtocol
    init(api: APIClientProtocol) { self.api = api }
    func load() async { favorites = (try? await api.get("v1/favorites", query: [:])) ?? [] }
    func add(_ f: FavoriteLocation) async {
        if let created: FavoriteLocation = try? await api.post("v1/favorites", body: f) { favorites.append(created) }
    }
    func remove(_ f: FavoriteLocation) async {
        struct Empty: Encodable {}
        _ = try? await api.post("v1/favorites/\(f.id)/delete", body: Empty()) as FavoriteLocation
        favorites.removeAll { $0.id == f.id }
    }
}
