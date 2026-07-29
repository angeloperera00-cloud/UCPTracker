import SwiftUI
import PhotosUI

/// Aggiunta di una segnalazione / punto di interesse durante la ricerca.
struct AddPOIView: View {
    @Environment(TrackingSession.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var category: POICategory = .indizio
    @State private var title = ""
    @State private var descriptionText = ""
    @State private var writtenNote = ""
    @State private var priority: POIPriority = .media
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var photoDataList: [Data] = []
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    UCPCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Categoria")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(UCPColor.textDark)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(POICategory.allCases) { item in
                                    Button {
                                        category = item
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: item.systemImage)
                                                .font(.subheadline.weight(.bold))
                                            Text(item.labelIT)
                                                .font(.footnote.weight(.semibold))
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                                .minimumScaleFactor(0.8)
                                            Spacer(minLength: 0)
                                        }
                                        .foregroundStyle(category == item ? .white : UCPColor.textDark)
                                        .padding(10)
                                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                                        .background(category == item ? item.color : Color(.systemGray6))
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                }
                            }
                        }
                    }

                    UCPCard {
                        VStack(spacing: 16) {
                            UCPFormField(systemImage: "textformat", title: "Titolo",
                                         placeholder: "Inserisci il titolo", text: $title)
                            UCPFormField(systemImage: "text.alignleft", title: "Descrizione",
                                         placeholder: "Descrizione della segnalazione", text: $descriptionText)
                            UCPFormField(systemImage: "note.text", title: "Nota scritta",
                                         placeholder: "Nota aggiuntiva", text: $writtenNote)

                            HStack(alignment: .top, spacing: 12) {
                                UCPIconChip(systemImage: "exclamationmark.circle")
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Priorità")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(UCPColor.textDark)
                                    Picker("Priorità", selection: $priority) {
                                        ForEach(POIPriority.allCases) { p in
                                            Text(p.labelIT).tag(p)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                }
                            }

                            HStack(alignment: .top, spacing: 12) {
                                UCPIconChip(systemImage: "camera.fill")
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Fotografie")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(UCPColor.textDark)
                                    PhotosPicker(selection: $photoItems, maxSelectionCount: 4, matching: .images) {
                                        Label(photoDataList.isEmpty ? "Aggiungi foto" : "Foto selezionate: \(photoDataList.count)",
                                              systemImage: "photo.on.rectangle.angled")
                                            .font(.subheadline.weight(.semibold))
                                            .padding(12)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(Color(.systemGray6))
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                    if !photoDataList.isEmpty {
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 8) {
                                                ForEach(Array(photoDataList.enumerated()), id: \.offset) { _, data in
                                                    if let image = UIImage(data: data) {
                                                        Image(uiImage: image)
                                                            .resizable()
                                                            .scaledToFill()
                                                            .frame(width: 72, height: 72)
                                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            UCPInfoRow(systemImage: "location.fill",
                                       title: "Coordinate attuali",
                                       value: coordinateText)
                            UCPInfoRow(systemImage: "calendar.badge.clock",
                                       title: "Data e ora",
                                       value: UCPFormatters.dateTime(Date()))
                            UCPInfoRow(systemImage: "person.fill",
                                       title: "Operatore",
                                       value: session.operation?.handlerName ?? "—")
                        }
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(UCPColor.red)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    UCPPrimaryButton(title: "Salva segnalazione", systemImage: "checkmark") {
                        save()
                    }
                }
                .padding(16)
            }
            .ucpBackground()
            .navigationTitle("Aggiungi segnalazione")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(UCPColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
            .onChange(of: photoItems) {
                Task {
                    var loaded: [Data] = []
                    for item in photoItems {
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            loaded.append(data)
                        }
                    }
                    photoDataList = loaded
                }
            }
        }
    }

    private var coordinateText: String {
        guard let coordinate = session.currentLocation else { return "Posizione non disponibile" }
        return String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude)
    }

    private func save() {
        guard let coordinate = session.currentLocation else {
            errorMessage = "Posizione attuale non disponibile"
            return
        }
        var filenames: [String] = []
        for data in photoDataList {
            let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.8) ?? data
            if let filename = FileStorageService.shared.savePhoto(jpeg) {
                filenames.append(filename)
            }
        }
        let poi = PointOfInterest(title: title,
                                  category: category,
                                  descriptionText: descriptionText,
                                  latitude: coordinate.latitude,
                                  longitude: coordinate.longitude,
                                  photoFilenames: filenames,
                                  writtenNote: writtenNote,
                                  priority: priority,
                                  operatorName: session.operation?.handlerName ?? "")
        session.addPOI(poi)
        dismiss()
    }
}
