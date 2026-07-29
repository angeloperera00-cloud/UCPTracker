import Foundation
import UIKit

/// Generatore di file KMZ: archivio ZIP con KML, logo, icone e fotografie.
struct KMZExporter {
    let fileStorage: FileStorageService

    func generate(for operation: SearchOperation) throws -> Data {
        var archive = ZipArchive()
        var options = KMLExporter.Options()

        // Logo dell'organizzazione
        if let logo = UIImage(named: UCPBrand.logoAsset),
           let logoData = logo.jpegData(compressionQuality: 0.85) {
            archive.addFile(path: "files/logo_ucp.jpg", data: logoData)
            options.logoPath = "files/logo_ucp.jpg"
        }

        // Fotografie delle segnalazioni (percorsi relativi)
        for poi in operation.pointsOfInterest {
            var relativePaths: [String] = []
            for filename in poi.photoFilenames {
                if let data = fileStorage.readPhoto(filename: filename) {
                    let path = "files/\(filename)"
                    archive.addFile(path: path, data: data)
                    relativePaths.append(path)
                }
            }
            if !relativePaths.isEmpty {
                options.photoPaths[poi.id] = relativePaths
            }
        }

        // Fotografie generali dell'operazione
        for photo in operation.photos {
            if let data = fileStorage.readPhoto(filename: photo.filename) {
                archive.addFile(path: "files/\(photo.filename)", data: data)
            }
        }

        let kml = try KMLExporter().generate(for: operation, options: options)
        guard let kmlData = kml.data(using: .utf8) else { throw ExportError.kmlGenerationFailed }
        archive.addFile(path: "doc.kml", data: kmlData)

        return archive.build()
    }
}
