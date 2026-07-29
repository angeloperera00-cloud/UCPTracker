import SwiftUI
import SwiftData
import MapKit

/// Scheda "Mappa": posizione attuale, percorsi precedenti e segnalazioni.
struct MapTabView: View {
    @Environment(TrackingSession.self) private var session

    @Query(sort: \SearchOperation.startDate, order: .reverse)
    private var operations: [SearchOperation]

    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var mapStyleIndex = 0
    @State private var showPreviousRoutes = true
    @State private var showPOIs = true

    private let mapStyles: [MapStyle] = [.standard, .hybrid, .imagery]
    private let styleNames = ["Standard", "Ibrida", "Satellite"]

    private var completedOperations: [SearchOperation] {
        operations.filter { $0.status == .completed && !$0.trackingPoints.isEmpty }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $position) {
                    UserAnnotation()

                    // Percorso della sessione attiva
                    if session.isTracking, session.routeCoordinates.count >= 2 {
                        MapPolyline(coordinates: session.routeCoordinates)
                            .stroke(.blue, lineWidth: 4)
                    }

                    // Percorsi delle operazioni completate
                    if showPreviousRoutes {
                        ForEach(completedOperations) { operation in
                            MapPolyline(coordinates: operation.trackingPoints.map(\.coordinate))
                                .stroke(UCPColor.yellow.opacity(0.8), lineWidth: 3)
                        }
                    }

                    // Segnalazioni
                    if showPOIs {
                        ForEach(completedOperations) { operation in
                            ForEach(operation.pointsOfInterest) { poi in
                                Annotation(poi.title.isEmpty ? poi.category.labelIT : poi.title,
                                           coordinate: poi.coordinate) {
                                    Image(systemName: poi.category.systemImage)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(5)
                                        .background(poi.category.color)
                                        .clipShape(Circle())
                                        .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
                                }
                            }
                        }
                    }
                }
                .mapStyle(mapStyles[mapStyleIndex])
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }

                controlsCard
                    .padding(16)
            }
            .navigationTitle("Mappa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
            }
        }
    }

    private var controlsCard: some View {
        UCPCard(padding: 12) {
            VStack(spacing: 10) {
                HStack {
                    Text("Tipo di mappa")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(UCPColor.textDark)
                    Spacer()
                    Picker("Tipo di mappa", selection: $mapStyleIndex) {
                        ForEach(0..<3, id: \.self) { index in
                            Text(styleNames[index]).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 240)
                }
                Divider()
                Toggle(isOn: $showPreviousRoutes) {
                    Label("Percorsi precedenti", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(UCPColor.textDark)
                }
                .tint(UCPColor.green)
                Toggle(isOn: $showPOIs) {
                    Label("Segnalazioni", systemImage: "mappin.and.ellipse")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(UCPColor.textDark)
                }
                .tint(UCPColor.green)
            }
        }
    }
}
