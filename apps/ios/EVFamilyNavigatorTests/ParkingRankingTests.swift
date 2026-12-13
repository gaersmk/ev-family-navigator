import XCTest
@testable import EVFamilyNavigator

final class ParkingRankingTests: XCTestCase {
    private let destination = GeoCoordinate(latitude: 1.3404, longitude: 103.7090)

    private func facility(_ name: String, metresEast: Double,
                          lots: Int?, hourlyMinor: Int?) -> ParkingFacility {
        // ~111320 m per degree of longitude at the equator (close enough in SG).
        let coord = GeoCoordinate(latitude: destination.latitude,
                                  longitude: destination.longitude + metresEast / 111_320)
        return ParkingFacility(source: "test", name: name, coordinate: coord,
                               availableBays: lots,
                               hourlyRate: hourlyMinor.map { Money(minorUnits: $0) })
    }

    func testCheapestKnownRateBeatsUnknownAndNearest() {
        let picks = ParkingRecommendationEngine.picks([
            facility("Mall unknown rate", metresEast: 100, lots: 50, hourlyMinor: nil),
            facility("HDB cheap", metresEast: 800, lots: 20, hourlyMinor: 120),
            facility("URA central", metresEast: 300, lots: 20, hourlyMinor: 240),
        ], destination: destination)
        XCTAssertEqual(picks.cheapest?.name, "HDB cheap")
        XCTAssertEqual(picks.mostConvenient?.name, "Mall unknown rate")
    }

    func testFullCarparkLosesConvenience() {
        let picks = ParkingRecommendationEngine.picks([
            facility("Nearest but full", metresEast: 100, lots: 0, hourlyMinor: 120),
            facility("Farther with lots", metresEast: 400, lots: 30, hourlyMinor: 120),
        ], destination: destination)
        XCTAssertEqual(picks.mostConvenient?.name, "Farther with lots")
    }

    func testUnknownLotsPenaltyAndRadiusFilter() {
        let picks = ParkingRecommendationEngine.picks([
            facility("Near unknown lots", metresEast: 100, lots: nil, hourlyMinor: nil),
            facility("Outside 1 km", metresEast: 1500, lots: 99, hourlyMinor: 60),
        ], destination: destination)
        XCTAssertEqual(picks.withinRadius.count, 1)
        XCTAssertEqual(picks.mostConvenient?.name, "Near unknown lots")
        XCTAssertNil(picks.cheapest, "No known rates -> no cheapest pick")
    }

    func testCheapestTieBreaksByDistance() {
        let picks = ParkingRecommendationEngine.picks([
            facility("Far same rate", metresEast: 700, lots: 10, hourlyMinor: 120),
            facility("Near same rate", metresEast: 200, lots: 10, hourlyMinor: 120),
        ], destination: destination)
        XCTAssertEqual(picks.cheapest?.name, "Near same rate")
        XCTAssertEqual(picks.others.count, 1)
    }
}

final class MallParkingRatesTests: XCTestCase {
    func testMatchesMallByNameAndAlias() {
        XCTAssertNotNil(MallParkingRates.match(facilityName: "Jem"))
        XCTAssertNotNil(MallParkingRates.match(facilityName: "Takashimaya Shopping Centre"))
        XCTAssertNotNil(MallParkingRates.match(facilityName: "Mid Valley Southkey Car Park"))
        XCTAssertNil(MallParkingRates.match(facilityName: "Blk 123 Multi-Storey Car Park"))
    }
    func testEnrichSetsRateAndNote() {
        let f = ParkingFacility(source: "ltaDataMall", name: "VivoCity",
                                coordinate: GeoCoordinate(latitude: 1.264, longitude: 103.822))
        let enriched = MallParkingRates.enrich(f)
        XCTAssertEqual(enriched.hourlyRate?.currency, "SGD")
        XCTAssertTrue(enriched.restrictions?.contains("check signage") == true)
    }
}
