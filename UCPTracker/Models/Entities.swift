import Foundation
import SwiftData

// MARK: - Operatore
@Model
final class OperatorProfile {
    @Attribute(.unique) var id: UUID
    var firstName: String
    var lastName: String
    var operatorCode: String
    var phone: String
    var email: String
    var role: String
    var photoFilename: String?
    var assignedTeamID: UUID?
    var assignedDogID: UUID?
    var isActive: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         firstName: String = "",
         lastName: String = "",
         operatorCode: String = "",
         phone: String = "",
         email: String = "",
         role: String = "Conduttore",
         photoFilename: String? = nil,
         assignedTeamID: UUID? = nil,
         assignedDogID: UUID? = nil,
         isActive: Bool = false,
         createdAt: Date = Date()) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.operatorCode = operatorCode
        self.phone = phone
        self.email = email
        self.role = role
        self.photoFilename = photoFilename
        self.assignedTeamID = assignedTeamID
        self.assignedDogID = assignedDogID
        self.isActive = isActive
        self.createdAt = createdAt
    }

    var fullName: String {
        [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }
}

// MARK: - Cane
@Model
final class DogProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var breed: String
    var birthDate: Date?
    var identificationNumber: String
    var microchip: String
    var specializationRaw: String
    var photoFilename: String?
    var handlerID: UUID?
    var notes: String
    var isActive: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         name: String = "",
         breed: String = "",
         birthDate: Date? = nil,
         identificationNumber: String = "",
         microchip: String = "",
         specialization: DogSpecialization = .superficie,
         photoFilename: String? = nil,
         handlerID: UUID? = nil,
         notes: String = "",
         isActive: Bool = false,
         createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.breed = breed
        self.birthDate = birthDate
        self.identificationNumber = identificationNumber
        self.microchip = microchip
        self.specializationRaw = specialization.rawValue
        self.photoFilename = photoFilename
        self.handlerID = handlerID
        self.notes = notes
        self.isActive = isActive
        self.createdAt = createdAt
    }

    var specialization: DogSpecialization {
        get { DogSpecialization(rawValue: specializationRaw) ?? .superficie }
        set { specializationRaw = newValue.rawValue }
    }
}

// MARK: - Squadra
@Model
final class RescueTeam {
    @Attribute(.unique) var id: UUID
    var name: String
    var code: String
    var handlerID: UUID?
    var dogID: UUID?
    var members: [String]
    var vehicle: String
    var radioNumber: String
    var notes: String
    var isActive: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         name: String = "",
         code: String = "",
         handlerID: UUID? = nil,
         dogID: UUID? = nil,
         members: [String] = [],
         vehicle: String = "",
         radioNumber: String = "",
         notes: String = "",
         isActive: Bool = false,
         createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.code = code
        self.handlerID = handlerID
        self.dogID = dogID
        self.members = members
        self.vehicle = vehicle
        self.radioNumber = radioNumber
        self.notes = notes
        self.isActive = isActive
        self.createdAt = createdAt
    }
}

// MARK: - Operazione di ricerca
@Model
final class SearchOperation {
    @Attribute(.unique) var id: UUID
    var name: String
    var interventionCode: String
    var operatorID: UUID?
    var dogID: UUID?
    var teamID: UUID?
    var handlerName: String
    var dogName: String
    var teamName: String
    var startDate: Date
    var endDate: Date?
    var statusRaw: String
    var trackingPoints: [TrackingPoint]
    var pointsOfInterest: [PointOfInterest]
    var searchArea: SearchArea?
    var notes: String
    var totalDistance: Double
    var photos: [OperationPhoto]
    var searchTypeRaw: String
    var locality: String
    var missingPerson: String
    var controlRoomNumber: String
    var isDemo: Bool
    var exportedFormats: [String]

    init(id: UUID = UUID(),
         name: String = "",
         interventionCode: String = "",
         operatorID: UUID? = nil,
         dogID: UUID? = nil,
         teamID: UUID? = nil,
         handlerName: String = "",
         dogName: String = "",
         teamName: String = "",
         startDate: Date = Date(),
         endDate: Date? = nil,
         status: OperationStatus = .planned,
         trackingPoints: [TrackingPoint] = [],
         pointsOfInterest: [PointOfInterest] = [],
         searchArea: SearchArea? = nil,
         notes: String = "",
         totalDistance: Double = 0,
         photos: [OperationPhoto] = [],
         searchType: SearchType = .superficie,
         locality: String = "",
         missingPerson: String = "",
         controlRoomNumber: String = "",
         isDemo: Bool = false,
         exportedFormats: [String] = []) {
        self.id = id
        self.name = name
        self.interventionCode = interventionCode
        self.operatorID = operatorID
        self.dogID = dogID
        self.teamID = teamID
        self.handlerName = handlerName
        self.dogName = dogName
        self.teamName = teamName
        self.startDate = startDate
        self.endDate = endDate
        self.statusRaw = status.rawValue
        self.trackingPoints = trackingPoints
        self.pointsOfInterest = pointsOfInterest
        self.searchArea = searchArea
        self.notes = notes
        self.totalDistance = totalDistance
        self.photos = photos
        self.searchTypeRaw = searchType.rawValue
        self.locality = locality
        self.missingPerson = missingPerson
        self.controlRoomNumber = controlRoomNumber
        self.isDemo = isDemo
        self.exportedFormats = exportedFormats
    }

    var status: OperationStatus {
        get { OperationStatus(rawValue: statusRaw) ?? .planned }
        set { statusRaw = newValue.rawValue }
    }

    var searchType: SearchType {
        get { SearchType(rawValue: searchTypeRaw) ?? .superficie }
        set { searchTypeRaw = newValue.rawValue }
    }

    var duration: TimeInterval {
        guard let end = endDate else { return Date().timeIntervalSince(startDate) }
        return end.timeIntervalSince(startDate)
    }

    var totalNotesCount: Int {
        var count = notes.isEmpty ? 0 : 1
        count += pointsOfInterest.filter { !$0.writtenNote.isEmpty }.count
        return count
    }

    var totalPhotosCount: Int {
        photos.count + pointsOfInterest.reduce(0) { $0 + $1.photoFilenames.count }
    }

    var averageAccuracy: Double {
        guard !trackingPoints.isEmpty else { return 0 }
        return trackingPoints.map(\.horizontalAccuracy).reduce(0, +) / Double(trackingPoints.count)
    }
}

// MARK: - File esportato
@Model
final class ExportedFileRecord {
    @Attribute(.unique) var id: UUID
    var filename: String
    var formatRaw: String
    var operationID: UUID
    var operationName: String
    var createdAt: Date
    var fileSize: Int64
    var wasShared: Bool

    init(id: UUID = UUID(),
         filename: String,
         format: ExportFormat,
         operationID: UUID,
         operationName: String,
         createdAt: Date = Date(),
         fileSize: Int64 = 0,
         wasShared: Bool = false) {
        self.id = id
        self.filename = filename
        self.formatRaw = format.rawValue
        self.operationID = operationID
        self.operationName = operationName
        self.createdAt = createdAt
        self.fileSize = fileSize
        self.wasShared = wasShared
    }

    var format: ExportFormat {
        get { ExportFormat(rawValue: formatRaw) ?? .kml }
        set { formatRaw = newValue.rawValue }
    }
}
