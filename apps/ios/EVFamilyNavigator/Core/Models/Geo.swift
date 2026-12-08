import Foundation
import CoreLocation

public struct GeoCoordinate: Codable, Equatable, Hashable, Sendable {
    public var latitude: Double
    public var longitude: Double
    public init(latitude: Double, longitude: Double) { self.latitude = latitude; self.longitude = longitude }
    public var clLocation: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
    public func distance(to other: GeoCoordinate) -> Double {
        let a = CLLocation(latitude: latitude, longitude: longitude)
        return a.distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }
}
public enum ConnectorType: String, Codable, CaseIterable, Sendable {
    case ccs = "CCS", nacs = "NACS", chademo = "CHAdeMO", type2 = "Type2"
    public var displayName: String { rawValue == "Type2" ? "Type 2" : rawValue }
}
public struct Money: Codable, Equatable, Sendable {
    public var minorUnits: Int
    public var currency: String
    public init(minorUnits: Int, currency: String = "SGD") { self.minorUnits = minorUnits; self.currency = currency }
    public static let zero = Money(minorUnits: 0)
    public var major: Double { Double(minorUnits) / 100 }
}
public struct Soc: Codable, Equatable, Sendable {
    public var percent: Double
    public init(_ percent: Double) { self.percent = min(100, max(0, percent)) }
}
