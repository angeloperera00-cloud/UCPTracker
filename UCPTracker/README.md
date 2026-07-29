# UCP Tracker — Unità Cinofila Partenopea

App iPhone per il tracciamento GPS delle operazioni di ricerca persone con unità cinofile.
Tutta l'interfaccia è in italiano. Funzionamento completamente offline. Esportazione KML / KMZ / GPX.

## Requisiti

- Xcode 15 o successivo
- iOS 17.0+ (SwiftData, MapKit SwiftUI, @Observable)
- Modalità linguaggio Swift 5 (predefinita nei nuovi progetti Xcode); con Swift 6 strict concurrency alcune inizializzazioni @State di view model vanno annotate
- Nessuna dipendenza di terze parti (il KMZ usa uno ZIP writer interno)

## Setup del progetto in Xcode

1. **Nuovo progetto**: Xcode → File → New → Project → iOS App
   - Product Name: `UCPTracker`
   - Interface: SwiftUI · Language: Swift · Storage: None (il ModelContainer è creato in codice)
   - Deployment target: **iOS 17.0**
2. Elimina `ContentView.swift` e il file `*App.swift` generati da Xcode.
3. Trascina le cartelle `App`, `Theme`, `Models`, `Services`, `ViewModels`, `Views` dentro il progetto
   (spunta "Copy items if needed" e il target UCPTracker).
4. **Logo**: apri `Assets.xcassets` → New Image Set → nome esatto `LogoUCP` → trascina
   `Resources/LogoUCP.jpg` nello slot 1x (o Universal/All). Il nome deve corrispondere a
   `UCPBrand.logoAsset`.
5. **Test**: aggiungi un Unit Testing Bundle (target `UCPTrackerTests`) e trascina
   `Tests/UCPTrackerTests.swift` in quel target.

## Capabilities e Info.plist

Target UCPTracker → Signing & Capabilities:

- **Background Modes** → spunta **Location updates**

Target UCPTracker → Info (chiavi obbligatorie):

| Chiave | Valore suggerito |
|---|---|
| `NSLocationWhenInUseUsageDescription` | La posizione viene utilizzata per registrare il percorso durante le operazioni di ricerca. |
| `NSLocationAlwaysAndWhenInUseUsageDescription` | La posizione viene utilizzata per registrare il percorso durante le operazioni di ricerca, anche quando lo schermo è bloccato. |
| `NSCameraUsageDescription` | La fotocamera viene utilizzata per fotografare indizi e punti di interesse. |
| `NSPhotoLibraryUsageDescription` | La libreria fotografica viene utilizzata per allegare fotografie alle segnalazioni. |

## Architettura

- **MVVM + servizi**: `TrackingSession` (view model condiviso, @Observable) coordina
  `LocationTrackingService` (CLLocationManager), salva su SwiftData e gestisce il recupero
  delle operazioni interrotte (chiave UserDefaults `ucp.activeOperationID`).
- **SwiftData**: entità `OperatorProfile`, `DogProfile`, `RescueTeam`, `SearchOperation`,
  `ExportedFileRecord`. I punti GPS e le segnalazioni sono array Codable dentro `SearchOperation`.
- **Filtro GPS** (`GPSFilter`, testato): scarta precisione negativa, precisione oltre la soglia
  configurabile (predefinita 30 m, regolabile in Impostazioni GPS), letture più vecchie di 15 s,
  coordinate non valide, salti oltre 12 m/s.
- **Salvataggio continuo**: flush su database ogni 10 punti e ogni 15 secondi; in caso di crash
  o riavvio la Home propone "Riprendi tracciamento".
- **Esportazione**: `KMLExporter` (KML 2.2, coordinate lon,lat,alt, LineString + gx:Track +
  Placemark + Polygon), `GPXExporter` (GPX 1.1), `KMZExporter` (ZIP con doc.kml, logo e foto,
  percorsi relativi). File salvati in Documents/Esportazioni con protezione file iOS.
- **Modalità dimostrativa**: da Altro → genera un'operazione simulata marcata `isDemo` con
  badge "Modalità dimostrativa", separata dai dati reali.

## Struttura schermate (tab bar)

Inizio · Mappa · Tracce · Allarmi · Altro — come da mockup, con brand ufficiale
"Unità Cinofila Partenopea" e logo bianco/nero dell'associazione.

## Limitazioni note (v1)

- **Note audio**: non incluse in questa versione (nessun pulsante segnaposto presente).
- **Import KML dell'area di ricerca**: l'area si disegna manualmente sulla mappa; l'import da
  file KML esistente è pianificato per una versione successiva.
- **KMZ**: usa il metodo ZIP "stored" (senza compressione) — file leggermente più grandi ma
  pienamente compatibili con Google Earth.
- La versione Android è pianificata separatamente (nessuna dipendenza cross-platform in questo progetto).

## Test

`Cmd+U` — coprono: filtro GPS (tutti i motivi di scarto), calcolo distanza con esclusione
dei salti, formattazione italiana ("5,68 km", "01:23:45"), sanificazione nomi file,
struttura e ordine coordinate KML/GPX, escaping XML, firme ZIP e CRC32, calcolo area poligono.
