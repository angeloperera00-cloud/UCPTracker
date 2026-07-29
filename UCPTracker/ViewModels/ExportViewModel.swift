import Foundation
import SwiftData
import Observation

/// Coordina la generazione e il salvataggio dei file di esportazione.
/// Va utilizzato dal main thread (le view lo creano e lo invocano direttamente).
@Observable
final class ExportViewModel {
    private let fileStorage = FileStorageService.shared

    var lastExportedURL: URL?
    var successMessage: String?
    var errorMessage: String?
    var isExporting = false

    func export(operation: SearchOperation, format: ExportFormat, context: ModelContext) {
        isExporting = true
        errorMessage = nil
        successMessage = nil
        defer { isExporting = false }
        do {
            let data: Data
            switch format {
            case .kml:
                let kml = try KMLExporter().generate(for: operation)
                guard let kmlData = kml.data(using: .utf8) else { throw ExportError.kmlGenerationFailed }
                data = kmlData
            case .kmz:
                data = try KMZExporter(fileStorage: fileStorage).generate(for: operation)
            case .gpx:
                let gpx = try GPXExporter().generate(for: operation)
                guard let gpxData = gpx.data(using: .utf8) else { throw ExportError.kmlGenerationFailed }
                data = gpxData
            }

            let filename = UCPFormatters.exportFilename(operationName: operation.name, format: format)
            let url = try fileStorage.saveExport(data: data, filename: filename)

            let record = ExportedFileRecord(filename: filename,
                                            format: format,
                                            operationID: operation.id,
                                            operationName: operation.name,
                                            fileSize: Int64(data.count))
            context.insert(record)
            if !operation.exportedFormats.contains(format.rawValue) {
                operation.exportedFormats.append(format.rawValue)
            }
            try? context.save()

            lastExportedURL = url
            successMessage = "File pronto per la condivisione"
        } catch let error as ExportError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = "Impossibile generare il file"
        }
    }

    /// Per "Apri in Google Earth": genera (o riusa) il KMZ e restituisce l'URL
    /// da presentare nella scheda di condivisione/apertura di iOS.
    func fileForGoogleEarth(operation: SearchOperation, context: ModelContext) -> URL? {
        export(operation: operation, format: .kmz, context: context)
        return lastExportedURL
    }
}
