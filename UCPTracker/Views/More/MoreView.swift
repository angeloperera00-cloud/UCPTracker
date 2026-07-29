import SwiftUI
import SwiftData

/// Scheda "Altro": anagrafiche, file, impostazioni, informazioni e modalità demo.
struct MoreView: View {
    @Environment(\.modelContext) private var context
    @State private var showDemoConfirmation = false
    @State private var demoOperation: SearchOperation?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    sectionTitle("Anagrafiche")
                    UCPCard(padding: 0) {
                        VStack(spacing: 0) {
                            navRow(title: "Operatori", systemImage: "person.fill") { OperatorsListView() }
                            rowDivider
                            navRow(title: "Cani", systemImage: "pawprint.fill") { DogsListView() }
                            rowDivider
                            navRow(title: "Squadre", systemImage: "person.2.fill") { TeamsListView() }
                        }
                    }

                    sectionTitle("File e impostazioni")
                    UCPCard(padding: 0) {
                        VStack(spacing: 0) {
                            navRow(title: "File esportati", systemImage: "doc.fill") { ExportedFilesView() }
                            rowDivider
                            navRow(title: "Impostazioni GPS", systemImage: "gearshape.fill") { SettingsView() }
                            rowDivider
                            navRow(title: "Autorizzazioni", systemImage: "lock.shield.fill") { PermissionsView() }
                        }
                    }

                    sectionTitle("Organizzazione")
                    UCPCard(padding: 0) {
                        VStack(spacing: 0) {
                            navRow(title: "Informazioni sull'associazione", systemImage: "shield.fill") { OrganizationInfoView() }
                            rowDivider
                            navRow(title: "Privacy e dati", systemImage: "hand.raised.fill") { PrivacyInfoView() }
                        }
                    }

                    sectionTitle("Dimostrazione")
                    UCPCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                UCPIconChip(systemImage: "play.rectangle.fill", tint: UCPColor.textDark, background: UCPColor.yellow.opacity(0.4))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Modalità dimostrativa")
                                        .font(.headline)
                                        .foregroundStyle(UCPColor.textDark)
                                    Text("Crea un'operazione con percorso e segnalazioni simulati, marcata come demo e separata dai dati reali.")
                                        .font(.subheadline)
                                        .foregroundStyle(UCPColor.textMuted)
                                }
                            }
                            Button {
                                showDemoConfirmation = true
                            } label: {
                                Text("Genera operazione dimostrativa")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(minHeight: 44)
                                    .background(UCPColor.navy)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle("Altro")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
            }
            .confirmationDialog("Generare un'operazione dimostrativa?",
                                isPresented: $showDemoConfirmation,
                                titleVisibility: .visible) {
                Button("Genera") {
                    demoOperation = DemoDataService.createDemoOperation(context: context)
                }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("I dati simulati saranno chiaramente marcati come \"Modalità dimostrativa\".")
            }
            .navigationDestination(item: $demoOperation) { operation in
                OperationSummaryView(operation: operation)
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(.white.opacity(0.85))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rowDivider: some View {
        Divider().padding(.leading, 66)
    }

    private func navRow<D: View>(title: String, systemImage: String,
                                 @ViewBuilder destination: @escaping () -> D) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                UCPIconChip(systemImage: systemImage)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(UCPColor.textDark)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(UCPColor.textMuted)
            }
            .padding(14)
        }
    }
}

/// Informazioni sull'associazione.
struct OrganizationInfoView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                UCPCard {
                    VStack(spacing: 14) {
                        UCPLogo(height: 140)
                            .frame(maxWidth: .infinity)
                        Text(UCPBrand.shortName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(UCPColor.textDark)
                            .multilineTextAlignment(.center)
                        Text(UCPBrand.subtitle)
                            .font(.headline)
                            .foregroundStyle(UCPColor.textMuted)
                            .multilineTextAlignment(.center)
                        Divider()
                        Text("Unità cinofile da soccorso per la ricerca di persone disperse. Questa applicazione registra i percorsi delle squadre durante le operazioni, consente di marcare punti di interesse e di esportare le tracce nei formati KML, KMZ e GPX per la condivisione con le centrali operative.")
                            .font(.body)
                            .foregroundStyle(UCPColor.textDark)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Associazione")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
