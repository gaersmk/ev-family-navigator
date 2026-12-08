import Foundation

public enum ChargingSessionStatus: String, Codable, CaseIterable, Sendable {
    case planned, active, completed, failed, cancelled
}
public struct ChargingSession: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var userId: UUID
    public var vehicleId: UUID
    public var stationId: UUID
    public var chargerId: UUID?
    public var tripId: UUID?
    public var startSoc: Soc
    public var endSoc: Soc?
    public var targetSoc: Soc
    public var energyKwh: Double?
    public var cost: Money?
    public var durationMinutes: Int?
    public var status: ChargingSessionStatus
    public var startedAt: Date
    public var endedAt: Date?
    public init(id: UUID = UUID(), userId: UUID, vehicleId: UUID, stationId: UUID, chargerId: UUID? = nil, tripId: UUID? = nil, startSoc: Soc, endSoc: Soc? = nil, targetSoc: Soc, energyKwh: Double? = nil, cost: Money? = nil, durationMinutes: Int? = nil, status: ChargingSessionStatus = .planned, startedAt: Date = Date(), endedAt: Date? = nil) {
        self.id = id; self.userId = userId; self.vehicleId = vehicleId; self.stationId = stationId; self.chargerId = chargerId
        self.tripId = tripId; self.startSoc = startSoc; self.endSoc = endSoc; self.targetSoc = targetSoc
        self.energyKwh = energyKwh; self.cost = cost; self.durationMinutes = durationMinutes; self.status = status
        self.startedAt = startedAt; self.endedAt = endedAt
    }
}
