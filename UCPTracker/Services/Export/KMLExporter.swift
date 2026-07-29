import Foundation

enum ExportError: LocalizedError {
    case noTrackingPoints
    case fileWriteFailed
    case kmlGenerationFailed
    case fileNotFound

    var errorDescription: String? {
        switch self {
        case .noTrackingPoints:    return "L'operazione non contiene punti GPS da esportare"
        case .fileWriteFailed:     return "Impossibile salvare il file"
        case .kmlGenerationFailed: return "Impossibile generare il file KML"
        case .fileNotFound:        return "Il file non è stato trovato"
        }
    }
}

/// Generatore di file KML 2.2 per Google Earth.
struct KMLExporter {

    struct Options {
        /// Percorsi relativi alle immagini quando il KML è dentro un KMZ.
        var logoPath: String? = nil
        var photoPaths: [UUID: [String]] = [:]   // POI id -> percorsi relativi
        var includeGxTrack: Bool = true
    }

    func generate(for operation: SearchOperation, options: Options = Options()) throws -> String {
        guard !operation.trackingPoints.isEmpty else { throw ExportError.noTrackingPoints }

        let points = operation.trackingPoints
        var kml = ""
        kml += "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        kml += "<kml xmlns=\"http://www.opengis.net/kml/2.2\" xmlns:gx=\"http://www.google.com/kml/ext/2.2\">\n"
        kml += "<Document>\n"
        kml += "<name>\(esc(operation.name.isEmpty ? "Operazione di ricerca" : operation.name))</name>\n"
        kml += "<description><![CDATA[\(documentDescription(for: operation, logoPath: options.logoPath))]]></description>\n"

        kml += styles()

        // Percorso
        kml += "<Placemark>\n"
        kml += "<name>Percorso di ricerca</name>\n"
        kml += "<styleUrl>#routeStyle</styleUrl>\n"
        kml += "<LineString>\n<tessellate>1</tessellate>\n<altitudeMode>clampToGround</altitudeMode>\n<coordinates>\n"
        for p in points {
            kml += "\(coord(p.longitude, p.latitude, p.altitude))\n"
        }
        kml += "</coordinates>\n</LineString>\n</Placemark>\n"

        // Traccia con timestamp (riproduzione temporale)
        if options.includeGxTrack {
            kml += "<Placemark>\n<name>Traccia temporale</name>\n<styleUrl>#routeStyle</styleUrl>\n<gx:Track>\n"
            for p in points {
                kml += "<when>\(UCPFormatters.isoTimestamp(p.timestamp))</when>\n"
            }
            for p in points {
                kml += "<gx:coord>\(p.longitude) \(p.latitude) \(p.altitude)</gx:coord>\n"
            }
            kml += "</gx:Track>\n</Placemark>\n"
        }

        // Partenza e arrivo
        if let first = points.first {
            kml += placemark(name: "Partenza",
                             description: "Inizio: \(UCPFormatters.dateTime(operation.startDate))",
                             style: "#startStyle",
                             lon: first.longitude, lat: first.latitude, alt: first.altitude,
                             timestamp: first.timestamp)
        }
        if let last = points.last {
            let endText = operation.endDate.map { "Fine: \(UCPFormatters.dateTime($0))" } ?? ""
            kml += placemark(name: "Arrivo",
                             description: endText,
                             style: "#endStyle",
                             lon: last.longitude, lat: last.latitude, alt: last.altitude,
                             timestamp: last.timestamp)
        }

        // Area di ricerca
        if let area = operation.searchArea, area.vertices.count >= 3 {
            kml += "<Placemark>\n<name>\(esc(area.name.isEmpty ? "Area di ricerca" : area.name))</name>\n"
            kml += "<styleUrl>#areaStyle</styleUrl>\n"
            kml += "<Polygon>\n<tessellate>1</tessellate>\n<outerBoundaryIs>\n<LinearRing>\n<coordinates>\n"
            for v in area.vertices {
                kml += "\(coord(v.longitude, v.latitude, 0))\n"
            }
            if let firstVertex = area.vertices.first {
                kml += "\(coord(firstVertex.longitude, firstVertex.latitude, 0))\n"
            }
            kml += "</coordinates>\n</LinearRing>\n</outerBoundaryIs>\n</Polygon>\n</Placemark>\n"
        }

        // Punti di interesse
        if !operation.pointsOfInterest.isEmpty {
            kml += "<Folder>\n<name>Segnalazioni</name>\n"
            for poi in operation.pointsOfInterest {
                var body = "<b>\(esc(poi.category.labelIT))</b><br/>"
                if !poi.descriptionText.isEmpty { body += "\(esc(poi.descriptionText))<br/>" }
                if !poi.writtenNote.isEmpty { body += "Nota: \(esc(poi.writtenNote))<br/>" }
                body += "Priorità: \(poi.priority.labelIT)<br/>"
                if !poi.operatorName.isEmpty { body += "Operatore: \(esc(poi.operatorName))<br/>" }
                body += "Data: \(UCPFormatters.dateTime(poi.timestamp))"
                if let photos = options.photoPaths[poi.id] {
                    for path in photos {
                        body += "<br/><img src=\"\(path)\" width=\"320\"/>"
                    }
                }
                kml += "<Placemark>\n<name>\(esc(poi.title.isEmpty ? poi.category.labelIT : poi.title))</name>\n"
                kml += "<description><![CDATA[\(body)]]></description>\n"
                kml += "<styleUrl>#poi_\(poi.category.rawValue)</styleUrl>\n"
                kml += "<TimeStamp><when>\(UCPFormatters.isoTimestamp(poi.timestamp))</when></TimeStamp>\n"
                kml += "<Point><coordinates>\(coord(poi.longitude, poi.latitude, 0))</coordinates></Point>\n"
                kml += "</Placemark>\n"
            }
            kml += "</Folder>\n"
        }

        kml += "</Document>\n</kml>\n"
        return kml
    }

    // MARK: - Helpers

    /// Ordine coordinate KML: longitudine,latitudine,altitudine
    private func coord(_ lon: Double, _ lat: Double, _ alt: Double) -> String {
        String(format: "%.6f,%.6f,%.1f", lon, lat, alt)
    }

    private func documentDescription(for op: SearchOperation, logoPath: String?) -> String {
        var d = ""
        if let logoPath { d += "<img src=\"\(logoPath)\" width=\"120\"/><br/>" }
        d += "<b>\(UCPBrand.fullName)</b><br/>"
        if !op.interventionCode.isEmpty { d += "Codice intervento: \(esc(op.interventionCode))<br/>" }
        if !op.handlerName.isEmpty { d += "Conduttore: \(esc(op.handlerName))<br/>" }
        if !op.dogName.isEmpty { d += "Cane: \(esc(op.dogName))<br/>" }
        if !op.teamName.isEmpty { d += "Squadra: \(esc(op.teamName))<br/>" }
        d += "Inizio: \(UCPFormatters.dateTime(op.startDate))<br/>"
        if let end = op.endDate { d += "Fine: \(UCPFormatters.dateTime(end))<br/>" }
        d += "Distanza totale: \(UCPFormatters.distance(op.totalDistance))<br/>"
        if !op.notes.isEmpty { d += "Note: \(esc(op.notes))<br/>" }
        return d
    }

    private func placemark(name: String, description: String, style: String,
                           lon: Double, lat: Double, alt: Double, timestamp: Date?) -> String {
        var s = "<Placemark>\n<name>\(esc(name))</name>\n"
        if !description.isEmpty { s += "<description><![CDATA[\(description)]]></description>\n" }
        s += "<styleUrl>\(style)</styleUrl>\n"
        if let timestamp {
            s += "<TimeStamp><when>\(UCPFormatters.isoTimestamp(timestamp))</when></TimeStamp>\n"
        }
        s += "<Point><coordinates>\(coord(lon, lat, alt))</coordinates></Point>\n</Placemark>\n"
        return s
    }

    private func styles() -> String {
        var s = ""
        // Percorso blu
        s += "<Style id=\"routeStyle\"><LineStyle><color>ffd37a1f</color><width>4</width></LineStyle></Style>\n"
        // Area gialla tratteggiata (il tratteggio non è supportato in KML: linea gialla + riempimento leggero)
        s += "<Style id=\"areaStyle\"><LineStyle><color>ff2ec4fa</color><width>3</width></LineStyle>"
        s += "<PolyStyle><color>332ec4fa</color></PolyStyle></Style>\n"
        // Partenza verde
        s += "<Style id=\"startStyle\"><IconStyle><color>ff32a52e</color>"
        s += "<Icon><href>http://maps.google.com/mapfiles/kml/paddle/grn-circle.png</href></Icon></IconStyle></Style>\n"
        // Arrivo bandiera a scacchi
        s += "<Style id=\"endStyle\"><IconStyle>"
        s += "<Icon><href>http://maps.google.com/mapfiles/kml/shapes/flag.png</href></Icon></IconStyle></Style>\n"
        // Stili per categoria
        for category in POICategory.allCases {
            s += "<Style id=\"poi_\(category.rawValue)\"><IconStyle><color>\(category.kmlColor)</color>"
            s += "<Icon><href>http://maps.google.com/mapfiles/kml/paddle/wht-blank.png</href></Icon></IconStyle></Style>\n"
        }
        return s
    }

    private func esc(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
