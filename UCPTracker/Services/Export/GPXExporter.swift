import Foundation

/// Generatore di file GPX 1.1 per applicazioni GPS.
struct GPXExporter {

    func generate(for operation: SearchOperation) throws -> String {
        guard !operation.trackingPoints.isEmpty else { throw ExportError.noTrackingPoints }

        var gpx = ""
        gpx += "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        gpx += "<gpx version=\"1.1\" creator=\"\(esc(UCPBrand.shortName))\" "
        gpx += "xmlns=\"http://www.topografix.com/GPX/1/1\" "
        gpx += "xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" "
        gpx += "xsi:schemaLocation=\"http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd\">\n"

        // Metadati operazione
        gpx += "<metadata>\n"
        gpx += "<name>\(esc(operation.name.isEmpty ? "Operazione di ricerca" : operation.name))</name>\n"
        var desc = UCPBrand.fullName
        if !operation.interventionCode.isEmpty { desc += " – Codice: \(operation.interventionCode)" }
        if !operation.handlerName.isEmpty { desc += " – Conduttore: \(operation.handlerName)" }
        if !operation.dogName.isEmpty { desc += " – Cane: \(operation.dogName)" }
        if !operation.teamName.isEmpty { desc += " – Squadra: \(operation.teamName)" }
        gpx += "<desc>\(esc(desc))</desc>\n"
        gpx += "<time>\(UCPFormatters.isoTimestamp(operation.startDate))</time>\n"
        gpx += "</metadata>\n"

        // Waypoint per le segnalazioni
        for poi in operation.pointsOfInterest {
            gpx += "<wpt lat=\"\(fmt(poi.latitude))\" lon=\"\(fmt(poi.longitude))\">\n"
            gpx += "<time>\(UCPFormatters.isoTimestamp(poi.timestamp))</time>\n"
            gpx += "<name>\(esc(poi.title.isEmpty ? poi.category.labelIT : poi.title))</name>\n"
            var wdesc = poi.category.labelIT
            if !poi.descriptionText.isEmpty { wdesc += " – \(poi.descriptionText)" }
            if !poi.writtenNote.isEmpty { wdesc += " – Nota: \(poi.writtenNote)" }
            gpx += "<desc>\(esc(wdesc))</desc>\n"
            gpx += "</wpt>\n"
        }

        // Traccia
        gpx += "<trk>\n"
        gpx += "<name>\(esc(operation.name.isEmpty ? "Percorso" : operation.name))</name>\n"
        gpx += "<trkseg>\n"
        for p in operation.trackingPoints {
            gpx += "<trkpt lat=\"\(fmt(p.latitude))\" lon=\"\(fmt(p.longitude))\">\n"
            gpx += "<ele>\(String(format: "%.1f", p.altitude))</ele>\n"
            gpx += "<time>\(UCPFormatters.isoTimestamp(p.timestamp))</time>\n"
            gpx += "</trkpt>\n"
        }
        gpx += "</trkseg>\n</trk>\n</gpx>\n"
        return gpx
    }

    private func fmt(_ value: Double) -> String { String(format: "%.6f", value) }

    private func esc(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
