import Foundation
import CoreLocation
import AVFoundation
import Photos
import Observation

/// Stato delle autorizzazioni dell'app.
@Observable
final class PermissionsService: NSObject, CLLocationManagerDelegate {
    static let shared = PermissionsService()

    private let locationManager = CLLocationManager()

    var locationStatus: CLAuthorizationStatus = .notDetermined
    var accuracyAuthorization: CLAccuracyAuthorization = .fullAccuracy

    override init() {
        super.init()
        locationManager.delegate = self
        locationStatus = locationManager.authorizationStatus
        accuracyAuthorization = locationManager.accuracyAuthorization
    }

    var hasWhenInUse: Bool {
        locationStatus == .authorizedWhenInUse || locationStatus == .authorizedAlways
    }

    var hasAlways: Bool {
        locationStatus == .authorizedAlways
    }

    var locationDenied: Bool {
        locationStatus == .denied || locationStatus == .restricted
    }

    var locationStatusIT: String {
        switch locationStatus {
        case .authorizedAlways:    return "Sempre consentita"
        case .authorizedWhenInUse: return "Solo durante l'uso"
        case .denied:              return "Negata"
        case .restricted:          return "Limitata"
        case .notDetermined:       return "Non richiesta"
        @unknown default:          return "Sconosciuta"
        }
    }

    func requestWhenInUse() {
        locationManager.requestWhenInUseAuthorization()
    }

    func requestAlways() {
        locationManager.requestAlwaysAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        locationStatus = manager.authorizationStatus
        accuracyAuthorization = manager.accuracyAuthorization
    }

    // MARK: - Fotocamera e libreria

    var cameraStatus: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    var photoLibraryStatus: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestCamera() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }
}
