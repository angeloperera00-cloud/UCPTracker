import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Elenco cani
struct DogsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \DogProfile.name) private var dogs: [DogProfile]
    @Query private var operators: [OperatorProfile]
    @State private var editingDog: DogProfile?
    @State private var showNewEditor = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if dogs.isEmpty {
                    emptyCard(text: "Nessun cane registrato. Aggiungi il primo cane dell'unità cinofila.")
                }
                ForEach(dogs) { dog in
                    Button { editingDog = dog } label: {
                        UCPCard(padding: 14) {
                            HStack(spacing: 12) {
                                dogPhoto(filename: dog.photoFilename)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(dog.name.isEmpty ? "Senza nome" : dog.name)
                                        .font(.headline)
                                        .foregroundStyle(UCPColor.textDark)
                                    Text("\(dog.breed.isEmpty ? "Razza non indicata" : dog.breed) · \(dog.specialization.labelIT)")
                                        .font(.subheadline)
                                        .foregroundStyle(UCPColor.textMuted)
                                        .lineLimit(1)
                                    if let handler = operators.first(where: { $0.id == dog.handlerID }) {
                                        Text("Conduttore: \(handler.fullName)")
                                            .font(.caption)
                                            .foregroundStyle(UCPColor.textMuted)
                                    }
                                }
                                Spacer()
                                if dog.isActive {
                                    UCPStatusBadge(text: "Attivo", color: UCPColor.green)
                                }
                            }
                        }
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            context.delete(dog)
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
        .navigationTitle("Cani")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showNewEditor = true } label: {
                    Image(systemName: "plus").foregroundStyle(.white)
                }
                .accessibilityLabel("Aggiungi cane")
            }
        }
        .sheet(item: $editingDog) { dog in DogEditorView(dog: dog) }
        .sheet(isPresented: $showNewEditor) { DogEditorView(dog: nil) }
    }

    private func dogPhoto(filename: String?) -> some View {
        Group {
            if let filename, let image = FileStorageService.shared.photoImage(filename: filename) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "pawprint.fill")
                    .font(.title3)
                    .foregroundStyle(UCPColor.yellow)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(UCPColor.cardIcon)
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(Circle())
    }
}

// MARK: - Editor cane
struct DogEditorView: View {
    let dog: DogProfile?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var operators: [OperatorProfile]

    @State private var name = ""
    @State private var breed = ""
    @State private var identificationNumber = ""
    @State private var microchip = ""
    @State private var specialization: DogSpecialization = .superficie
    @State private var handlerID: UUID?
    @State private var notes = ""
    @State private var isActive = false
    @State private var photoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var existingPhotoFilename: String?
    @State private var validationError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    UCPCard {
                        VStack(spacing: 16) {
                            photoPickerRow
                            UCPFormField(systemImage: "pawprint.fill", title: "Nome",
                                         placeholder: "Inserisci il nome del cane", text: $name)
                            UCPFormField(systemImage: "text.badge.star", title: "Razza",
                                         placeholder: "Es. Pastore Belga Malinois", text: $breed)
                            UCPFormField(systemImage: "number", title: "Numero identificativo",
                                         placeholder: "Inserisci l'identificativo", text: $identificationNumber)
                            UCPFormField(systemImage: "cpu", title: "Microchip",
                                         placeholder: "Inserisci il microchip", text: $microchip)
                            HStack(alignment: .top, spacing: 12) {
                                UCPIconChip(systemImage: "target")
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Specializzazione")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(UCPColor.textDark)
                                    Picker("Specializzazione", selection: $specialization) {
                                        ForEach(DogSpecialization.allCases) { spec in
                                            Text(spec.labelIT).tag(spec)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(UCPColor.navy)
                                }
                                Spacer()
                            }
                            HStack(alignment: .top, spacing: 12) {
                                UCPIconChip(systemImage: "person.fill")
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Conduttore")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(UCPColor.textDark)
                                    Picker("Conduttore", selection: $handlerID) {
                                        Text("Nessun conduttore").tag(UUID?.none)
                                        ForEach(operators) { op in
                                            Text(op.fullName).tag(UUID?.some(op.id))
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(UCPColor.navy)
                                }
                                Spacer()
                            }
                            UCPFormField(systemImage: "note.text", title: "Note",
                                         placeholder: "Note sul cane", text: $notes)
                            Toggle(isOn: $isActive) {
                                Label("Cane attivo (predefinito)", systemImage: "checkmark.seal.fill")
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

                    UCPPrimaryButton(title: "Salva cane", systemImage: "checkmark") { save() }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle(dog == nil ? "Nuovo cane" : "Modifica cane")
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
            .onChange(of: photoItem) {
                Task {
                    if let data = try? await photoItem?.loadTransferable(type: Data.self) {
                        photoData = data
                    }
                }
            }
        }
    }

    private var photoPickerRow: some View {
        HStack(spacing: 14) {
            Group {
                if let photoData, let image = UIImage(data: photoData) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else if let existingPhotoFilename,
                          let image = FileStorageService.shared.photoImage(filename: existingPhotoFilename) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: "pawprint.fill")
                        .font(.title)
                        .foregroundStyle(UCPColor.yellow)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(UCPColor.cardIcon)
                }
            }
            .frame(width: 72, height: 72)
            .clipShape(Circle())

            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Scegli foto", systemImage: "photo")
                    .font(.subheadline.weight(.semibold))
            }
            Spacer()
        }
    }

    private func load() {
        guard let dog else { return }
        name = dog.name
        breed = dog.breed
        identificationNumber = dog.identificationNumber
        microchip = dog.microchip
        specialization = dog.specialization
        handlerID = dog.handlerID
        notes = dog.notes
        isActive = dog.isActive
        existingPhotoFilename = dog.photoFilename
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            validationError = "Inserisci il nome del cane"
            return
        }
        var photoFilename = existingPhotoFilename
        if let photoData {
            let jpeg = UIImage(data: photoData)?.jpegData(compressionQuality: 0.8) ?? photoData
            photoFilename = FileStorageService.shared.savePhoto(jpeg)
        }
        if isActive {
            let descriptor = FetchDescriptor<DogProfile>()
            if let all = try? context.fetch(descriptor) {
                for other in all { other.isActive = false }
            }
        }
        if let dog {
            dog.name = name
            dog.breed = breed
            dog.identificationNumber = identificationNumber
            dog.microchip = microchip
            dog.specialization = specialization
            dog.handlerID = handlerID
            dog.notes = notes
            dog.isActive = isActive
            dog.photoFilename = photoFilename
        } else {
            let newDog = DogProfile(name: name,
                                    breed: breed,
                                    identificationNumber: identificationNumber,
                                    microchip: microchip,
                                    specialization: specialization,
                                    photoFilename: photoFilename,
                                    handlerID: handlerID,
                                    notes: notes,
                                    isActive: isActive)
            context.insert(newDog)
        }
        try? context.save()
        dismiss()
    }
}
