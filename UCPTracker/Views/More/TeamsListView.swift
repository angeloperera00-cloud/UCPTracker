import SwiftUI
import SwiftData

// MARK: - Elenco squadre
struct TeamsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RescueTeam.name) private var teams: [RescueTeam]
    @Query private var operators: [OperatorProfile]
    @Query private var dogs: [DogProfile]
    @State private var editingTeam: RescueTeam?
    @State private var showNewEditor = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if teams.isEmpty {
                    emptyCard(text: "Nessuna squadra registrata. Crea la prima squadra cinofila.")
                }
                ForEach(teams) { team in
                    Button { editingTeam = team } label: {
                        UCPCard(padding: 14) {
                            HStack(spacing: 12) {
                                UCPIconChip(systemImage: "person.2.fill", size: 48)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(team.name.isEmpty ? "Senza nome" : team.name)
                                        .font(.headline)
                                        .foregroundStyle(UCPColor.textDark)
                                    Text(teamSubtitle(team))
                                        .font(.subheadline)
                                        .foregroundStyle(UCPColor.textMuted)
                                        .lineLimit(2)
                                }
                                Spacer()
                                if team.isActive {
                                    UCPStatusBadge(text: "Attiva", color: UCPColor.green)
                                }
                            }
                        }
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            context.delete(team)
                            try? context.save()
                        } label: {
                            Label("Elimina", systemImage: "trash")
                        }
                    }
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Squadre")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showNewEditor = true } label: {
                    Image(systemName: "plus").foregroundStyle(.white)
                }
                .accessibilityLabel("Aggiungi squadra")
            }
        }
        .sheet(item: $editingTeam) { team in TeamEditorView(team: team) }
        .sheet(isPresented: $showNewEditor) { TeamEditorView(team: nil) }
    }

    private func teamSubtitle(_ team: RescueTeam) -> String {
        var parts: [String] = []
        if !team.code.isEmpty { parts.append(team.code) }
        if let handler = operators.first(where: { $0.id == team.handlerID }) {
            parts.append("Conduttore: \(handler.fullName)")
        }
        if let dog = dogs.first(where: { $0.id == team.dogID }) {
            parts.append("Cane: \(dog.name)")
        }
        return parts.isEmpty ? "Nessun dettaglio" : parts.joined(separator: " · ")
    }
}

// MARK: - Editor squadra
struct TeamEditorView: View {
    let team: RescueTeam?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var operators: [OperatorProfile]
    @Query private var dogs: [DogProfile]

    @State private var name = ""
    @State private var code = ""
    @State private var handlerID: UUID?
    @State private var dogID: UUID?
    @State private var membersText = ""
    @State private var vehicle = ""
    @State private var radioNumber = ""
    @State private var notes = ""
    @State private var isActive = false
    @State private var validationError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    UCPCard {
                        VStack(spacing: 16) {
                            UCPFormField(systemImage: "person.2.fill", title: "Nome squadra",
                                         placeholder: "Es. Squadra Alfa", text: $name)
                            UCPFormField(systemImage: "tag.fill", title: "Codice",
                                         placeholder: "Es. UCP-01", text: $code)
                            pickerRow(systemImage: "person.fill", title: "Conduttore") {
                                Picker("Conduttore", selection: $handlerID) {
                                    Text("Nessun conduttore").tag(UUID?.none)
                                    ForEach(operators) { op in
                                        Text(op.fullName).tag(UUID?.some(op.id))
                                    }
                                }
                            }
                            pickerRow(systemImage: "pawprint.fill", title: "Cane") {
                                Picker("Cane", selection: $dogID) {
                                    Text("Nessun cane").tag(UUID?.none)
                                    ForEach(dogs) { dog in
                                        Text(dog.name).tag(UUID?.some(dog.id))
                                    }
                                }
                            }
                            UCPFormField(systemImage: "person.3.fill", title: "Altri membri",
                                         placeholder: "Nomi separati da virgola", text: $membersText)
                            UCPFormField(systemImage: "car.fill", title: "Veicolo",
                                         placeholder: "Es. Fuoristrada 2", text: $vehicle)
                            UCPFormField(systemImage: "antenna.radiowaves.left.and.right", title: "Numero radio",
                                         placeholder: "Inserisci il canale o numero radio", text: $radioNumber)
                            UCPFormField(systemImage: "note.text", title: "Note",
                                         placeholder: "Note sulla squadra", text: $notes)
                            Toggle(isOn: $isActive) {
                                Label("Squadra attiva (predefinita)", systemImage: "checkmark.seal.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(UCPColor.textDark)
                            }
                            .tint(UCPColor.green)
                        }
                    }

                    if let validationError {
                        Text(validationError)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(UCPColor.red)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    UCPPrimaryButton(title: "Salva squadra", systemImage: "checkmark") { save() }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle(team == nil ? "Nuova squadra" : "Modifica squadra")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }.foregroundStyle(.white)
                }
            }
            .onAppear { load() }
        }
    }

    private func pickerRow<P: View>(systemImage: String, title: String,
                                    @ViewBuilder picker: () -> P) -> some View {
        HStack(alignment: .top, spacing: 12) {
            UCPIconChip(systemImage: systemImage)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(UCPColor.textDark)
                picker()
                    .pickerStyle(.menu)
                    .tint(UCPColor.navy)
            }
            Spacer()
        }
    }

    private func load() {
        guard let team else { return }
        name = team.name
        code = team.code
        handlerID = team.handlerID
        dogID = team.dogID
        membersText = team.members.joined(separator: ", ")
        vehicle = team.vehicle
        radioNumber = team.radioNumber
        notes = team.notes
        isActive = team.isActive
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            validationError = "Inserisci il nome della squadra"
            return
        }
        let members = membersText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if isActive {
            let descriptor = FetchDescriptor<RescueTeam>()
            if let all = try? context.fetch(descriptor) {
                for other in all { other.isActive = false }
            }
        }
        if let team {
            team.name = name
            team.code = code
            team.handlerID = handlerID
            team.dogID = dogID
            team.members = members
            team.vehicle = vehicle
            team.radioNumber = radioNumber
            team.notes = notes
            team.isActive = isActive
        } else {
            let newTeam = RescueTeam(name: name,
                                     code: code,
                                     handlerID: handlerID,
                                     dogID: dogID,
                                     members: members,
                                     vehicle: vehicle,
                                     radioNumber: radioNumber,
                                     notes: notes,
                                     isActive: isActive)
            context.insert(newTeam)
        }
        try? context.save()
        dismiss()
    }
}
