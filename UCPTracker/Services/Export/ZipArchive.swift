import Foundation

/// Scrittore ZIP minimale (metodo "stored", senza compressione).
/// Sufficiente per i file KMZ, che sono archivi ZIP standard.
struct ZipArchive {
    struct Entry {
        let path: String
        let data: Data
    }

    private var entries: [Entry] = []

    mutating func addFile(path: String, data: Data) {
        entries.append(Entry(path: path, data: data))
    }

    func build() -> Data {
        var output = Data()
        var centralDirectory = Data()
        var entryCount: UInt16 = 0

        for entry in entries {
            let nameData = Data(entry.path.utf8)
            let crc = ZipArchive.crc32(entry.data)
            let size = UInt32(entry.data.count)
            let offset = UInt32(output.count)
            let (dosTime, dosDate) = ZipArchive.dosDateTime(Date())

            // Local file header
            output.appendUInt32(0x04034b50)
            output.appendUInt16(20)          // versione minima
            output.appendUInt16(0)           // flags
            output.appendUInt16(0)           // metodo: stored
            output.appendUInt16(dosTime)
            output.appendUInt16(dosDate)
            output.appendUInt32(crc)
            output.appendUInt32(size)        // dimensione compressa
            output.appendUInt32(size)        // dimensione originale
            output.appendUInt16(UInt16(nameData.count))
            output.appendUInt16(0)           // extra
            output.append(nameData)
            output.append(entry.data)

            // Central directory record
            centralDirectory.appendUInt32(0x02014b50)
            centralDirectory.appendUInt16(20)   // versione creata da
            centralDirectory.appendUInt16(20)   // versione minima
            centralDirectory.appendUInt16(0)    // flags
            centralDirectory.appendUInt16(0)    // metodo
            centralDirectory.appendUInt16(dosTime)
            centralDirectory.appendUInt16(dosDate)
            centralDirectory.appendUInt32(crc)
            centralDirectory.appendUInt32(size)
            centralDirectory.appendUInt32(size)
            centralDirectory.appendUInt16(UInt16(nameData.count))
            centralDirectory.appendUInt16(0)    // extra
            centralDirectory.appendUInt16(0)    // commento
            centralDirectory.appendUInt16(0)    // disco
            centralDirectory.appendUInt16(0)    // attributi interni
            centralDirectory.appendUInt32(0)    // attributi esterni
            centralDirectory.appendUInt32(offset)
            centralDirectory.append(nameData)

            entryCount += 1
        }

        let cdOffset = UInt32(output.count)
        let cdSize = UInt32(centralDirectory.count)
        output.append(centralDirectory)

        // End of central directory
        output.appendUInt32(0x06054b50)
        output.appendUInt16(0)
        output.appendUInt16(0)
        output.appendUInt16(entryCount)
        output.appendUInt16(entryCount)
        output.appendUInt32(cdSize)
        output.appendUInt32(cdOffset)
        output.appendUInt16(0)

        return output
    }

    // MARK: - CRC32
    private static let crcTable: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1) == 1 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            let index = Int((crc ^ UInt32(byte)) & 0xFF)
            crc = crcTable[index] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }

    private static func dosDateTime(_ date: Date) -> (time: UInt16, date: UInt16) {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone.current
            let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)

            let year: Int = max(1980, c.year ?? 1980)
            let month: Int = c.month ?? 1
            let day: Int = c.day ?? 1
            let hour: Int = c.hour ?? 0
            let minute: Int = c.minute ?? 0
            let second: Int = c.second ?? 0

            let yearPart: Int = (year - 1980) << 9
            let monthPart: Int = month << 5
            let dosDateValue: Int = yearPart | monthPart | day

            let hourPart: Int = hour << 11
            let minutePart: Int = minute << 5
            let secondPart: Int = second / 2
            let dosTimeValue: Int = hourPart | minutePart | secondPart

            let dosDate = UInt16(dosDateValue)
            let dosTime = UInt16(dosTimeValue)
            return (dosTime, dosDate)
        }
}

private extension Data {
    mutating func appendUInt16(_ value: UInt16) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }
    mutating func appendUInt32(_ value: UInt32) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }
}
