import SwiftUI

/// Palette ufficiale Unità Cinofila Partenopea
enum UCPColor {
    static let navy       = Color(red: 0.071, green: 0.161, blue: 0.290)   // sfondo principale
    static let navyLight  = Color(red: 0.110, green: 0.220, blue: 0.380)   // card scure / tab
    static let red        = Color(red: 0.827, green: 0.184, blue: 0.184)   // azioni primarie
    static let yellow     = Color(red: 0.980, green: 0.769, blue: 0.180)   // evidenziazioni
    static let green      = Color(red: 0.180, green: 0.650, blue: 0.320)   // stati attivi
    static let card       = Color.white
    static let cardIcon   = Color(red: 0.90, green: 0.93, blue: 0.97)      // chip icona su card
    static let textDark   = Color(red: 0.10, green: 0.14, blue: 0.20)
    static let textMuted  = Color(red: 0.42, green: 0.47, blue: 0.55)
}

enum UCPBrand {
    static let shortName = "Unità Cinofila Partenopea"
    static let fullName  = "Unità Cinofila Partenopea – Associazione Volontari di Protezione Civile"
    static let subtitle  = "Associazione Volontari di Protezione Civile"
    static let logoAsset = "LogoUCP"
}

enum UCPMetrics {
    static let cardRadius: CGFloat = 20
    static let buttonRadius: CGFloat = 16
    static let minTouchTarget: CGFloat = 44
}
