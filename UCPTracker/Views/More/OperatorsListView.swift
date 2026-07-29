import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Elenco operatori
struct OperatorsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \OperatorProfile.lastName) private var operators: [OperatorProfile]
    @State private var editingOperator: OperatorProfile?
    @State private var showNewEditor = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if operators.isEmpty {
                    emptyCard(text: "Nessun operatore registrato. Aggiungi il primo operatore per iniziare.")
                }
                ForEach(operators) { profile in
                    Button { editingOperator = profile } label: {
                        UCPCard(padding: 14) {
                            HStack(spacing: 12) {
                                personPhoto(filename: profile.photoFilename)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(profile.fullName.isEmpty ? "Senza nome" : profile.fullName)
                                        .font(.headline)
                                        .foregroundStyle(UCPColor.textDark)
                                    Text(profile.operatorCode.isEmpty ? profile.role : "ID: \(profile.operatorCode) · \(profile.role)")
                                        .font(.subheadline)
                                        .foregroundStyle(UCPColor.textMuted)
                                }
                                Spacer()
                                if profile.isActive {
                                    UCPStatusBadge(text: "Attivo", color: UCPColor.green)
                                }
                            }
                        }
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            context.delete(profile)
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
        .navigationTitle("Operatori")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showNewEditor = true } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(.white)
                }
                .accessibilityLabel("Aggiungi operatore")
            }
        }
        .sheet(item: $editingOperator) { profile in
            OperatorEditorView(profile: profile)
        }
        .sheet(isPresented: $showNewEditor) {
            OperatorEditorView(profile: nil)
        }
    }
}

// MARK: - Editor operatore
struct OperatorEditorView: View {
    let profile: OperatorProfile?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var operatorCode = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var role = "Conduttore"
    @State private var isActive = false
    @State private var photoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var existingPhotoFilename: String?
    @State private var validationError: String?

    private let roles = ["Conduttore", "Operatore", "Coordinatore", "Logista", "Sanitario"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    UCPCard {
                        VStack(spacing: 16) {
                            photoPickerRow
                            UCPFormField(systemImage: "person.fill", title: "Nome",
                                         placeholder: "Inserisci il nome", text: $firstName)
                            UCPFormField(systemImage: "person.fill", title: "Cognome",
                                         placeholder: "Inserisci il cognome", text: $lastName)
                            UCPFormField(systemImage: "number", title: "ID operatore",
                                         placeholder: "Es. 2478", text: $operatorCode)
                            UCPFormField(systemImage: "phone.fill", title: "Telefono",
                                         placeholder: "Inserisci il telefono", text: $phone, keyboard: .phonePad)
                            UCPFormField(systemImage: "envelope.fill", title: "Email",
                                         placeholder: "Inserisci l'email", text: $email, keyboard: .emailAddress)
                            HStack(alignment: .top, spacing: 12) {
                                UCPIconChip(systemImage: "briefcase.fill")
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Ruolo")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(UCPColor.textDark)
                                    Picker("Ruolo", selection: $role) {
                                        ForEach(roles, id: \.self) { Text($0).tag($0) }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(UCPColor.navy)
                                }
                                Spacer()
                            }
                            Toggle(isOn: $isActive) {
                                Label("Operatore attivo (predefinito)", systemImage: "checkmark.seal.fill")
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

                    UCPPrimaryButton(title: "Salva operatore", systemImage: "checkmark") { save() }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle(profile == nil ? "Nuovo operatore" : "Modifica operatore")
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
                    Image(systemName: "person.fill")
                        .font(.title)
                        .foregroundStyle(UCPColor.navy)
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
        guard let profile else { return }
        firstName = profile.firstName
        lastName = profile.lastName
        operatorCode = profile.operatorCode
        phone = profile.phone
        email = profile.email
        role = profile.role
        isActive = profile.isActive
        existingPhotoFilename = profile.photoFilename
    }

    private func save() {
        guard !firstName.trimmingCharacters(in: .whitespaces).isEmpty ||
              !lastName.trimmingCharacters(in: .whitespaces).isEmpty else {
            validationError = "Inserisci almeno il nome o il cognome"
            return
        }
        var photoFilename = existingPhotoFilename
        if let photoData {
            let jpeg = UIImage(data: photoData)?.jpegData(compressionQuality: 0.8) ?? photoData
            photoFilename = FileStorageService.shared.savePhoto(jpeg)
        }
        if isActive {
            let descriptor = FetchDescriptor<OperatorProfile>()
            if let all = try? context.fetch(descriptor) {
                for other in all { other.isActive = false }
            }
        }
        if let profile {
            profile.firstName = firstName
            profile.lastName = lastName
            profile.operatorCode = operatorCode
            profile.phone = phone
            profile.email = email
            profile.role = role
            profile.isActive = isActive
            profile.photoFilename = photoFilename
        } else {
            let newProfile = OperatorProfile(firstName: firstName,
                                             lastName: lastName,
                                             operatorCode: operatorCode,
                                             phone: phone,
                                             email: email,
                                             role: role,
                                             photoFilename: photoFilename,
                                             isActive: isActive)
            context.insert(newProfile)
        }
        try? context.save()
        dismiss()
    }
}

// MARK: - Helper condivisi
func personPhoto(filename: String?) -> some View {
    Group {
        if let filename, let image = FileStorageService.shared.photoImage(filename: filename) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            Image(systemName: "person.fill")
                .font(.title3)
                .foregroundStyle(UCPColor.navy)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(UCPColor.cardIcon)
        }
    }
    .frame(width: 52, height: 52)
    .clipShape(Circle())
}

func emptyCard(text: String) -> some View {
    UCPCard {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(UCPColor.textMuted)
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)
    }
}
