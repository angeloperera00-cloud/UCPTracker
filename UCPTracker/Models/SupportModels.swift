import Foundation
import CoreLocation

// MARK: - Punto di tracciamento GPS
struct TrackingPoint: Codable, Identifiable, Hashable {
    let id: UUID
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let timestamp: Date
    let horizontalAccuracy: Double
    let verticalAccuracy: Double
    let speed: Double
    let course: Double

    init(id: UUID = UUID(),
         latitude: Double,
         longitude: Double,
         altitude: Double,
         timestamp: Date,
         horizontalAccuracy: Double,
         verticalAccuracy: Double,
         speed: Double,
         course: Double) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.timestamp = timestamp
        self.horizontalAccuracy = horizontalAccuracy
        self.verticalAccuracy = verticalAccuracy
        self.speed = speed
        self.course = course
    }

    init(location: CLLocation) {
        self.init(latitude: location.coordinate.latitude,
                  longitude: location.coordinate.longitude,
                  altitude: location.altitude,
                  timestamp: location.timestamp,
                  horizontalAccuracy: location.horizontalAccuracy,
                  verticalAccuracy: location.verticalAccuracy,
                  speed: location.speed,
                  course: location.course)
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var clLocation: CLLocation {
        CLLocation(coordinate: coordinate,
                   altitude: altitude,
                   horizontalAccuracy: horizontalAccuracy,
                   verticalAccuracy: verticalAccuracy,
                   course: course,
                   speed: speed,
                   timestamp: timestamp)
    }
}

// MARK: - Coordinata semplice (Codable)
struct Coordinate: Codable, Hashable, Identifiable {
    var id: UUID
    var latitude: Double
    var longitude: Double

    init(id: UUID = UUID(), latitude: Double, longitude: Double) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
    }

    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

// MARK: - Area di ricerca
struct SearchArea: Codable, Hashable {
    var name: String
    var vertices: [Coordinate]

    /// Centro geometrico dell'area
    var center: CLLocationCoordinate2D {
        guard !vertices.isEmpty else { return CLLocationCoordinate2D(latitude: 0, longitude: 0) }
        let lat = vertices.map(\.latitude).reduce(0, +) / Double(vertices.count)
        let lon = vertices.map(\.longitude).reduce(0, +) / Double(vertices.count)
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    /// Superficie approssimata in metri quadrati (formula del poligono su proiezione locale)
    var areaSquareMeters: Double {
        guard vertices.count >= 3 else { return 0 }
        let refLat = center.latitude * .pi / 180
        let metersPerDegLat = 111_132.0
        let metersPerDegLon = 111_320.0 * cos(refLat)
        let pts = vertices.map { v -> (x: Double, y: Double) in
            (x: v.longitude * metersPerDegLon, y: v.latitude * metersPerDegLat)
        }
        var sum = 0.0
        for i in 0..<pts.count {
            let j = (i + 1) % pts.count
            sum += pts[i].x * pts[j].y - pts[j].x * pts[i].y
        }
        return abs(sum) / 2
    }
}

// MARK: - Punto di interesse / segnalazione
struct PointOfInterest: Codable, Identifiable, Hashable {
    var id: UUID
    var title: String
    var category: POICategory
    var descriptionText: String
    var latitude: Double
    var longitude: Double
    var timestamp: Date
    var photoFilenames: [String]
    var writtenNote: String
    var priority: POIPriority
    var operatorName: String

    init(id: UUID = UUID(),
         title: String,
         category: POICategory,
         descriptionText: String = "",
         latitude: Double,
         longitude: Double,
         timestamp: Date = Date(),
         photoFilenames: [String] = [],
         writtenNote: String = "",
         priority: POIPriority = .media,
         operatorName: String = "") {
        self.id = id
        self.title = title
        self.category = category
        self.descriptionText = descriptionText
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.photoFilenames = photoFilenames
        self.writtenNote = writtenNote
        self.priority = priority
        self.operatorName = operatorName
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

// MARK: - Fotografia dell'operazione
struct OperationPhoto: Codable, Identifiable, Hashable {
    var id: UUID
    var filename: String
    var timestamp: Date
    var latitude: Double?
    var longitude: Double?
    var caption: String

    init(id: UUID = UUID(),
         filename: String,
         timestamp: Date = Date(),
         latitude: Double? = nil,
         longitude: Double? = nil,
         caption: String = "") {
        self.id = id
        self.filename = filename
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.caption = caption
    }
}
