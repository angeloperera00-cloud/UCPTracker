import Foundation
import SwiftUI
import SwiftData
import CoreLocation
import Observation

/// Sessione di tracciamento attiva a livello di app (MVVM: view model condiviso).
/// Salva i punti in modo continuo su SwiftData e consente il recupero
/// di un'operazione interrotta.
@MainActor
@Observable
final class TrackingSession {

    static let activeOperationKey = "ucp.activeOperationID"

    private let locationService = LocationTrackingService()
    private var modelContext: ModelContext?
    private var pendingPoints: [TrackingPoint] = []
    private var timer: Timer?

    private(set) var operation: SearchOperation?
    private(set) var isTracking = false
    private(set) var isPaused = false

    var routeCoordinates: [CLLocationCoordinate2D] = []
    var currentLocation: CLLocationCoordinate2D?
    var currentAccuracy: Double = 0
    var totalDistance: Double = 0
    var elapsed: TimeInterval = 0
    var batteryLevel: Int = 100
    var batteryWarning: String?
    var lastError: String?
    var gpsWeak = false

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let stored = UserDefaults.standard.double(forKey: "ucp.accuracyThreshold")
        if stored > 0 {
            locationService.filter.maxHorizontalAccuracy = stored
        }
        locationService.onValidPoint = { [weak self] point in
            Task { @MainActor in self?.handleValidPoint(point) }
        }
        locationService.onRawLocation = { [weak self] location in
            Task { @MainActor in self?.handleRawLocation(location) }
        }
        locationService.onError = { [weak self] message in
            Task { @MainActor in self?.lastError = message }
        }
    }

    func configure(context: ModelContext) {
        self.modelContext = context
    }

    var accuracyThreshold: Double {
        get { locationService.filter.maxHorizontalAccuracy }
        set { locationService.filter.maxHorizontalAccuracy = newValue }
    }

    // MARK: - Ciclo di vita

    func start(operation: SearchOperation) {
        self.operation = operation
        operation.status = .active
        routeCoordinates = operation.trackingPoints.map(\.coordinate)
        totalDistance = operation.totalDistance
        elapsed = Date().timeIntervalSince(operation.startDate)
        isTracking = true
        isPaused = false
        lastError = nil

        UserDefaults.standard.set(operation.id.uuidString, forKey: Self.activeOperationKey)
        try? modelContext?.save()

        locationService.start()
        startTimer()
    }

    /// Riprende un'operazione interrotta (crash, riavvio, chiusura app).
    func recover(operation: SearchOperation) {
        start(operation: operation)
    }

    func pause() {
        guard let operation else { return }
        isPaused = true
        operation.status = .paused
        locationService.pause()
        flushPendingPoints()
    }

    func resume() {
        guard let operation else { return }
        isPaused = false
        operation.status = .active
        locationService.resume()
    }

    func finish() {
        guard let operation else { return }
        flushPendingPoints()
        operation.endDate = Date()
        operation.status = .completed
        operation.totalDistance = DistanceCalculator.totalDistance(of: operation.trackingPoints)
        try? modelContext?.save()
        teardown()
    }

    func cancel() {
        guard let operation else { teardown(); return }
        flushPendingPoints()
        operation.status = .cancelled
        operation.endDate = Date()
        try? modelContext?.save()
        teardown()
    }

    private func teardown() {
        locationService.stop()
        timer?.invalidate()
        timer = nil
        isTracking = false
        isPaused = false
        operation = nil
        routeCoordinates = []
        totalDistance = 0
        elapsed = 0
        UserDefaults.standard.removeObject(forKey: Self.activeOperationKey)
    }

    // MARK: - Segnalazioni

    func addPOI(_ poi: PointOfInterest) {
        operation?.pointsOfInterest.append(poi)
        try? modelContext?.save()
    }

    // MARK: - Gestione punti

    private func handleValidPoint(_ point: TrackingPoint) {
        guard let operation else { return }
        if let last = operation.trackingPoints.last,
           let segment = DistanceCalculator.segmentDistance(from: last, to: point) {
            totalDistance += segment
        } else if operation.trackingPoints.isEmpty {
            totalDistance = 0
        }
        routeCoordinates.append(point.coordinate)
        pendingPoints.append(point)

        // Salvataggio continuo: ogni 10 punti
        if pendingPoints.count >= 10 {
            flushPendingPoints()
        }
    }

    private func flushPendingPoints() {
        guard let operation, !pendingPoints.isEmpty else { return }
        operation.trackingPoints.append(contentsOf: pendingPoints)
        operation.totalDistance = totalDistance
        pendingPoints.removeAll()
        try? modelContext?.save()
    }

    private func handleRawLocation(_ location: CLLocation) {
        currentLocation = location.coordinate
        currentAccuracy = max(location.horizontalAccuracy, 0)
        gpsWeak = location.horizontalAccuracy > accuracyThreshold || location.horizontalAccuracy < 0
    }

    // MARK: - Timer (durata, batteria, salvataggio periodico)

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard let operation else { return }
        if !isPaused {
            elapsed = Date().timeIntervalSince(operation.startDate)
        }
        let level = UIDevice.current.batteryLevel
        if level >= 0 {
            batteryLevel = Int(level * 100)
            if batteryLevel <= 10 {
                batteryWarning = "Batteria sotto il 10% – Collega il dispositivo a una fonte di alimentazione"
            } else if batteryLevel <= 20 {
                batteryWarning = "Batteria sotto il 20%"
            } else {
                batteryWarning = nil
            }
        }
        // Salvataggio periodico anche con pochi punti (ogni 15 secondi)
        if Int(elapsed) % 15 == 0 {
            flushPendingPoints()
        }
    }
}
