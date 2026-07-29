import Foundation
import CoreLocation

/// Calcolo della distanza del percorso sui punti consecutivi validi.
enum DistanceCalculator {
    /// Velocità oltre la quale un segmento è considerato un salto GPS non valido (m/s).
    static let maxSegmentSpeed: Double = 12

    /// Distanza totale (metri) sommando i segmenti consecutivi,
    /// ignorando i salti impossibili causati da letture errate.
    static func totalDistance(of points: [TrackingPoint]) -> Double {
        guard points.count >= 2 else { return 0 }
        var total: Double = 0
        var previous = points[0].clLocation
        for point in points.dropFirst() {
            let current = point.clLocation
            let segment = current.distance(from: previous)
            let dt = current.timestamp.timeIntervalSince(previous.timestamp)
            if dt > 0 && segment / dt > maxSegmentSpeed {
                previous = current
                continue
            }
            total += segment
            previous = current
        }
        return total
    }

    /// Distanza incrementale fra due punti, nil se il segmento è un salto non valido.
    static func segmentDistance(from a: TrackingPoint, to b: TrackingPoint) -> Double? {
        let la = a.clLocation, lb = b.clLocation
        let d = lb.distance(from: la)
        let dt = lb.timestamp.timeIntervalSince(la.timestamp)
        if dt > 0 && d / dt > maxSegmentSpeed { return nil }
        return d
    }
}
