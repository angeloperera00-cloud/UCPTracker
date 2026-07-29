import SwiftUI
import SwiftData

struct NewOperationView: View {
    var onStarted: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(TrackingSession.self) private var session
    @Environment(PermissionsService.self) private var permissions

    @Query private var operators: [OperatorProfile]
    @Query private var dogs: [DogProfile]
    @Query private var teams: [RescueTeam]

    @State private var name = ""
    @State private var interventionCode = ""
    @State private var selectedOperatorID: UUID?
    @State private var selectedDogID: UUID?
    @State private var selectedTeamID: UUID?
    @State private var searchArea: SearchArea?
    @State private var date = Date()
    @State private var searchType: SearchType = .superficie
    @State private var locality = ""
    @State private var missingPerson = ""
    @State private var controlRoomNumber = ""
    @State private var notes = ""

    @State private var showAreaEditor = false
    @State private var validationError: String?
    @State private var showPermissionExplanation = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                UCPCard {
                    VStack(spacing: 18) {
                        UCPFormField(systemImage: "doc.text.fill", title: "Nome operazione",
                                     placeholder: "Inserisci il nome dell'operazione", text: $name)
                        UCPFormField(systemImage: "tag.fill", title: "Codice intervento",
                                     placeholder: "Es. 26-UCP-001", text: $interventionCode)

                        pickerRow(systemImage: "person.fill", title: "Nome conduttore",
                                  placeholder: "Seleziona il conduttore") {
                            Picker("Conduttore", selection: $selectedOperatorID) {
                                Text("Seleziona il conduttore").tag(UUID?.none)
                                ForEach(operators) { op in
                                    Text(op.fullName).tag(UUID?.some(op.id))
                                }
                            }
                        }
                        pickerRow(systemImage: "pawprint.fill", title: "Nome del cane",
                                  placeholder: "Seleziona il cane") {
                            Picker("Cane", selection: $selectedDogID) {
                                Text("Seleziona il cane").tag(UUID?.none)
                                ForEach(dogs) { dog in
                                    Text(dog.name).tag(UUID?.some(dog.id))
                                }
                            }
                        }
                        pickerRow(systemImage: "person.2.fill", title: "Squadra",
                                  placeholder: "Seleziona la squadra") {
                            Picker("Squadra", selection: $selectedTeamID) {
                                Text("Seleziona la squadra").tag(UUID?.none)
                                ForEach(teams) { team in
                                    Text(team.name).tag(UUID?.some(team.id))
                                }
                            }
                        }

                        // Area di ricerca
                        HStack(alignment: .top, spacing: 12) {
                            UCPIconChip(systemImage: "scope")
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Area di ricerca")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(UCPColor.textDark)
                                Button {
                                    showAreaEditor = true
                                } label: {
                                    HStack {
                                        Text(searchArea == nil
                                             ? "Seleziona o disegna l'area"
                                             : areaSummary)
                                            .foregroundStyle(searchArea == nil ? Color(.placeholderText) : UCPColor.textDark)
                                        Spacer()
                                        Image(systemName: "map")
                                            .foregroundStyle(UCPColor.navy)
                                    }
                                    .padding(12)
                                    .background(Color(.systemGray6))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                        }

                        // Data e ora
                        HStack(alignment: .top, spacing: 12) {
                            UCPIconChip(systemImage: "calendar")
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Data e ora di inizio")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(UCPColor.textDark)
                                DatePicker("", selection: $date)
                                    .labelsHidden()
                                    .environment(\.locale, UCPFormatters.italianLocale)
                            }
                            Spacer()
                        }

                        // Tipo di ricerca
                        HStack(alignment: .top, spacing: 12) {
                            UCPIconChip(systemImage: "binoculars.fill")
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Tipo di ricerca")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(UCPColor.textDark)
                                Picker("Tipo di ricerca", selection: $searchType) {
                                    ForEach(SearchType.allCases) { type in
                                        Text(type.labelIT).tag(type)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(UCPColor.navy)
                            }
                            Spacer()
                        }

                        UCPFormField(systemImage: "mappin.and.ellipse", title: "Località",
                                     placeholder: "Inserisci la località", text: $locality)
                        UCPFormField(systemImage: "person.fill.questionmark", title: "Persona dispersa",
                                     placeholder: "Nome o descrizione", text: $missingPerson)
                        UCPFormField(systemImage: "phone.fill", title: "Numero centrale operativa",
                                     placeholder: "Inserisci il numero", text: $controlRoomNumber,
                                     keyboard: .phonePad)

                        HStack(alignment: .top, spacing: 12) {
                            UCPIconChip(systemImage: "note.text")
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Note")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(UCPColor.textDark)
                                TextField("Inserisci eventuali note utili per l'operazione",
                                          text: $notes, axis: .vertical)
                                    .lineLimit(3...6)
                                    .padding(12)
                                    .background(Color(.systemGray6))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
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

                UCPPrimaryButton(title: "Inizia tracciamento", systemImage: "play.fill") {
                    startTracking()
                }
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("Nuova operazione")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { UCPLogo(height: 36) }
        }
        .sheet(isPresented: $showAreaEditor) {
            SearchAreaEditorView(area: $searchArea)
        }
        .alert("Autorizzazione alla posizione", isPresented: $showPermissionExplanation) {
            Button("Consenti") {
                permissions.requestAlways()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("La posizione viene utilizzata per registrare il percorso durante le operazioni di ricerca, anche quando lo schermo è bloccato.")
        }
        .onAppear {
            if selectedOperatorID == nil { selectedOperatorID = operators.first(where: \.isActive)?.id ?? operators.first?.id }
            if selectedTeamID == nil { selectedTeamID = teams.first(where: \.isActive)?.id ?? teams.first?.id }
            if selectedDogID == nil {
                let teamDog = teams.first(where: { $0.id == selectedTeamID })?.dogID
                selectedDogID = teamDog ?? dogs.first(where: \.isActive)?.id ?? dogs.first?.id
            }
        }
    }

    private var areaSummary: String {
        guard let area = searchArea else { return "" }
        let squareKm = area.areaSquareMeters / 1_000_000
        if squareKm >= 0.1 {
            return String(format: "%d vertici · %.2f km²", area.vertices.count, squareKm)
                .replacingOccurrences(of: ".", with: ",")
        }
        return "\(area.vertices.count) vertici · \(Int(area.areaSquareMeters)) m²"
    }

    private func pickerRow<P: View>(systemImage: String, title: String, placeholder: String,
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
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }

    private func startTracking() {
        validationError = nil

        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            validationError = "Inserisci il nome dell'operazione"
            return
        }
        guard let operatorID = selectedOperatorID,
              let selectedOperator = operators.first(where: { $0.id == operatorID }) else {
            validationError = "Seleziona il conduttore"
            return
        }
        guard let dogID = selectedDogID,
              let selectedDog = dogs.first(where: { $0.id == dogID }) else {
            validationError = "Seleziona il cane"
            return
        }
        guard let teamID = selectedTeamID,
              let selectedTeam = teams.first(where: { $0.id == teamID }) else {
            validationError = "Seleziona la squadra"
            return
        }
        guard permissions.hasWhenInUse else {
            showPermissionExplanation = true
            return
        }

        let operation = SearchOperation(name: name,
                                        interventionCode: interventionCode,
                                        operatorID: operatorID,
                                        dogID: dogID,
                                        teamID: teamID,
                                        handlerName: selectedOperator.fullName,
                                        dogName: selectedDog.name,
                                        teamName: selectedTeam.name,
                                        startDate: date,
                                        status: .active,
                                        searchArea: searchArea,
                                        notes: notes,
                                        searchType: searchType,
                                        locality: locality,
                                        missingPerson: missingPerson,
                                        controlRoomNumber: controlRoomNumber)
        context.insert(operation)
        try? context.save()

        if !permissions.hasAlways {
            permissions.requestAlways()
        }

        session.start(operation: operation)
        dismiss()
        onStarted()
    }
}
