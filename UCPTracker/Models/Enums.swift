import Foundation
import SwiftUI

// MARK: - Stato operazione
enum OperationStatus: String, Codable, CaseIterable, Identifiable {
    case planned
    case active
    case paused
    case completed
    case cancelled

    var id: String { rawValue }

    var labelIT: String {
        switch self {
        case .planned:   return "Pianificata"
        case .active:    return "In corso"
        case .paused:    return "In pausa"
        case .completed: return "Completata"
        case .cancelled: return "Annullata"
        }
    }

    var color: Color {
        switch self {
        case .planned:   return UCPColor.yellow
        case .active:    return UCPColor.green
        case .paused:    return .orange
        case .completed: return UCPColor.navyLight
        case .cancelled: return .gray
        }
    }
}

// MARK: - Categoria punto di interesse
enum POICategory: String, Codable, CaseIterable, Identifiable {
    case indizio
    case oggettoTrovato
    case impronta
    case ultimaPosizione
    case segnalazioneCane
    case zonaPericolosa
    case personaTrovata
    case areaDaRicontrollare
    case altro

    var id: String { rawValue }

    var labelIT: String {
        switch self {
        case .indizio:              return "Indizio"
        case .oggettoTrovato:       return "Oggetto trovato"
        case .impronta:             return "Impronta"
        case .ultimaPosizione:      return "Ultima posizione conosciuta"
        case .segnalazioneCane:     return "Segnalazione del cane"
        case .zonaPericolosa:       return "Zona pericolosa"
        case .personaTrovata:       return "Persona trovata"
        case .areaDaRicontrollare:  return "Area da ricontrollare"
        case .altro:                return "Altro"
        }
    }

    var systemImage: String {
        switch self {
        case .indizio:              return "magnifyingglass"
        case .oggettoTrovato:       return "bag.fill"
        case .impronta:             return "pawprint.fill"
        case .ultimaPosizione:      return "figure.walk"
        case .segnalazioneCane:     return "dog.fill"
        case .zonaPericolosa:       return "exclamationmark.triangle.fill"
        case .personaTrovata:       return "person.fill.checkmark"
        case .areaDaRicontrollare:  return "arrow.triangle.2.circlepath"
        case .altro:                return "mappin"
        }
    }

    var color: Color {
        switch self {
        case .personaTrovata:       return UCPColor.green
        case .zonaPericolosa:       return .orange
        case .segnalazioneCane:     return .purple
        case .ultimaPosizione:      return UCPColor.red
        case .indizio, .oggettoTrovato, .impronta: return UCPColor.red
        case .areaDaRicontrollare:  return UCPColor.yellow
        case .altro:                return UCPColor.navyLight
        }
    }

    /// Colore KML in formato aabbggrr
    var kmlColor: String {
        switch self {
        case .personaTrovata:      return "ff32a52e"
        case .zonaPericolosa:      return "ff00a5ff"
        case .segnalazioneCane:    return "ff800080"
        case .areaDaRicontrollare: return "ff2ec4fa"
        default:                   return "ff2222d3"
        }
    }
}

// MARK: - Priorità segnalazione
enum POIPriority: String, Codable, CaseIterable, Identifiable {
    case bassa, media, alta

    var id: String { rawValue }
    var labelIT: String {
        switch self {
        case .bassa: return "Bassa"
        case .media: return "Media"
        case .alta:  return "Alta"
        }
    }
}

// MARK: - Specializzazione del cane
enum DogSpecialization: String, Codable, CaseIterable, Identifiable {
    case superficie
    case macerie
    case mantrailing
    case dispersi

    var id: String { rawValue }
    var labelIT: String {
        switch self {
        case .superficie:  return "Ricerca in superficie"
        case .macerie:     return "Ricerca su macerie"
        case .mantrailing: return "Mantrailing"
        case .dispersi:    return "Ricerca persone disperse"
        }
    }
}

// MARK: - Formato di esportazione
enum ExportFormat: String, Codable, CaseIterable, Identifiable {
    case kml, kmz, gpx

    var id: String { rawValue }
    var fileExtension: String { rawValue }
    var labelIT: String { rawValue.uppercased() }
}

// MARK: - Tipo di ricerca
enum SearchType: String, Codable, CaseIterable, Identifiable {
    case superficie, macerie, mantrailing, altro

    var id: String { rawValue }
    var labelIT: String {
        switch self {
        case .superficie:  return "Ricerca in superficie"
        case .macerie:     return "Ricerca su macerie"
        case .mantrailing: return "Mantrailing"
        case .altro:       return "Altro"
        }
    }
}
