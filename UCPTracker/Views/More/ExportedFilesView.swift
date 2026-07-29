import SwiftUI
import SwiftData

/// Elenco dei file esportati: condivisione, rinomina, eliminazione, rigenerazione.
struct ExportedFilesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ExportedFileRecord.createdAt, order: .reverse)
    private var records: [ExportedFileRecord]
    @Query private var operations: [SearchOperation]

    @State private var exportVM = ExportViewModel()
    @State private var recordToRename: ExportedFileRecord?
    @State private var newFilename = ""
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if records.isEmpty {
                    emptyCard(text: "Nessun file esportato. Esporta un'operazione dalle Tracce o al termine di una ricerca.")
                }
                ForEach(records) { record in
                    fileCard(record)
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
            }
            .padding(16)
        }
        .ucpBackground()
        .navigationTitle("File esportati")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(UCPColor.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .alert("Rinomina file",
               isPresented: Binding(get: { recordToRename != nil },
                                    set: { if !$0 { recordToRename = nil } })) {
            TextField("Nuovo nome", text: $newFilename)
            Button("Rinomina") { performRename() }
            Button("Annulla", role: .cancel) { recordToRename = nil }
        } message: {
            Text("L'estensione del file verrà mantenuta.")
        }
    }

    private func fileCard(_ record: ExportedFileRecord) -> some View {
        UCPCard(padding: 14) {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Text(record.format.labelIT)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(UCPColor.navy)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(record.filename)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(UCPColor.textDark)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text("\(record.operationName.isEmpty ? "Operazione" : record.operationName) · \(UCPFormatters.dateTime(record.createdAt)) · \(UCPFormatters.fileSize(record.fileSize))")
                            .font(.caption)
                            .foregroundStyle(UCPColor.textMuted)
                            .lineLimit(1)
                    }
                    Spacer()
                }
                HStack(spacing: 8) {
                    if let url = FileStorageService.shared.exportURL(filename: record.filename) {
                        ShareLink(item: url) {
                            actionLabel("Condividi", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        Button {
                            recreate(record)
                        } label: {
                            actionLabel("Rigenera", systemImage: "arrow.clockwise")
                        }
                    }
                    Button {
                        newFilename = (record.filename as NSString).deletingPathExtension
                        recordToRename = record
                    } label: {
                        actionLabel("Rinomina", systemImage: "pencil")
                    }
                    Button {
                        delete(record)
                    } label: {
                        actionLabel("Elimina", systemImage: "trash", color: UCPColor.red)
                    }
                }
            }
        }
    }

    private func actionLabel(_ title: String, systemImage: String, color: Color = UCPColor.navy) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.caption.weight(.bold))
            Text(title)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 36)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func performRename() {
        guard let record = recordToRename else { return }
        let trimmed = newFilename.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { recordToRename = nil; return }
        let target = "\(trimmed).\(record.format.fileExtension)"
        do {
            _ = try FileStorageService.shared.renameExport(from: record.filename, to: target)
            record.filename = target
            try? context.save()
            errorMessage = nil
        } catch {
            errorMessage = "Impossibile rinominare il file"
        }
        recordToRename = nil
    }

    private func delete(_ record: ExportedFileRecord) {
        FileStorageService.shared.deleteExport(filename: record.filename)
        context.delete(record)
        try? context.save()
    }

    private func recreate(_ record: ExportedFileRecord) {
        guard let operation = operations.first(where: { $0.id == record.operationID }) else {
            errorMessage = "L'operazione originale non esiste più"
            return
        }
        exportVM.export(operation: operation, format: record.format, context: context)
        errorMessage = exportVM.errorMessage
    }
}
