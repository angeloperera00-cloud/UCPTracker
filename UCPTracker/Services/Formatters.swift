import Foundation

/// Formattazione italiana di distanze, durate e date.
enum UCPFormatters {
    static let italianLocale = Locale(identifier: "it_IT")

    /// "250 m" sotto il chilometro, "5,68 km" sopra.
    static func distance(_ meters: Double) -> String {
        if meters < 1000 {
            return "\(Int(meters.rounded())) m"
        }
        let formatter = NumberFormatter()
        formatter.locale = italianLocale
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        let km = meters / 1000
        let value = formatter.string(from: NSNumber(value: km)) ?? String(format: "%.2f", km)
        return "\(value) km"
    }

    /// "01:23:45"
    static func durationClock(_ interval: TimeInterval) -> String {
        let total = Int(interval)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    /// "5 h 32 min"
    static func durationCompact(_ interval: TimeInterval) -> String {
        let total = Int(interval)
        let h = total / 3600
        let m = (total % 3600) / 60
        if h > 0 { return "\(h) h \(m) min" }
        return "\(m) min"
    }

    /// "12 mag 2025, 08:15"
    static func dateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = italianLocale
        formatter.dateFormat = "d MMM yyyy, HH:mm"
        return formatter.string(from: date)
    }

    /// "12 mag 2025"
    static func dateOnly(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = italianLocale
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }

    /// Timestamp ISO 8601 UTC per KML/GPX.
    static func isoTimestamp(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: date)
    }

    /// Nome file sicuro: "Operazione_Vesuvio_2026-07-29_1015"
    static func exportFilename(operationName: String, format: ExportFormat, date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HHmm"
        let safeName = operationName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "_")
            .components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-")).inverted)
            .joined()
        let base = safeName.isEmpty ? "Operazione" : safeName
        return "\(base)_\(formatter.string(from: date)).\(format.fileExtension)"
    }

    /// "1,2 MB"
    static func fileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
