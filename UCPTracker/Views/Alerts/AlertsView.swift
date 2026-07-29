import SwiftUI
import SwiftData

/// Scheda "Allarmi": avvisi calcolati sullo stato dell'app e del dispositivo.
struct AlertsView: View {
    @Environment(TrackingSession.self) private var session
    @Environment(PermissionsService.self) private var permissions

    @Query(filter: #Predicate<SearchOperation> { $0.statusRaw == "active" || $0.statusRaw == "paused" })
    private var unfinishedOperations: [SearchOperation]

    private struct AppAlert: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let systemImage: String
        let color: Color
    }

    private var alerts: [AppAlert] {
        var list: [AppAlert] = []

        if permissions.locationDenied {
            list.append(AppAlert(title: "Posizione non autorizzata",
                                 message: "L'app non può registrare il percorso. Apri Impostazioni e consenti l'accesso alla posizione.",
                                 systemImage: "location.slash.fill",
                                 color: UCPColor.red))
        } else if !permissions.hasAlways {
            list.append(AppAlert(title: "Autorizzazione limitata",
                                 message: "Per il tracciamento con schermo bloccato è consigliata l'autorizzazione \"Sempre\".",
                                 systemImage: "location.fill.viewfinder",
                                 color: .orange))
        }

        if session.isTracking && session.gpsWeak {
            list.append(AppAlert(title: "Precisione GPS insufficiente",
                                 message: "Il segnale GPS attuale supera la soglia di precisione impostata. I punti non validi vengono scartati.",
                                 systemImage: "antenna.radiowaves.left.and.right.slash",
                                 color: UCPColor.red))
        }

        if let warning = session.batteryWarning {
            list.append(AppAlert(title: "Batteria in esaurimento",
                                 message: warning,
                                 systemImage: "battery.25",
                                 color: .orange))
        }

        if !session.isTracking, let unfinished = unfinishedOperations.first {
            list.append(AppAlert(title: "Operazione interrotta",
                                 message: "\"\(unfinished.name.isEmpty ? "Operazione senza nome" : unfinished.name)\" non è stata completata. Puoi riprenderla dalla schermata Inizio o dalle Tracce.",
                                 systemImage: "exclamationmark.arrow.circlepath",
                                 color: .orange))
        }

        return list
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if alerts.isEmpty {
                        UCPCard {
                            VStack(spacing: 10) {
                                Image(systemName: "checkmark.shield.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(UCPColor.green)
                                Text("Nessun allarme attivo")
                                    .font(.headline)
                                    .foregroundStyle(UCPColor.textDark)
                                Text("Autorizzazioni, GPS e batteria sono nella norma.")
                                    .font(.subheadline)
                                    .foregroundStyle(UCPColor.textMuted)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        ForEach(alerts) { alert in
                            UCPCard(padding: 14) {
                                HStack(alignment: .top, spacing: 12) {
                                    UCPIconChip(systemImage: alert.systemImage,
                                                tint: .white,
                                                background: alert.color)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(alert.title)
                                            .font(.headline)
                                            .foregroundStyle(UCPColor.textDark)
                                        Text(alert.message)
                                            .font(.subheadline)
                                            .foregroundStyle(UCPColor.textMuted)
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle("Allarmi")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
            }
        }
    }
}
