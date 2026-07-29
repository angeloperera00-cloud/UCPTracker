import XCTest
import CoreLocation
@testable import UCPTracker

final class GPSFilterTests: XCTestCase {
    private func location(lat: Double = 40.82, lon: Double = 14.42,
                          accuracy: Double = 5, age: TimeInterval = 0,
                          now: Date = Date()) -> CLLocation {
        CLLocation(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                   altitude: 100, horizontalAccuracy: accuracy, verticalAccuracy: 5,
                   course: 0, speed: 1, timestamp: now.addingTimeInterval(-age))
    }

    func testRejectsNegativeAccuracy() {
        let filter = GPSFilter()
        let result = filter.evaluate(location(accuracy: -1), previous: nil)
        XCTAssertEqual(result, .negativeAccuracy)
    }

    func testRejectsAccuracyAboveThreshold() {
        let filter = GPSFilter(maxHorizontalAccuracy: 30)
        let result = filter.evaluate(location(accuracy: 45), previous: nil)
        XCTAssertEqual(result, .accuracyAboveThreshold)
    }

    func testAcceptsAccuracyWithinConfigurableThreshold() {
        let filter = GPSFilter(maxHorizontalAccuracy: 50)
        XCTAssertNil(filter.evaluate(location(accuracy: 45), previous: nil))
    }

    func testRejectsStaleReading() {
        let filter = GPSFilter()
        let result = filter.evaluate(location(age: 30), previous: nil)
        XCTAssertEqual(result, .tooOld)
    }

    func testRejectsZeroCoordinate() {
        let filter = GPSFilter()
        let result = filter.evaluate(location(lat: 0, lon: 0), previous: nil)
        XCTAssertEqual(result, .invalidCoordinate)
    }

    func testRejectsImplausibleJump() {
        let filter = GPSFilter()
        let now = Date()
        let previous = location(lat: 40.8200, lon: 14.4200, now: now.addingTimeInterval(-1))
        // ~1,1 km in 1 secondo
        let jumped = location(lat: 40.8300, lon: 14.4200, now: now)
        let result = filter.evaluate(jumped, previous: previous, now: now)
        XCTAssertEqual(result, .implausibleJump)
    }

    func testAcceptsNormalMovement() {
        let filter = GPSFilter()
        let now = Date()
        let previous = location(lat: 40.82000, lon: 14.42000, now: now.addingTimeInterval(-10))
        let next = location(lat: 40.82010, lon: 14.42000, now: now) // ~11 m in 10 s
        XCTAssertNil(filter.evaluate(next, previous: previous, now: now))
    }
}

final class DistanceCalculatorTests: XCTestCase {
    private func point(lat: Double, lon: Double, secondsFromStart: TimeInterval) -> TrackingPoint {
        TrackingPoint(latitude: lat, longitude: lon, altitude: 100,
                      timestamp: Date(timeIntervalSince1970: 1_700_000_000 + secondsFromStart),
                      horizontalAccuracy: 5, verticalAccuracy: 5, speed: 1, course: 0)
    }

    func testEmptyAndSinglePointAreZero() {
        XCTAssertEqual(DistanceCalculator.totalDistance(of: []), 0)
        XCTAssertEqual(DistanceCalculator.totalDistance(of: [point(lat: 40.82, lon: 14.42, secondsFromStart: 0)]), 0)
    }

    func testKnownDistance() {
        // ~111 m per 0,001° di latitudine
        let points = [
            point(lat: 40.820, lon: 14.420, secondsFromStart: 0),
            point(lat: 40.821, lon: 14.420, secondsFromStart: 60)
        ]
        let distance = DistanceCalculator.totalDistance(of: points)
        XCTAssertEqual(distance, 111, accuracy: 3)
    }

    func testSkipsImplausibleJumpSegments() {
        let points = [
            point(lat: 40.8200, lon: 14.4200, secondsFromStart: 0),
            point(lat: 40.8201, lon: 14.4200, secondsFromStart: 10),
            point(lat: 40.9200, lon: 14.4200, secondsFromStart: 11), // salto ~11 km in 1 s
            point(lat: 40.9201, lon: 14.4200, secondsFromStart: 21)
        ]
        let distance = DistanceCalculator.totalDistance(of: points)
        XCTAssertLessThan(distance, 100)
    }
}

final class FormatterTests: XCTestCase {
    func testMetersBelowKilometer() {
        XCTAssertEqual(UCPFormatters.distance(250), "250 m")
    }

    func testItalianKilometerFormatting() {
        XCTAssertEqual(UCPFormatters.distance(5680), "5,68 km")
    }

    func testDurationClock() {
        XCTAssertEqual(UCPFormatters.durationClock(5025), "01:23:45")
    }

    func testDurationCompact() {
        XCTAssertEqual(UCPFormatters.durationCompact(19920), "5 h 32 min")
    }

    func testExportFilenameSanitization() {
        let name = UCPFormatters.exportFilename(operationName: "Ricerca: Vesuvio / notte",
                                                format: .kml,
                                                date: Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertTrue(name.hasSuffix(".kml"))
        XCTAssertFalse(name.contains(":"))
        XCTAssertFalse(name.contains("/"))
        XCTAssertFalse(name.contains(" "))
    }
}

final class ExportTests: XCTestCase {
    private func sampleOperation() -> SearchOperation {
        let points = (0..<5).map { index in
            TrackingPoint(latitude: 40.82 + Double(index) * 0.001,
                          longitude: 14.42 + Double(index) * 0.001,
                          altitude: 100,
                          timestamp: Date(timeIntervalSince1970: 1_700_000_000 + Double(index) * 30),
                          horizontalAccuracy: 5, verticalAccuracy: 5, speed: 1, course: 0)
        }
        let poi = PointOfInterest(title: "Indizio test", category: .indizio,
                                  latitude: 40.821, longitude: 14.421,
                                  timestamp: Date(timeIntervalSince1970: 1_700_000_060))
        let area = SearchArea(name: "Area test", vertices: [
            Coordinate(latitude: 40.819, longitude: 14.419),
            Coordinate(latitude: 40.826, longitude: 14.419),
            Coordinate(latitude: 40.826, longitude: 14.426)
        ])
        return SearchOperation(name: "Operazione test",
                               handlerName: "Mario Rossi",
                               dogName: "Luna",
                               startDate: Date(timeIntervalSince1970: 1_700_000_000),
                               endDate: Date(timeIntervalSince1970: 1_700_000_150),
                               status: .completed,
                               trackingPoints: points,
                               pointsOfInterest: [poi],
                               searchArea: area,
                               totalDistance: 500)
    }

    func testKMLThrowsWithoutPoints() {
        let empty = SearchOperation(name: "Vuota")
        XCTAssertThrowsError(try KMLExporter().generate(for: empty))
    }

    func testKMLStructureAndCoordinateOrder() throws {
        let kml = try KMLExporter().generate(for: sampleOperation())
        XCTAssertTrue(kml.contains("<kml xmlns=\"http://www.opengis.net/kml/2.2\""))
        XCTAssertTrue(kml.contains("<LineString>"))
        XCTAssertTrue(kml.contains("<Polygon>"))
        XCTAssertTrue(kml.contains("Unità Cinofila Partenopea"))
        // Ordine lon,lat: la prima coordinata deve iniziare con 14.42 (longitudine)
        XCTAssertTrue(kml.contains("14.420000,40.820000"))
        XCTAssertFalse(kml.contains("40.820000,14.420000"))
    }

    func testKMLContainsPOIAndTimestamps() throws {
        let kml = try KMLExporter().generate(for: sampleOperation())
        XCTAssertTrue(kml.contains("Indizio test"))
        XCTAssertTrue(kml.contains("<gx:Track>"))
        XCTAssertTrue(kml.contains("<when>"))
    }

    func testGPXStructure() throws {
        let gpx = try GPXExporter().generate(for: sampleOperation())
        XCTAssertTrue(gpx.contains("<gpx version=\"1.1\""))
        XCTAssertTrue(gpx.contains("<trkpt lat=\"40.820000\" lon=\"14.420000\">"))
        XCTAssertTrue(gpx.contains("<wpt lat=\"40.821000\""))
        XCTAssertTrue(gpx.contains("<ele>"))
        XCTAssertTrue(gpx.contains("<time>"))
    }

    func testXMLEscaping() throws {
        let operation = sampleOperation()
        operation.name = "Ricerca <bosco> & \"valle\""
        let kml = try KMLExporter().generate(for: operation)
        XCTAssertTrue(kml.contains("Ricerca &lt;bosco&gt; &amp; &quot;valle&quot;"))
    }
}

final class ZipArchiveTests: XCTestCase {
    func testZipSignatures() {
        var archive = ZipArchive()
        archive.addFile(path: "doc.kml", data: Data("<kml/>".utf8))
        let zip = archive.build()

        // Firma local file header PK\x03\x04
        XCTAssertEqual(Array(zip.prefix(4)), [0x50, 0x4B, 0x03, 0x04])
        // Firma end of central directory PK\x05\x06 presente
        let eocd: [UInt8] = [0x50, 0x4B, 0x05, 0x06]
        let bytes = [UInt8](zip)
        var found = false
        if bytes.count >= 22 {
            for index in stride(from: bytes.count - 22, through: 0, by: -1) {
                if Array(bytes[index..<index+4]) == eocd { found = true; break }
            }
        }
        XCTAssertTrue(found)
    }

    func testCRC32KnownValue() {
        // CRC32 di "123456789" = 0xCBF43926
        let crc = ZipArchive.crc32(Data("123456789".utf8))
        XCTAssertEqual(crc, 0xCBF43926)
    }

    func testZipContainsFileData() {
        var archive = ZipArchive()
        let payload = Data("contenuto di prova".utf8)
        archive.addFile(path: "files/test.txt", data: payload)
        let zip = archive.build()
        XCTAssertNotNil(zip.range(of: payload))
        XCTAssertNotNil(zip.range(of: Data("files/test.txt".utf8)))
    }
}

final class SearchAreaTests: XCTestCase {
    func testAreaCalculation() {
        // Quadrato ~1 km x 1 km vicino a Napoli
        let area = SearchArea(name: "Test", vertices: [
            Coordinate(latitude: 40.820, longitude: 14.420),
            Coordinate(latitude: 40.829, longitude: 14.420),
            Coordinate(latitude: 40.829, longitude: 14.4319),
            Coordinate(latitude: 40.820, longitude: 14.4319)
        ])
        let squareKm = area.areaSquareMeters / 1_000_000
        XCTAssertEqual(squareKm, 1.0, accuracy: 0.1)
    }

    func testAreaRequiresThreeVertices() {
        let area = SearchArea(name: "Test", vertices: [
            Coordinate(latitude: 40.82, longitude: 14.42),
            Coordinate(latitude: 40.83, longitude: 14.42)
        ])
        XCTAssertEqual(area.areaSquareMeters, 0)
    }
}
