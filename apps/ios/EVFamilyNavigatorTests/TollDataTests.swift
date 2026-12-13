import XCTest
@testable import EVFamilyNavigator

final class TollDataTests: XCTestCase {
    /// Regression: Jurong West -> Kuala Lumpur showed RM1.80 (Skudai only)
    /// because matching was vertex-only within 300 m. A sparse polyline
    /// (vertices tens of km apart, offset ~1 km from plaza coordinates,
    /// as MapKit highway geometry + approximate plaza positions produce)
    /// must still match the PLUS corridor and total near RM33.21.
    func testPlusCorridorSparsePolyline() {
        // Sparse corridor vertices, each ~1 km east of the plaza table
        // positions, no vertex within 300 m of any plaza.
        // Highway-following vertices (MapKit geometry follows E2), each
        // offset ~1 km from plaza table positions, sparse between bends.
        let sparse: [GeoCoordinate] = [
            GeoCoordinate(latitude: 1.340, longitude: 103.720),
            GeoCoordinate(latitude: 1.558, longitude: 103.669),
            GeoCoordinate(latitude: 1.630, longitude: 103.640),
            GeoCoordinate(latitude: 1.720, longitude: 103.570),
            GeoCoordinate(latitude: 1.790, longitude: 103.540),
            GeoCoordinate(latitude: 1.918, longitude: 103.191),
            GeoCoordinate(latitude: 2.010, longitude: 103.070),
            GeoCoordinate(latitude: 2.140, longitude: 102.790),
            GeoCoordinate(latitude: 2.260, longitude: 102.550),
            GeoCoordinate(latitude: 2.310, longitude: 102.440),
            GeoCoordinate(latitude: 2.270, longitude: 102.300),
            GeoCoordinate(latitude: 2.430, longitude: 102.180),
            GeoCoordinate(latitude: 2.580, longitude: 102.050),
            GeoCoordinate(latitude: 2.700, longitude: 101.970),
            GeoCoordinate(latitude: 2.800, longitude: 101.830),
            GeoCoordinate(latitude: 2.940, longitude: 101.770),
            GeoCoordinate(latitude: 3.060, longitude: 101.720),
            GeoCoordinate(latitude: 3.139, longitude: 101.687),
        ]
        let summary = TollData.summary(polyline: sparse)
        XCTAssertGreaterThan(summary.totalMYR, 25,
                             "PLUS corridor should total near RM33.21, got RM\(summary.totalMYR)")
        XCTAssertLessThanOrEqual(summary.totalMYR, 33.21)
    }

    func testNoTollsOnLocalSingaporeRoute() {
        // Short Jurong-local polyline: no PLUS plazas, ERP S$0 on Sunday.
        let local: [GeoCoordinate] = [
            GeoCoordinate(latitude: 1.340, longitude: 103.710),
            GeoCoordinate(latitude: 1.350, longitude: 103.720),
        ]
        // 13 Dec 2026 is a Sunday; ERP weekdays only.
        var comps = DateComponents()
        comps.year = 2026; comps.month = 12; comps.day = 13; comps.hour = 9
        comps.timeZone = TimeZone(identifier: "Asia/Singapore")
        let sunday = Calendar(identifier: .gregorian).date(from: comps)!
        let summary = TollData.summary(polyline: local, departure: sunday)
        XCTAssertEqual(summary.totalMYR, 0)
        XCTAssertEqual(summary.totalSGD, 0)
    }
}
