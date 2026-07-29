import SwiftUI
import MapKit

/// Selezione dell'area di ricerca: disegno manuale del poligono sulla mappa.
struct SearchAreaEditorView: View {
    @Binding var area: SearchArea?
    @Environment(\.dismiss) private var dismiss

    @State private var vertices: [Coordinate] = []
    @State private var name = ""
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var searchText = ""
    @State private var mapStyleIndex = 0

    private let mapStyles: [MapStyle] = [.standard, .hybrid, .imagery]

    private var draftArea: SearchArea { SearchArea(name: name, vertices: vertices) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                MapReader { proxy in
                    Map(position: $position) {
                        UserAnnotation()
                        if vertices.count >= 3 {
                            MapPolygon(coordinates: vertices.map(\.clCoordinate))
                                .foregroundStyle(UCPColor.yellow.opacity(0.15))
                        }
                        if vertices.count >= 2 {
                            MapPolyline(coordinates: closedRing)
                                .stroke(UCPColor.yellow, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                        }
                        ForEach(vertices) { vertex in
                            Annotation("", coordinate: vertex.clCoordinate) {
                                Circle()
                                    .fill(UCPColor.yellow)
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                            }
                        }
                    }
                    .mapStyle(mapStyles[mapStyleIndex])
                    .onTapGesture { screenPoint in
                        if let coordinate = proxy.convert(screenPoint, from: .local) {
                            vertices.append(Coordinate(coordinate))
                        }
                    }
                }

                infoBar

                HStack(spacing: 10) {
                    UCPSecondaryButton(title: "Annulla ultimo", systemImage: "arrow.uturn.backward") {
                        if !vertices.isEmpty { vertices.removeLast() }
                    }
                    UCPSecondaryButton(title: "Cancella", systemImage: "trash") {
                        vertices.removeAll()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                UCPPrimaryButton(title: "Salva area", systemImage: "checkmark") {
                    area = vertices.count >= 3 ? draftArea : nil
                    dismiss()
                }
                .padding(16)
                .disabled(vertices.count < 3)
                .opacity(vertices.count < 3 ? 0.5 : 1)
            }
            .ucpBackground()
            .navigationTitle("Area di ricerca")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Chiudi") { dismiss() }
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mapStyleIndex = (mapStyleIndex + 1) % mapStyles.count
                    } label: {
                        Image(systemName: "square.3.layers.3d")
                            .foregroundStyle(.white)
                    }
                    .accessibilityLabel("Cambia tipo di mappa")
                }
            }
            .onAppear {
                if let existing = area {
                    vertices = existing.vertices
                    name = existing.name
                    if vertices.count >= 3 {
                        position = .region(MKCoordinateRegion(center: existing.center,
                                                              span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)))
                    }
                }
            }
        }
    }

    private var closedRing: [CLLocationCoordinate2D] {
        var ring = vertices.map(\.clCoordinate)
        if let first = ring.first { ring.append(first) }
        return ring
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.white.opacity(0.7))
            TextField("Cerca un luogo", text: $searchText)
                .foregroundStyle(.white)
                .submitLabel(.search)
                .onSubmit { searchPlace() }
        }
        .padding(12)
        .background(UCPColor.navyLight)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var infoBar: some View {
        HStack {
            Label("Tocca la mappa per aggiungere i vertici", systemImage: "hand.tap.fill")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
            Spacer()
            if vertices.count >= 3 {
                Text(areaText)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(UCPColor.yellow)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var areaText: String {
        let sqm = draftArea.areaSquareMeters
        if sqm >= 100_000 {
            return String(format: "%.2f km²", sqm / 1_000_000).replacingOccurrences(of: ".", with: ",")
        }
        return "\(Int(sqm)) m²"
    }

    private func searchPlace() {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        MKLocalSearch(request: request).start { response, _ in
            guard let item = response?.mapItems.first else { return }
            let coordinate = item.placemark.coordinate
            position = .region(MKCoordinateRegion(center: coordinate,
                                                  span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)))
        }
    }
}
