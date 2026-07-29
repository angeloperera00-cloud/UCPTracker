import SwiftUI
import SwiftData
import MapKit

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(TrackingSession.self) private var session
    @Environment(PermissionsService.self) private var permissions

    @Query private var operators: [OperatorProfile]
    @Query private var dogs: [DogProfile]
    @Query private var teams: [RescueTeam]
    @Query(filter: #Predicate<SearchOperation> { $0.statusRaw == "active" || $0.statusRaw == "paused" })
    private var unfinishedOperations: [SearchOperation]
    @Query(sort: \SearchOperation.startDate, order: .reverse) private var allOperations: [SearchOperation]

    @State private var showNewOperation = false
    @State private var navigateToTracking = false
    @State private var mapPosition: MapCameraPosition = .userLocation(fallback: .automatic)

    private var activeOperator: OperatorProfile? { operators.first(where: \.isActive) ?? operators.first }
    private var activeTeam: RescueTeam? { teams.first(where: \.isActive) ?? teams.first }
    private var activeDog: DogProfile? {
        if let dogID = activeTeam?.dogID, let dog = dogs.first(where: { $0.id == dogID }) { return dog }
        return dogs.first(where: \.isActive) ?? dogs.first
    }
    private var recentOperations: [SearchOperation] { Array(allOperations.prefix(3)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    UCPHeader(title: UCPBrand.shortName, subtitle: UCPBrand.subtitle)

                    if let unfinished = unfinishedOperations.first, !session.isTracking {
                        recoveryBanner(unfinished)
                    }

                    if session.isTracking {
                        activeTrackingBanner
                    }

                    activeProfileCard

                    UCPPrimaryButton(title: "Avvia ricerca", systemImage: "magnifyingglass") {
                        showNewOperation = true
                    }

                    quickButtons

                    mapPreview

                    statusCard

                    if !recentOperations.isEmpty {
                        recentOperationsCard
                    }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationDestination(isPresented: $showNewOperation) {
                NewOperationView(onStarted: { navigateToTracking = true })
            }
            .navigationDestination(isPresented: $navigateToTracking) {
                LiveTrackingView()
            }
        }
    }

    // MARK: - Sezioni

    private func recoveryBanner(_ operation: SearchOperation) -> some View {
        UCPCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    UCPIconChip(systemImage: "exclamationmark.triangle.fill", tint: .orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Operazione interrotta")
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        Text(operation.name.isEmpty ? "Operazione senza nome" : operation.name)
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                    }
                }
                Button {
                    session.recover(operation: operation)
                    navigateToTracking = true
                } label: {
                    Text("Riprendi tracciamento")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(UCPColor.green)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private var activeTrackingBanner: some View {
        Button { navigateToTracking = true } label: {
            HStack {
                UCPStatusBadge(text: "Tracciamento attivo", color: UCPColor.green)
                Spacer()
                Text("Apri")
                    .font(.headline)
                    .foregroundStyle(.white)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.white)
            }
            .padding(14)
            .background(UCPColor.navyLight)
            .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
        }
    }

    private var activeProfileCard: some View {
        UCPCard {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    profilePhoto(filename: activeOperator?.photoFilename, fallback: "person.fill")
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Operatore", systemImage: "person.crop.circle")
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                        Text(activeOperator?.fullName.isEmpty == false ? activeOperator!.fullName : "Nessun operatore")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(UCPColor.textDark)
                        if let code = activeOperator?.operatorCode, !code.isEmpty {
                            Text("ID operatore: \(code)")
                                .font(.subheadline)
                                .foregroundStyle(UCPColor.textMuted)
                        }
                    }
                    Spacer()
                }
                Divider()
                UCPInfoRow(systemImage: "person.2.fill",
                           title: "Squadra attiva",
                           value: activeTeam.map { "\($0.name) \($0.code.isEmpty ? "" : "· \($0.code)")" } ?? "Nessuna squadra")
                Divider()
                HStack(spacing: 12) {
                    UCPInfoRow(systemImage: "pawprint.fill",
                               title: "Cane",
                               value: activeDog?.name.isEmpty == false ? activeDog!.name : "Nessun cane",
                               tint: UCPColor.yellow)
                    UCPInfoRow(systemImage: "figure.walk",
                               title: "Conduttore",
                               value: activeOperator?.fullName.isEmpty == false ? activeOperator!.fullName : "—",
                               tint: UCPColor.yellow)
                }
            }
        }
    }

    private func profilePhoto(filename: String?, fallback: String) -> some View {
        Group {
            if let filename, let image = FileStorageService.shared.photoImage(filename: filename) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: fallback)
                    .font(.title)
                    .foregroundStyle(UCPColor.navy)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(UCPColor.cardIcon)
            }
        }
        .frame(width: 64, height: 64)
        .clipShape(Circle())
    }

    private var quickButtons: some View {
        HStack(spacing: 12) {
            quickButton(title: "Operazioni", systemImage: "list.clipboard.fill") { TracksView() }
            quickButton(title: "Squadre", systemImage: "person.2.fill") { TeamsListView() }
            quickButton(title: "File esportati", systemImage: "doc.fill") { ExportedFilesView() }
        }
    }

    private func quickButton<D: View>(title: String, systemImage: String, @ViewBuilder destination: @escaping () -> D) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(UCPColor.navy)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(UCPColor.textDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 76)
            .background(UCPColor.card)
            .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
        }
    }

    private var mapPreview: some View {
        Map(position: $mapPosition) {
            UserAnnotation()
        }
        .mapControlVisibility(.hidden)
        .allowsHitTesting(false)
        .frame(height: 160)
        .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
        .accessibilityLabel("Anteprima mappa con posizione attuale")
    }

    private var statusCard: some View {
        UCPCard {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    UCPIconChip(systemImage: "location.fill",
                                tint: .white,
                                background: permissions.locationDenied ? UCPColor.red : UCPColor.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(permissions.locationDenied ? "GPS non autorizzato" : "GPS disponibile")
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        Text(permissions.locationDenied
                             ? "Autorizza la posizione nelle impostazioni"
                             : (session.currentAccuracy > 0
                                ? "Precisione: ± \(Int(session.currentAccuracy)) m"
                                : "In attesa del segnale"))
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                    }
                    Spacer()
                    Image(systemName: permissions.locationDenied ? "xmark.circle.fill" : "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(permissions.locationDenied ? UCPColor.red : UCPColor.green)
                }
                Divider()
                HStack(spacing: 12) {
                    UCPIconChip(systemImage: "wifi.slash", tint: .white, background: UCPColor.navy)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Modalità offline disponibile")
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                        Text("I dati verranno salvati localmente")
                            .font(.subheadline)
                            .foregroundStyle(UCPColor.textMuted)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(UCPColor.navy)
                }
            }
        }
    }

    private var recentOperationsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Operazioni recenti")
                .font(.headline)
                .foregroundStyle(.white)
            ForEach(recentOperations) { operation in
                NavigationLink {
                    OperationSummaryView(operation: operation)
                } label: {
                    OperationRowView(operation: operation)
                }
            }
        }
    }
}

/// Riga riutilizzabile per gli elenchi di operazioni.
struct OperationRowView: View {
    let operation: SearchOperation

    var body: some View {
        UCPCard(padding: 14) {
            HStack(spacing: 12) {
                UCPIconChip(systemImage: operation.isDemo ? "play.rectangle.fill" : "map.fill",
                            tint: operation.status.color)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(operation.name.isEmpty ? "Operazione senza nome" : operation.name)
                            .font(.headline)
                            .foregroundStyle(UCPColor.textDark)
                            .lineLimit(1)
                        if operation.isDemo {
                            Text("Modalità dimostrativa")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(UCPColor.yellow.opacity(0.3))
                                .clipShape(Capsule())
                                .foregroundStyle(UCPColor.textDark)
                        }
                    }
                    Text("\(UCPFormatters.dateOnly(operation.startDate)) · \(UCPFormatters.distance(operation.totalDistance)) · \(UCPFormatters.durationCompact(operation.duration))")
                        .font(.subheadline)
                        .foregroundStyle(UCPColor.textMuted)
                        .lineLimit(1)
                }
                Spacer()
                UCPStatusBadge(text: operation.status.labelIT, color: operation.status.color)
            }
        }
    }
}
