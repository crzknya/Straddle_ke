import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: SessionStore
    @State private var shareItem: ShareItem?
    @State private var message: String?
    @State private var confirmDeleteAll = false
    @State private var convertCurrency = "EUR"
    @State private var convertRate: Decimal?
    @State private var confirmConvert = false
    @State private var newVenue = ""

    var body: some View {
        Form {
            backupSection
            importSection
            venuesSection
            currencySection
            convertSection
            aboutSection
        }
        .scrollContentBackground(.hidden)
        .background(StraddleTheme.background)
        .confirmationDialog("Mark \(store.usdSessionCount) USD sessions as \(convertCurrency) at 1 USD = \(convertRate.map(AmountParser.editableText) ?? "?")?",
                            isPresented: $confirmConvert, titleVisibility: .visible) {
            Button("Convert") {
                do {
                    try store.assignCurrencyToUSDSessions(convertCurrency, rate: convertRate ?? 0)
                    message = "Done. Statistics are now converted to USD."
                } catch { message = error.localizedDescription }
            }
        }
        .confirmationDialog("Delete all \(store.sessions.count) sessions? Make a backup first.", isPresented: $confirmDeleteAll, titleVisibility: .visible) {
            Button("Delete all", role: .destructive) { try? store.deleteAllSessions() }
        }
        .navigationTitle("Settings")
        .sheet(item: $shareItem) { item in
            ActivityView(items: [item.url]).presentationDetents([.medium, .large])
        }
        .alert("Straddle", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }

    // MARK: Backup

    private var backupSection: some View {
        Section {
            HStack {
                Label("Last backup", systemImage: "clock.arrow.circlepath")
                Spacer()
                Text(lastBackupText).foregroundStyle(backupIsStale ? StraddleTheme.negative : StraddleTheme.secondaryText)
            }
            Button {
                saveBackupToFiles()
            } label: {
                Label("Save backup to Files…", systemImage: "folder.badge.plus")
            }
            Button {
                share(data: { try store.backupData() }, name: SessionStore.backupFileName(), markBackup: true)
            } label: {
                Label("Share backup (Telegram, Mail, AirDrop)…", systemImage: "square.and.arrow.up")
            }
            Button {
                share(data: { store.csvData() }, name: "Straddle-sessions.csv", markBackup: false)
            } label: {
                Label("Export CSV for spreadsheets", systemImage: "tablecells")
            }
        } header: {
            Text("Backup")
        } footer: {
            Text("Deleting the app deletes its data. Before reinstalling, save a backup to Files (e.g. iCloud Drive or “On My iPhone”, outside the Straddle folder), then use Import after installing. Installing a new build over the old one keeps your data.")
        }
    }

    private func share(data: () throws -> Data, name: String, markBackup: Bool) {
        do {
            let url = try writeTemporaryFile(try data(), name: name)
            if markBackup { store.markBackedUp() }
            shareItem = ShareItem(url: url)
        } catch {
            message = error.localizedDescription
        }
    }

    private func saveBackupToFiles() {
        do {
            let url = try writeTemporaryFile(try store.backupData(), name: SessionStore.backupFileName())
            let count = store.sessions.count
            DocumentPicker.export(url) {
                store.markBackedUp()
                message = "Backup saved: \(count) sessions."
            }
        } catch {
            message = "Backup failed: \(error.localizedDescription)"
        }
    }

    private func writeTemporaryFile(_ data: Data, name: String) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Share", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        return url
    }

    private var lastBackupText: String {
        guard let date = store.preferences.lastBackupAt else { return "Never" }
        return date.formatted(.relative(presentation: .named))
    }

    private var backupIsStale: Bool {
        guard !store.sessions.isEmpty else { return false }
        guard let date = store.preferences.lastBackupAt else { return true }
        return Date.now.timeIntervalSince(date) > 14 * 24 * 3600
    }

    // MARK: Import

    private var importSection: some View {
        Section {
            Button {
                DocumentPicker.pickFile(types: [.json, .plainText, .data]) { url in
                    store.openIncomingFile(url)
                }
            } label: {
                Label("Import backup…", systemImage: "square.and.arrow.down")
            }
        } header: {
            Text("Restore")
        } footer: {
            Text("Accepts Straddle backups and old sessions.json files. You can also open a backup from the Files app: Share → Straddle. Merge keeps everything and never creates duplicates.")
        }
    }

    // MARK: Venues

    private var venuesSection: some View {
        Section {
            ForEach(store.venueOptions, id: \.self) { venue in
                Text(venue)
            }
            .onDelete { offsets in
                let list = store.venueOptions
                for index in offsets { store.removeVenue(list[index]) }
            }
            HStack {
                TextField("Add venue", text: $newVenue).textInputAutocapitalization(.words)
                Button("Add") {
                    store.rememberVenue(newVenue)
                    newVenue = ""
                }
                .disabled(newVenue.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        } header: {
            Text("Venues")
        } footer: {
            Text("These appear in the dropdown when you start a session. New venues are added automatically. Swipe left to remove one from the list (past sessions are not changed).")
        }
    }

    // MARK: Currency

    private var currencySection: some View {
        Section {
            Picker("Default game currency", selection: Binding(
                get: { store.preferences.defaultCurrency },
                set: { code in store.updatePreferences { $0.defaultCurrency = code } }
            )) {
                ForEach(Currency.all, id: \.self) { Text(Currency.label($0)).tag($0) }
            }
            .pickerStyle(.navigationLink)

            ForEach(store.preferences.rates.keys.sorted(), id: \.self) { code in
                HStack {
                    Text("1 USD")
                    Spacer()
                    Text((store.preferences.rates[code] ?? 0).currencyText(code)).monospacedDigit()
                }
            }
            .onDelete { offsets in
                let codes = store.preferences.rates.keys.sorted()
                store.updatePreferences { prefs in
                    for index in offsets { prefs.rates.removeValue(forKey: codes[index]) }
                }
            }
        } header: {
            Text("Currency")
        } footer: {
            Text("All statistics are shown in US dollars. Each session keeps its own currency and the rate you entered, so later rate changes don’t rewrite history. Saved rates are pre-filled for new sessions.")
        }
    }

    // MARK: Old sessions

    @ViewBuilder private var convertSection: some View {
        if store.usdSessionCount > 0 {
            Section {
                CurrencyRateFields(currency: $convertCurrency, rate: $convertRate)
                Button("Mark \(store.usdSessionCount) USD sessions as \(convertCurrency)") { confirmConvert = true }
                    .disabled(convertCurrency == Currency.base || (convertRate ?? 0) <= 0)
            } header: {
                Text("Sessions recorded in local currency")
            } footer: {
                Text("Older versions showed the phone’s local currency, so earlier sessions may have been entered in a local currency but are now treated as dollars. This keeps the amounts and records them as the chosen currency at this rate. A single session can also be fixed via Edit.")
            }
        }
    }

    // MARK: About

    /// "1.2.27 (build 27)" — the build number is the GitHub Actions run that produced the IPA.
    private var appVersionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        guard let build = info?["CFBundleVersion"] as? String, !build.isEmpty else { return version }
        return "\(version) (build \(build))"
    }

    private var aboutSection: some View {
        Section {
            HStack { Text("Sessions"); Spacer(); Text("\(store.sessions.count)").foregroundStyle(StraddleTheme.secondaryText) }
            HStack {
                Text("Version")
                Spacer()
                Text(appVersionText).foregroundStyle(StraddleTheme.secondaryText)
            }
            Button("Delete all sessions", role: .destructive) { confirmDeleteAll = true }
                .disabled(store.sessions.isEmpty)
        } header: {
            Text("Data")
        } footer: {
            Text("Data is stored on this iPhone in Files → On My iPhone → Straddle → sessions.json.")
        }
    }
}
