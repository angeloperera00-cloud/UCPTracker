import SwiftUI
import SwiftData
import MapKit

/// Riepilogo di fine operazione: mappa, statistiche, esportazione e condivisione.
struct OperationSummaryView: View {
    let operation: SearchOperation

    @Environment(\.modelContext) private var context
    @State private var exportVM = ExportViewModel()
    @State private var mapPosition: MapCameraPosition = .automatic

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if operation.isDemo {
                    demoBanner
                }

                summaryMap
                    .frame(height: 260)
                    .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))

                detailsCard

                exportSection

                if let success = exportVM.successMessage {
                    successBanner(success)
                }
                if let error = exportVM.errorMessage {
                    errorBanner(error)
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Operazione completata")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
        }
        .onAppear { fitMap() }
    }

    // MARK: - Mappa

    private var summaryMap: some View {
        Map(position: $mapPosition) {
            if operation.trackingPoints.count >= 2 {
                MapPolyline(coordinates: operation.trackingPoints.map(\.coordinate))
                    .stroke(UCPColor.yellow, lineWidth: 4)
            }
            if let first = operation.trackingPoints.first {
                Annotation("Partenza", coordinate: first.coordinate) {
                    Image(systemName: "play.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white, UCPColor.green)
                }
            }
            if let last = operation.trackingPoints.last {
                Annotation("Arrivo", coordinate: last.coordinate) {
                    Image(systemName: "flag.checkered.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white, UCPColor.textDark)
                }
            }
            if let area = operation.searchArea, area.vertices.count >= 3 {
                MapPolygon(coordinates: area.vertices.map(\.clCoordinate))
                    .foregroundStyle(UCPColor.yellow.opacity(0.10))
                MapPolyline(coordinates: LiveTrackingView.closedRing(for: area))
                    .stroke(UCPColor.yellow, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            }
            ForEach(operation.pointsOfInterest) { poi in
                Annotation(poi.title.isEmpty ? poi.category.labelIT : poi.title,
                           coordinate: poi.coordinate) {
                    Image(systemName: poi.category.systemImage)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(poi.category.color)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                }
            }
        }
        .mapStyle(.hybrid)
        .accessibilityLabel("Mappa del percorso completato")
    }

    private func fitMap() {
        guard !operation.trackingPoints.isEmpty else { return }
        let lats = operation.trackingPoints.map(\.latitude)
        let lons = operation.trackingPoints.map(\.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(),
              let minLon = lons.min(), let maxLon = lons.max() else { return }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2,
                                            longitude: (minLon + maxLon) / 2)
        let span = MKCoordinateSpan(latitudeDelta: max((maxLat - minLat) * 1.4, 0.005),
                                    longitudeDelta: max((maxLon - minLon) * 1.4, 0.005))
        mapPosition = .region(MKCoordinateRegion(center: center, span: span))
    }

    // MARK: - Dettagli

    private var detailsCard: some View {
        UCPCard {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Conduttore")
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                        Text(operation.handlerName.isEmpty ? "—" : operation.handlerName)
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        if !operation.interventionCode.isEmpty {
                            Text("Codice: \(operation.interventionCode)")
                                .font(.subheadline)
                                .foregroundStyle(UCPColor.textMuted)
                        }
                    }
                    Spacer()
                    Divider()
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cane")
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                        Text(operation.dogName.isEmpty ? "—" : operation.dogName)
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        if !operation.teamName.isEmpty {
                            Text(operation.teamName)
                                .font(.subheadline)
                                .foregroundStyle(UCPColor.textMuted)
                        }
                    }
                    Spacer()
                }
                Divider()
                HStack(spacing: 12) {
                    UCPInfoRow(systemImage: "calendar",
                               title: "Inizio operazione",
                               value: UCPFormatters.dateTime(operation.startDate))
                    UCPInfoRow(systemImage: "flag.checkered",
                               title: "Fine operazione",
                               value: operation.endDate.map(UCPFormatters.dateTime) ?? "—")
                }
                Divider()
                HStack(spacing: 12) {
                    UCPInfoRow(systemImage: "point.topleft.down.to.point.bottomright.curvepath",
                               title: "Distanza totale",
                               value: UCPFormatters.distance(operation.totalDistance))
                    UCPInfoRow(systemImage: "clock",
                               title: "Durata",
                               value: UCPFormatters.durationCompact(operation.duration))
                }
                Divider()
                HStack(spacing: 12) {
                    UCPInfoRow(systemImage: "mappin.and.ellipse",
                               title: "Punti marcati",
                               value: "\(operation.pointsOfInterest.count)",
                               tint: UCPColor.red)
                    UCPInfoRow(systemImage: "photo.fill",
                               title: "Foto",
                               value: "\(operation.totalPhotosCount)")
                    UCPInfoRow(systemImage: "note.text",
                               title: "Note",
                               value: "\(operation.totalNotesCount)")
                }
                if !operation.notes.isEmpty {
                    Divider()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Note dell'operazione")
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                        Text(operation.notes)
                            .font(.body)
                            .foregroundStyle(UCPColor.textDark)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    // MARK: - Esportazione

    private var exportSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Esporta e condividi")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)

            exportRow(title: "Esporta in KML", systemImage: "doc.fill", badge: "KML") {
                exportVM.export(operation: operation, format: .kml, context: context)
            }
            exportRow(title: "Esporta in KMZ", systemImage: "doc.zipper", badge: "KMZ") {
                exportVM.export(operation: operation, format: .kmz, context: context)
            }
            exportRow(title: "Esporta in GPX", systemImage: "doc.fill", badge: "GPX") {
                exportVM.export(operation: operation, format: .gpx, context: context)
            }
            exportRow(title: "Apri in Google Earth", systemImage: "globe.europe.africa.fill", badge: nil) {
                _ = exportVM.fileForGoogleEarth(operation: operation, context: context)
            }

            if let url = exportVM.lastExportedURL {
                ShareLink(item: url) {
                    HStack(spacing: 12) {
                        UCPIconChip(systemImage: "square.and.arrow.up")
                        Text("Condividi file")
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(UCPColor.textMuted)
                    }
                    .padding(14)
                    .background(UCPColor.card)
                    .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
                }
            }
        }
    }

    private func exportRow(title: String, systemImage: String, badge: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(UCPColor.navy)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    UCPIconChip(systemImage: systemImage)
                }
                Text(title)
                    .font(.headline)
                    .foregroundStyle(UCPColor.textDark)
                Spacer()
                if exportVM.isExporting {
                    ProgressView()
                } else {
                    Image(systemName: "chevron.right")
                        .foregroundStyle(UCPColor.textMuted)
                }
            }
            .padding(14)
            .background(UCPColor.card)
            .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
        }
        .disabled(exportVM.isExporting)
    }

    private func successBanner(_ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
            Text(text)
                .font(.headline)
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(UCPColor.green)
        .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
    }

    private func errorBanner(_ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(text)
                .font(.headline)
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(UCPColor.red)
        .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
    }

    private var demoBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "play.rectangle.fill")
            Text("Modalità dimostrativa – dati simulati")
                .font(.subheadline.weight(.bold))
            Spacer()
        }
        .foregroundStyle(UCPColor.textDark)
        .padding(12)
        .background(UCPColor.yellow)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
