import Foundation

public enum ReviewTarget: String, Codable, Sendable {
    case chargingStation, parkingFacility, familyStop
}
public struct Review: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userId: UUID
    public var targetKind: ReviewTarget
    public var targetId: UUID
    public var rating: Int
    public var title: String?
    public var body: String?
    public var photoUrls: [String]
    public var helpfulCount: Int
    public var createdAt: Date
    public var updatedAt: Date
    public init(id: UUID = UUID(), userId: UUID, targetKind: ReviewTarget, targetId: UUID, rating: Int, title: String? = nil, body: String? = nil, photoUrls: [String] = [], helpfulCount: Int = 0, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id; self.userId = userId; self.targetKind = targetKind; self.targetId = targetId
        self.rating = min(5, max(1, rating)); self.title = title; self.body = body; self.photoUrls = photoUrls
        self.helpfulCount = helpfulCount; self.createdAt = createdAt; self.updatedAt = updatedAt
    }
}
