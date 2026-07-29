import SwiftUI
import SwiftData

/// Scheda "Tracce": archivio delle operazioni con filtri e azioni.
struct TracksView: View {
    @Environment(\.modelContext) private var context
    @Environment(TrackingSession.self) private var session

    @Query(sort: \SearchOperation.startDate, order: .reverse)
    private var operations: [SearchOperation]

    @State private var statusFilter: OperationStatus?
    @State private var searchText = ""
    @State private var operationToDelete: SearchOperation?
    @State private var navigateToTracking = false

    private var filtered: [SearchOperation] {
        operations.filter { operation in
            if let statusFilter, operation.status != statusFilter { return false }
            if !searchText.isEmpty {
                let haystack = "\(operation.name) \(operation.handlerName) \(operation.dogName) \(operation.teamName) \(operation.locality)".lowercased()
                if !haystack.contains(searchText.lowercased()) { return false }
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    filterBar

                    if filtered.isEmpty {
                        emptyState
                    } else {
                        ForEach(filtered) { operation in
                            NavigationLink {
                                OperationSummaryView(operation: operation)
                            } label: {
                                OperationRowView(operation: operation)
                            }
                            .contextMenu {
                                if operation.status == .paused || operation.status == .active {
                                    Button {
                                        session.recover(operation: operation)
                                        navigateToTracking = true
                                    } label: {
                                        Label("Continua tracciamento", systemImage: "play.fill")
                                    }
                                }
                                Button {
                                    duplicate(operation)
                                } label: {
                                    Label("Duplica configurazione", systemImage: "doc.on.doc")
                                }
                                Button(role: .destructive) {
                                    operationToDelete = operation
                                } label: {
                                    Label("Elimina", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle("Tracce")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
            }
            .searchable(text: $searchText, prompt: "Cerca per nome, conduttore, cane…")
            .navigationDestination(isPresented: $navigateToTracking) {
                LiveTrackingView()
            }
            .alert("Eliminare l'operazione?",
                   isPresented: Binding(get: { operationToDelete != nil },
                                        set: { if !$0 { operationToDelete = nil } })) {
                Button("Elimina", role: .destructive) {
                    if let operation = operationToDelete {
                        delete(operation)
                    }
                    operationToDelete = nil
                }
                Button("Annulla", role: .cancel) { operationToDelete = nil }
            } message: {
                Text("L'operazione e tutti i suoi dati verranno eliminati definitivamente.")
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "Tutte", isSelected: statusFilter == nil) {
                    statusFilter = nil
                }
                ForEach(OperationStatus.allCases) { status in
                    filterChip(title: status.labelIT, isSelected: statusFilter == status) {
                        statusFilter = statusFilter == status ? nil : status
                    }
                }
            }
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? UCPColor.navy : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? UCPColor.yellow : UCPColor.navyLight)
                .clipShape(Capsule())
        }
    }

    private var emptyState: some View {
        UCPCard {
            VStack(spacing: 10) {
                Image(systemName: "map")
                    .font(.largeTitle)
                    .foregroundStyle(UCPColor.textMuted)
                Text("Nessuna operazione")
                    .font(.headline)
                    .foregroundStyle(UCPColor.textDark)
                Text("Le operazioni di ricerca completate e in corso appariranno qui.")
                    .font(.subheadline)
                    .foregroundStyle(UCPColor.textMuted)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func duplicate(_ source: SearchOperation) {
        let copy = SearchOperation(name: source.name,
                                   interventionCode: "",
                                   operatorID: source.operatorID,
                                   dogID: source.dogID,
                                   teamID: source.teamID,
                                   handlerName: source.handlerName,
                                   dogName: source.dogName,
                                   teamName: source.teamName,
                                   startDate: Date(),
                                   status: .planned,
                                   searchArea: source.searchArea,
                                   notes: source.notes,
                                   searchType: source.searchType,
                                   locality: source.locality)
        context.insert(copy)
        try? context.save()
    }

    private func delete(_ operation: SearchOperation) {
        for poi in operation.pointsOfInterest {
            for filename in poi.photoFilenames {
                FileStorageService.shared.deletePhoto(filename: filename)
            }
        }
        for photo in operation.photos {
            FileStorageService.shared.deletePhoto(filename: photo.filename)
        }
        context.delete(operation)
        try? context.save()
    }
}
