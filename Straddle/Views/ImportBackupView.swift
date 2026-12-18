import SwiftUI

/// Окно импорта бэкапа: что в файле и что с ним сделать.
/// Открывается из Настроек (Import backup…) или через «Поделиться → Straddle» в «Файлах».
struct ImportBackupView: View {
    @EnvironmentObject private var store: SessionStore
    @Environment(\.dismiss) private var dismiss
    let preview: ImportPreview

    @State private var confirmReplace = false
    @State private var resultCount: Int?
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            Form {
                if let resultCount {
                    Section {
                        Label("Import complete", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(StraddleTheme.positive)
                        Text("You now have \(resultCount) sessions.")
                            .foregroundStyle(StraddleTheme.secondaryText)
                    }
                } else {
                    fileSection
                    actionSection
                }
            }
            .scrollContentBackground(.hidden)
            .background(StraddleTheme.background)
            .navigationTitle("Import backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(resultCount == nil ? "Cancel" : "Done") { dismiss() }
                }
            }
            .confirmationDialog("Replace all \(store.sessions.count) current sessions with the file’s \(preview.sessions.count)?",
                                isPresented: $confirmReplace, titleVisibility: .visible) {
                Button("Replace all", role: .destructive) { apply(replace: true) }
            }
            .alert("Import failed", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
                Button("OK") { errorText = nil }
            } message: {
                Text(errorText ?? "")
            }
        }
    }

    private var fileSection: some View {
        Section {
            Text(preview.fileName)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
            row("Sessions in file", "\(preview.sessions.count)")
            row("New", "\(preview.newCount)")
            row("Updated", "\(preview.updatedCount)")
            if preview.skipped > 0 {
                Text("\(preview.skipped) damaged entries will be skipped.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if preview.liveSession != nil && store.liveSession == nil {
                Text("Includes a live session in progress.")
                    .font(.caption)
                    .foregroundStyle(StraddleTheme.cyan)
            }
        } header: {
            Text("File")
        } footer: {
            Text("You currently have \(store.sessions.count) sessions.")
        }
    }

    private var actionSection: some View {
        Section {
            Button {
                apply(replace: false)
            } label: {
                Label("Merge with current data", systemImage: "arrow.triangle.merge")
            }
            Button(role: .destructive) {
                confirmReplace = true
            } label: {
                Label("Replace all current data", systemImage: "arrow.counterclockwise")
            }
        } footer: {
            Text("Merge keeps everything and never creates duplicates.")
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(StraddleTheme.secondaryText)
        }
    }

    private func apply(replace: Bool) {
        do {
            try store.applyImport(preview, replace: replace)
            resultCount = store.sessions.count
        } catch {
            errorText = error.localizedDescription
        }
    }
}
