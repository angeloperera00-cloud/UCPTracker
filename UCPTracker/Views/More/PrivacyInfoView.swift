import SwiftUI

/// Informativa su privacy e gestione dei dati.
struct PrivacyInfoView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                infoCard(systemImage: "iphone",
                         title: "Dati salvati solo sul dispositivo",
                         text: "Tutti i dati (percorsi, segnalazioni, fotografie, anagrafiche) sono salvati esclusivamente sulla memoria locale di questo iPhone. L'app non invia alcun dato a server esterni e funziona completamente offline.")

                infoCard(systemImage: "square.and.arrow.up",
                         title: "Condivisione solo su richiesta",
                         text: "I file KML, KMZ e GPX vengono condivisi solo quando l'operatore utilizza esplicitamente le funzioni di esportazione o condivisione. Nessuna condivisione avviene in automatico.")

                infoCard(systemImage: "location.fill",
                         title: "Posizione",
                         text: "La posizione viene utilizzata esclusivamente per registrare il percorso durante le operazioni di ricerca attive, anche con schermo bloccato. Al termine dell'operazione la registrazione si interrompe.")

                infoCard(systemImage: "lock.fill",
                         title: "Protezione dei file",
                         text: "I file dell'app utilizzano la protezione dati integrata di iOS e sono accessibili solo dopo lo sblocco del dispositivo successivo al riavvio.")

                infoCard(systemImage: "trash.fill",
                         title: "Eliminazione dei dati",
                         text: "Le operazioni, le fotografie e i file esportati possono essere eliminati in qualsiasi momento dalle rispettive schermate. L'eliminazione è definitiva.")

                infoCard(systemImage: "person.text.rectangle.fill",
                         title: "Dati personali",
                         text: "Le anagrafiche di operatori, cani e squadre sono inserite e gestite dall'associazione. È responsabilità dell'associazione trattare tali dati secondo la normativa vigente (GDPR).")
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Privacy e dati")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func infoCard(systemImage: String, title: String, text: String) -> some View {
        UCPCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    UCPIconChip(systemImage: systemImage)
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(UCPColor.textDark)
                }
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(UCPColor.textMuted)
            }
        }
    }
}
