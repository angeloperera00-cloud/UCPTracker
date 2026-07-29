import Foundation
import CoreLocation

/// Filtro dei punti GPS non validi.
/// Logica pura e testabile, indipendente da CoreLocation delegate.
struct GPSFilter {
    /// Precisione orizzontale massima accettata (metri). Configurabile.
    var maxHorizontalAccuracy: Double = 30
    /// Età massima della lettura (secondi).
    var maxAge: TimeInterval = 15
    /// Velocità massima plausibile per un conduttore a piedi (m/s). Evita picchi.
    var maxPlausibleSpeed: Double = 12
    /// Distanza minima dal punto precedente per registrare (metri).
    var minDistance: Double = 3

    enum RejectionReason: Equatable {
        case negativeAccuracy
        case accuracyAboveThreshold
        case tooOld
        case invalidCoordinate
        case implausibleJump
        case tooClose
    }

    /// Valuta un punto. Restituisce nil se valido, altrimenti il motivo dello scarto.
    func evaluate(_ location: CLLocation, previous: CLLocation?, now: Date = Date()) -> RejectionReason? {
        if location.horizontalAccuracy < 0 { return .negativeAccuracy }
        if location.horizontalAccuracy > maxHorizontalAccuracy { return .accuracyAboveThreshold }
        if now.timeIntervalSince(location.timestamp) > maxAge { return .tooOld }
        if !CLLocationCoordinate2DIsValid(location.coordinate) { return .invalidCoordinate }
        if abs(location.coordinate.latitude) < 0.000001 && abs(location.coordinate.longitude) < 0.000001 {
            return .invalidCoordinate
        }
        if let previous {
            let distance = location.distance(from: previous)
            let dt = location.timestamp.timeIntervalSince(previous.timestamp)
            if dt > 0, distance / dt > maxPlausibleSpeed { return .implausibleJump }
            if distance < minDistance { return .tooClose }
        }
        return nil
    }

    func isValid(_ location: CLLocation, previous: CLLocation?, now: Date = Date()) -> Bool {
        evaluate(location, previous: previous, now: now) == nil
    }
}
