import SwiftUI
import MapKit

struct LiveTrackingView: View {
    @Environment(TrackingSession.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var mapStyleIndex = 2
    @State private var showAddPOI = false
    @State private var showFinishConfirmation = false
    @State private var finishedOperation: SearchOperation?

    private let mapStyles: [MapStyle] = [.standard, .hybrid, .imagery]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                statusRow

                trackingMap
                    .frame(height: 380)
                    .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))

                statsBar

                if let warning = session.batteryWarning {
                    warningBanner(warning, color: .orange)
                }
                if session.gpsWeak {
                    warningBanner("Precisione GPS insufficiente", color: UCPColor.red)
                }
                if let error = session.lastError {
                    warningBanner(error, color: UCPColor.red)
                }

                Button {
                    showAddPOI = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.headline)
                        Text("Aggiungi segnalazione")
                            .font(.headline)
                    }
                    .foregroundStyle(UCPColor.navy)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 52)
                    .background(UCPColor.card)
                    .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.buttonRadius, style: .continuous))
                }

                if session.isPaused {
                    UCPPrimaryButton(title: "Riprendi tracciamento", systemImage: "play.fill", color: UCPColor.green) {
                        session.resume()
                    }
                } else {
                    UCPSecondaryButton(title: "Pausa", systemImage: "pause.fill") {
                        session.pause()
                    }
                }

                UCPPrimaryButton(title: "Termina ricerca", systemImage: "stop.fill") {
                    showFinishConfirmation = true
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Ricerca in corso")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
        }
        .sheet(isPresented: $showAddPOI) {
            AddPOIView()
        }
        .confirmationDialog("Sei sicuro di voler terminare la ricerca?",
                            isPresented: $showFinishConfirmation,
                            titleVisibility: .visible) {
            Button("Termina operazione", role: .destructive) {
                finishedOperation = session.operation
                session.finish()
            }
            Button("Annulla", role: .cancel) {}
        }
        .navigationDestination(item: $finishedOperation) { operation in
            OperationSummaryView(operation: operation)
        }
    }

    // MARK: - Sezioni

    private var statusRow: some View {
        HStack {
            if session.isPaused {
                UCPStatusBadge(text: "Tracciamento in pausa", color: .orange)
            } else if session.isTracking {
                UCPStatusBadge(text: "Tracciamento attivo", color: UCPColor.green)
            } else {
                UCPStatusBadge(text: "Tracciamento non attivo", color: .gray)
            }
            Spacer()
            Text("Attivo anche in background")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
    }

    private var trackingMap: some View {
        Map(position: $position) {
            UserAnnotation()

            if session.routeCoordinates.count >= 2 {
                MapPolyline(coordinates: session.routeCoordinates)
                    .stroke(.blue, lineWidth: 4)
            }

            if let first = session.routeCoordinates.first {
                Annotation("Partenza", coordinate: first) {
                    Image(systemName: "play.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white, UCPColor.green)
                }
            }

            if let area = session.operation?.searchArea, area.vertices.count >= 3 {
                MapPolygon(coordinates: area.vertices.map(\.clCoordinate))
                    .foregroundStyle(UCPColor.yellow.opacity(0.12))
                MapPolyline(coordinates: Self.closedRing(for: area))
                    .stroke(UCPColor.yellow, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
            }

            if let pois = session.operation?.pointsOfInterest {
                ForEach(pois) { poi in
                    Annotation(poi.title.isEmpty ? poi.category.labelIT : poi.title,
                               coordinate: poi.coordinate) {
                        Image(systemName: poi.category.systemImage)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(7)
                            .background(poi.category.color)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    }
                }
            }
        }
        .mapStyle(mapStyles[mapStyleIndex])
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .overlay(alignment: .topTrailing) {
            Button {
                mapStyleIndex = (mapStyleIndex + 1) % mapStyles.count
            } label: {
                Image(systemName: "square.3.layers.3d")
                    .font(.headline)
                    .foregroundStyle(UCPColor.navy)
                    .frame(width: 44, height: 44)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(10)
            .accessibilityLabel("Cambia tipo di mappa")
        }
        .overlay(alignment: .topLeading) {
            if session.operation?.searchArea != nil {
                Label("Area di ricerca", systemImage: "rectangle.dashed")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(UCPColor.navy.opacity(0.85))
                    .clipShape(Capsule())
                    .padding(10)
            }
        }
    }

    static func closedRing(for area: SearchArea) -> [CLLocationCoordinate2D] {
        var ring = area.vertices.map(\.clCoordinate)
        if let first = ring.first { ring.append(first) }
        return ring
    }

    private var statsBar: some View {
        HStack(spacing: 0) {
            UCPStatTile(systemImage: "point.topleft.down.to.point.bottomright.curvepath",
                        title: "Distanza percorsa",
                        value: UCPFormatters.distance(session.totalDistance))
            divider
            UCPStatTile(systemImage: "clock",
                        title: "Durata",
                        value: UCPFormatters.durationClock(session.elapsed))
            divider
            UCPStatTile(systemImage: "scope",
                        title: "Precisione GPS",
                        value: session.currentAccuracy > 0 ? "± \(Int(session.currentAccuracy)) m" : "—",
                        valueColor: session.gpsWeak ? UCPColor.yellow : .white)
            divider
            UCPStatTile(systemImage: "battery.75",
                        title: "Batteria",
                        value: "\(session.batteryLevel)%",
                        valueColor: session.batteryLevel <= 20 ? UCPColor.yellow : UCPColor.green)
        }
        .padding(.vertical, 14)
        .background(UCPColor.navyLight)
        .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
    }

    private var divider: some View {
        Rectangle()
            .fill(.white.opacity(0.15))
            .frame(width: 1, height: 48)
    }

    private func warningBanner(_ text: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(text)
                .font(.subheadline.weight(.semibold))
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(12)
        .background(color)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
