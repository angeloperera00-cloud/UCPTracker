import Foundation
import UIKit

/// Archiviazione locale di esportazioni e fotografie.
/// Tutti i file usano la protezione file di iOS (completeUntilFirstUserAuthentication).
final class FileStorageService {
    static let shared = FileStorageService()

    private let fileManager = FileManager.default

    var exportsDirectory: URL {
        directory(named: "Esportazioni")
    }

    var photosDirectory: URL {
        directory(named: "Fotografie")
    }

    private func directory(named name: String) -> URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent(name, isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true,
                                             attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        }
        return dir
    }

    // MARK: - Esportazioni

    @discardableResult
    func saveExport(data: Data, filename: String) throws -> URL {
        let url = exportsDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return url
        } catch {
            throw ExportError.fileWriteFailed
        }
    }

    func exportURL(filename: String) -> URL? {
        let url = exportsDirectory.appendingPathComponent(filename)
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    func deleteExport(filename: String) {
        let url = exportsDirectory.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }

    func renameExport(from oldName: String, to newName: String) throws -> URL {
        let oldURL = exportsDirectory.appendingPathComponent(oldName)
        let newURL = exportsDirectory.appendingPathComponent(newName)
        guard fileManager.fileExists(atPath: oldURL.path) else { throw ExportError.fileNotFound }
        try fileManager.moveItem(at: oldURL, to: newURL)
        return newURL
    }

    func fileSize(filename: String) -> Int64 {
        let url = exportsDirectory.appendingPathComponent(filename)
        let attributes = try? fileManager.attributesOfItem(atPath: url.path)
        return (attributes?[.size] as? Int64) ?? 0
    }

    // MARK: - Fotografie

    /// Salva un JPEG e restituisce il nome file generato.
    func savePhoto(_ data: Data) -> String? {
        let filename = "foto_\(UUID().uuidString.prefix(8)).jpg"
        let url = photosDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return filename
        } catch {
            return nil
        }
    }

    func readPhoto(filename: String) -> Data? {
        let url = photosDirectory.appendingPathComponent(filename)
        return try? Data(contentsOf: url)
    }

    func photoImage(filename: String) -> UIImage? {
        guard let data = readPhoto(filename: filename) else { return nil }
        return UIImage(data: data)
    }

    func deletePhoto(filename: String) {
        let url = photosDirectory.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }
}
