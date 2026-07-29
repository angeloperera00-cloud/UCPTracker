import Foundation
import CoreLocation

/// Servizio GPS a basso livello: gestisce CLLocationManager,
/// il tracciamento in background e il filtro dei punti.
final class LocationTrackingService: NSObject, CLLocationManagerDelegate {

    var filter = GPSFilter()

    /// Chiamato per ogni punto valido registrato.
    var onValidPoint: ((TrackingPoint) -> Void)?
    /// Chiamato per ogni aggiornamento grezzo (anche in pausa), per la UI.
    var onRawLocation: ((CLLocation) -> Void)?
    /// Chiamato in caso di errore di localizzazione.
    var onError: ((String) -> Void)?

    private let manager = CLLocationManager()
    private(set) var lastAcceptedLocation: CLLocation?
    private(set) var isRunning = false
    var isPaused = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.activityType = .fitness
    }

    func start() {
        guard CLLocationManager.locationServicesEnabled() else {
            onError?("Servizi di localizzazione non disponibili")
            return
        }
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.showsBackgroundLocationIndicator = true
        isRunning = true
        isPaused = false
        manager.startUpdatingLocation()
    }

    func pause() {
        isPaused = true
    }

    func resume() {
        isPaused = false
    }

    func stop() {
        isRunning = false
        isPaused = false
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        lastAcceptedLocation = nil
    }

    func requestSingleLocation() {
        manager.requestLocation()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for location in locations {
            onRawLocation?(location)
            guard isRunning, !isPaused else { continue }
            if filter.isValid(location, previous: lastAcceptedLocation) {
                lastAcceptedLocation = location
                onValidPoint?(TrackingPoint(location: location))
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let clError = error as? CLError
        switch clError?.code {
        case .denied:
            onError?("Autorizzazione alla posizione negata")
        case .locationUnknown:
            break // temporaneo, ignorare
        default:
            onError?("Impossibile avviare il tracciamento")
        }
    }
}
