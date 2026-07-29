import SwiftUI

/// Impostazioni GPS: soglia di precisione configurabile.
struct SettingsView: View {
    @Environment(TrackingSession.self) private var session
    @AppStorage("ucp.accuracyThreshold") private var storedThreshold: Double = 30

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                UCPCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            UCPIconChip(systemImage: "scope")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Soglia di precisione GPS")
                                    .font(.headline)
                                    .foregroundStyle(UCPColor.textDark)
                                Text("I punti con precisione peggiore di questa soglia vengono scartati.")
                                    .font(.subheadline)
                                    .foregroundStyle(UCPColor.textMuted)
                            }
                        }
                        HStack {
                            Text("± \(Int(storedThreshold)) m")
                                .font(.title2.weight(.bold))
                                .foregroundStyle(UCPColor.navy)
                                .frame(width: 90, alignment: .leading)
                            Slider(value: $storedThreshold, in: 10...100, step: 5)
                                .tint(UCPColor.red)
                        }
                        Text("Valore consigliato: 30 m. Valori più bassi aumentano la qualità della traccia ma possono scartare più punti in aree con copertura scarsa (boschi, valli).")
                            .font(.caption)
                            .foregroundStyle(UCPColor.textMuted)
                    }
                }

                UCPCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            UCPIconChip(systemImage: "battery.100.bolt")
                            Text("Consumo della batteria")
                                .font(.headline)
                                .foregroundStyle(UCPColor.textDark)
                        }
                        Text("Il tracciamento continuo in background utilizza il GPS ad alta precisione. Durante le operazioni lunghe è consigliato l'uso di una batteria esterna. L'app avvisa al 20% e al 10% di carica ma non interrompe mai il tracciamento automaticamente.")
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                    }
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Impostazioni GPS")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onChange(of: storedThreshold) {
            session.accuracyThreshold = storedThreshold
        }
        .onAppear {
            session.accuracyThreshold = storedThreshold
        }
    }
}
