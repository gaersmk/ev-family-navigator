import XCTest
@testable import EVFamilyNavigator

final class ChargingPhotoLotTests: XCTestCase {
    /// LTA real schema: position "L1 Lot 123", plugTypes/evIds status,
    /// longtitude [sic] spelling.
    func testLTAParsePositionAndEvIds() {
        let json = """
        {"name":"123 Road A","address":"123 Road A Singapore 123456",
         "latitude":1.34,"longtitude":103.71,"locationId":"loc1","status":"1",
         "chargingPoints":[
           {"status":"1","operator":"SP Mobility","position":"L1 Lot 123","name":"CP1","id":"cp1",
            "plugTypes":[{"plugType":"CCS2","powerRating":"DC","chargingSpeed":120,
                          "price":0.95,"priceType":"kWh",
                          "evIds":[{"status":"1"},{"status":"0"},{"status":""}]}]},
           {"status":"0","operator":"SP Mobility","position":"L1 Lot 124","name":"CP2","id":"cp2",
            "plugTypes":[{"plugType":"Type 2","chargingSpeed":22,"price":0.70,
                          "evIds":[{"status":"0"}]}]}
         ]}
        """
        let stations = ChargingService.parseLTA(Data(json.utf8))
        XCTAssertEqual(stations.count, 1)
        let s = stations[0]
        XCTAssertEqual(s.lotInfo, "L1 Lot 123 · L1 Lot 124")
        XCTAssertEqual(s.operatorName, "SP Mobility")
        XCTAssertEqual(s.chargers.count, 4)
        XCTAssertEqual(s.availableCount, 1)
        XCTAssertEqual(s.maxKw, 120)
        XCTAssertEqual(s.chargers.first?.pricePerKwh?.minorUnits, 95)
    }

    func testLTAParseValueWrapperLegacy() {
        let json = """
        {"value":[{"name":"Legacy","latitude":1.3,"longitude":103.8,
          "chargingPoints":[{"status":1,"position":"B2 Lot 9",
            "connectors":[{"plugType":"CCS","chargingSpeed":50,"status":1,"price":0.6}]}]}]}
        """
        let stations = ChargingService.parseLTA(Data(json.utf8))
        XCTAssertEqual(stations.first?.lotInfo, "B2 Lot 9")
        XCTAssertEqual(stations.first?.availableCount, 1)
    }

    /// OCM MediaItems: featured first, disabled/video dropped,
    /// AccessComments lot extraction.
    func testOCMParseMediaAndAccessNotes() {
        let json = """
        [{"ID":42,
          "AddressInfo":{"Title":"Mall Charger","AddressLine1":"1 Mall Rd","Town":"Jurong",
                         "Latitude":1.34,"Longitude":103.71,
                         "AccessComments":"Level B2, lots 123-124 near the lift lobby"},
          "Connections":[{"ConnectionType":{"Title":"CCS (Type 2)"},"PowerKW":120}],
          "OperatorInfo":{"Title":"Charge+"},
          "MediaItems":[
            {"ItemURL":"https://example.com/a.jpg","IsFeaturedItem":false,"IsEnabled":true},
            {"ItemURL":"https://example.com/featured.jpg","IsFeaturedItem":true,"IsEnabled":true},
            {"ItemURL":"https://example.com/off.jpg","IsEnabled":false},
            {"ItemURL":"https://example.com/v.mp4","IsVideo":true}
          ]}]
        """
        let stations = ChargingService.parseOCM(Data(json.utf8))
        XCTAssertEqual(stations.count, 1)
        let s = stations[0]
        XCTAssertEqual(s.photoUrls, ["https://example.com/featured.jpg",
                                     "https://example.com/a.jpg"])
        XCTAssertEqual(s.photoSourceLabel, "Exact station photo (OpenChargeMap)")
        XCTAssertNotNil(s.lotInfo)
        XCTAssertTrue(s.lotInfo?.contains("123") == true)
        XCTAssertEqual(s.accessNotes, "Level B2, lots 123-124 near the lift lobby")
    }

    func testExtractLotInfoNilWhenAbsent() {
        XCTAssertNil(ChargingService.extractLotInfo(from: "Open 24 hours, near food court"))
        XCTAssertNil(ChargingService.extractLotInfo(from: nil))
    }

    func testMergeKeepsPhotoAndLot() {
        let coord = GeoCoordinate(latitude: 1.34, longitude: 103.71)
        let lta = ChargingStation(source: "ltaDataMall", externalId: "1", name: "A",
                                  coordinate: coord, lotInfo: "L1 Lot 123")
        let ocm = ChargingStation(source: "openChargeMap", externalId: "2", name: "A",
                                  coordinate: coord,
                                  photoUrls: ["https://example.com/x.jpg"],
                                  photoSourceLabel: "Exact station photo (OpenChargeMap)")
        let merged = ChargingService.merged(lta, ocm)
        XCTAssertEqual(merged.lotInfo, "L1 Lot 123")
        XCTAssertEqual(merged.photoUrls, ["https://example.com/x.jpg"])
    }

    /// Old payloads without photo/lot fields still decode.
    func testStationDecodesWithoutNewFields() throws {
        let json = """
        {"id":"00000000-0000-0000-0000-000000000001","source":"appleMaps",
         "externalId":"x","name":"Old","coordinate":{"latitude":1.3,"longitude":103.8},
         "chargers":[],"reliabilityScore":0.5,"confidenceScore":0.5,
         "reviewCount":0,"amenities":[],"is24Hours":false,"updatedAt":0}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let s = try decoder.decode(ChargingStation.self, from: Data(json.utf8))
        XCTAssertEqual(s.photoUrls, [])
        XCTAssertNil(s.lotInfo)
        XCTAssertEqual(s.lotChipText, "Lot not listed — check signage")
    }
}
