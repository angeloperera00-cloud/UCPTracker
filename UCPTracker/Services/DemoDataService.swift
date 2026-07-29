import Foundation
import SwiftData
import CoreLocation

/// Modalità dimostrativa: crea un'operazione completa con dati simulati.
/// I dati demo sono marcati con isDemo e non si mescolano alle operazioni reali.
enum DemoDataService {

    @MainActor
    static func createDemoOperation(context: ModelContext) -> SearchOperation {
        // Percorso simulato sulle pendici del Vesuvio
        let start = CLLocationCoordinate2D(latitude: 40.8214, longitude: 14.4260)
        let startTime = Date().addingTimeInterval(-5400) // 1,5 ore fa

        var points: [TrackingPoint] = []
        var lat = start.latitude
        var lon = start.longitude
        var time = startTime
        var seed: UInt64 = 42

        func pseudoRandom() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(UInt32.max) - 0.5
        }

        for i in 0..<360 {
            let angle = Double(i) / 360.0 * 4 * .pi
            lat += 0.00006 + 0.00003 * sin(angle) + pseudoRandom() * 0.00002
            lon += 0.00005 * cos(angle) + pseudoRandom() * 0.00002
            time = time.addingTimeInterval(12)
            points.append(TrackingPoint(latitude: lat,
                                        longitude: lon,
                                        altitude: 420 + Double(i) * 0.4,
                                        timestamp: time,
                                        horizontalAccuracy: 4 + abs(pseudoRandom()) * 4,
                                        verticalAccuracy: 6,
                                        speed: 1.2,
                                        course: 45))
        }

        let area = SearchArea(name: "Area demo Vesuvio", vertices: [
            Coordinate(latitude: start.latitude - 0.004, longitude: start.longitude - 0.004),
            Coordinate(latitude: start.latitude + 0.020, longitude: start.longitude - 0.006),
            Coordinate(latitude: start.latitude + 0.026, longitude: start.longitude + 0.014),
            Coordinate(latitude: start.latitude + 0.004, longitude: start.longitude + 0.020),
            Coordinate(latitude: start.latitude - 0.006, longitude: start.longitude + 0.008)
        ])

        let mid = points[180]
        let pois = [
            PointOfInterest(title: "Zaino ritrovato",
                            category: .oggettoTrovato,
                            descriptionText: "Zaino blu vicino al sentiero",
                            latitude: points[90].latitude, longitude: points[90].longitude,
                            timestamp: points[90].timestamp,
                            priority: .alta,
                            operatorName: "Operatore demo"),
            PointOfInterest(title: "Segnalazione del cane",
                            category: .segnalazioneCane,
                            descriptionText: "Il cane ha marcato la zona",
                            latitude: mid.latitude, longitude: mid.longitude,
                            timestamp: mid.timestamp,
                            priority: .alta,
                            operatorName: "Operatore demo"),
            PointOfInterest(title: "Zona da ricontrollare",
                            category: .areaDaRicontrollare,
                            descriptionText: "Vegetazione fitta, visibilità ridotta",
                            latitude: points[300].latitude, longitude: points[300].longitude,
                            timestamp: points[300].timestamp,
                            priority: .media,
                            operatorName: "Operatore demo")
        ]

        let operation = SearchOperation(name: "Operazione dimostrativa",
                                        interventionCode: "DEMO-001",
                                        handlerName: "Operatore demo",
                                        dogName: "Cane demo",
                                        teamName: "Squadra demo",
                                        startDate: startTime,
                                        endDate: time,
                                        status: .completed,
                                        trackingPoints: points,
                                        pointsOfInterest: pois,
                                        searchArea: area,
                                        notes: "Operazione generata in modalità dimostrativa",
                                        searchType: .superficie,
                                        locality: "Vesuvio (demo)",
                                        isDemo: true)
        operation.totalDistance = DistanceCalculator.totalDistance(of: points)
        context.insert(operation)
        try? context.save()
        return operation
    }
}
