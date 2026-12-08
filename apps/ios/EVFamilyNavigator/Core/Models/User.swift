import Foundation

public struct User: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var appleSub: String
    public var displayName: String?
    public var email: String?
    public var home: GeoCoordinate?
    public var homeName: String?
    public var childAges: [Int]
    public var preferredConnectors: [ConnectorType]
    public var preferredMaxWalkMetres: Int
    public var createdAt: Date
    public var updatedAt: Date
    public init(id: UUID = UUID(), appleSub: String, displayName: String? = nil, email: String? = nil, home: GeoCoordinate? = nil, homeName: String? = nil, childAges: [Int] = [], preferredConnectors: [ConnectorType] = [.ccs, .type2], preferredMaxWalkMetres: Int = 500, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id; self.appleSub = appleSub; self.displayName = displayName; self.email = email
        self.home = home; self.homeName = homeName; self.childAges = childAges
        self.preferredConnectors = preferredConnectors; self.preferredMaxWalkMetres = preferredMaxWalkMetres
        self.createdAt = createdAt; self.updatedAt = updatedAt
    }
}
public struct UserProfileUpdate: Codable, Sendable {
    public var displayName: String?
    public var home: GeoCoordinate?
    public var homeName: String?
    public var childAges: [Int]?
    public var preferredConnectors: [ConnectorType]?
    public var preferredMaxWalkMetres: Int?
}
