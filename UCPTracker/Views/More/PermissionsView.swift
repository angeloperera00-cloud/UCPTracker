import SwiftUI
import AVFoundation
import Photos
import CoreLocation

/// Stato delle autorizzazioni con collegamento alle Impostazioni di iOS.
struct PermissionsView: View {
    @Environment(PermissionsService.self) private var permissions

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                permissionCard(title: "Posizione",
                               status: permissions.locationStatusIT,
                               isGranted: permissions.hasWhenInUse,
                               systemImage: "location.fill",
                               detail: "Necessaria per registrare il percorso durante le ricerche. Per il tracciamento con schermo bloccato è consigliata l'opzione \"Sempre\".")

                permissionCard(title: "Fotocamera",
                               status: cameraStatusIT,
                               isGranted: permissions.cameraStatus == .authorized,
                               systemImage: "camera.fill",
                               detail: "Utilizzata per fotografare indizi e punti di interesse.")

                permissionCard(title: "Libreria fotografica",
                               status: photoStatusIT,
                               isGranted: permissions.photoLibraryStatus == .authorized || permissions.photoLibraryStatus == .limited,
                               systemImage: "photo.fill.on.rectangle.fill",
                               detail: "Utilizzata per allegare fotografie esistenti alle segnalazioni.")

                if permissions.locationStatus == .notDetermined {
                    UCPPrimaryButton(title: "Richiedi autorizzazione posizione", systemImage: "location.fill") {
                        permissions.requestWhenInUse()
                    }
                }

                UCPSecondaryButton(title: "Apri Impostazioni di iOS", systemImage: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Autorizzazioni")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var cameraStatusIT: String {
        switch permissions.cameraStatus {
        case .authorized:    return "Consentita"
        case .denied:        return "Negata"
        case .restricted:    return "Limitata"
        case .notDetermined: return "Non richiesta"
        @unknown default:    return "Sconosciuta"
        }
    }

    private var photoStatusIT: String {
        switch permissions.photoLibraryStatus {
        case .authorized:    return "Consentita"
        case .limited:       return "Accesso limitato"
        case .denied:        return "Negata"
        case .restricted:    return "Limitata"
        case .notDetermined: return "Non richiesta"
        @unknown default:    return "Sconosciuta"
        }
    }

    private func permissionCard(title: String, status: String, isGranted: Bool,
                                systemImage: String, detail: String) -> some View {
        UCPCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    UCPIconChip(systemImage: systemImage,
                                tint: .white,
                                background: isGranted ? UCPColor.green : UCPColor.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        Text(status)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isGranted ? UCPColor.green : UCPColor.red)
                    }
                    Spacer()
                    Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(isGranted ? UCPColor.green : UCPColor.red)
                }
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(UCPColor.textMuted)
            }
        }
    }
}
