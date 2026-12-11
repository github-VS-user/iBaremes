import SwiftUI
import Combine

struct HistoryRecord: Identifiable, Codable {
    var id = UUID()
    var date = Date()
    var title: String
    var kind: String
    var payload: Data
    var summary: String
}

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var records: [HistoryRecord] = []
    @Published var errorMessage: String?

    private let fileURL: URL
    private var writesAllowed = true

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultURL()
        load()
    }

    private static func defaultURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("iBaremes", isDirectory: true).appendingPathComponent("history.json")
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            records = try JSONDecoder().decode([HistoryRecord].self, from: data)
        } catch {
            writesAllowed = false
            errorMessage = "Your saved history could not be read. It has been left untouched so nothing is overwritten."
        }
    }

    private func persist(_ newRecords: [HistoryRecord]) -> Bool {
        guard writesAllowed else {
            errorMessage = "History is read-only because the existing file could not be read."
            return false
        }
        do {
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(newRecords)
            try data.write(to: fileURL, options: .atomic)
            return true
        } catch {
            errorMessage = "This calculation could not be saved: \(error.localizedDescription)"
            return false
        }
    }

    func save(_ record: HistoryRecord) {
        let updated = ([record] + records).sorted { $0.date > $1.date }
        if persist(updated) { records = updated }
    }

    func delete(id: UUID) {
        let updated = records.filter { $0.id != id }
        if persist(updated) { records = updated }
    }

    func rename(id: UUID, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var updated = records
        guard let index = updated.firstIndex(where: { $0.id == id }) else { return }
        updated[index].title = trimmed
        if persist(updated) { records = updated }
    }

    func clear() {
        if persist([]) { records = [] }
    }
}

struct HistoryView: View {
    @ObservedObject var store: HistoryStore
    @ObservedObject var settings: AppSettings
    var dateStyle: DateFormatter.Style = .medium
    var locale: Locale = .autoupdatingCurrent
    var onOpen: (HistoryRecord) -> Void

    @State private var renaming: HistoryRecord?
    @State private var renameText = ""
    @State private var pendingDelete: HistoryRecord?
    @State private var confirmClear = false

    var body: some View {
        Group {
            if store.records.isEmpty {
                ContentUnavailableView {
                    Label(settings.t("No saved calculations"), systemImage: "clock.arrow.circlepath")
                        .foregroundStyle(Brand.ink)
                } description: {
                    Text(settings.t("Save an average or a target plan and it appears here."))
                        .foregroundStyle(Brand.secondaryInk)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .appBackground()
            } else {
                List {
                    Section {
                        ForEach(store.records) { record in
                            Button { onOpen(record) } label: { row(record) }
                                .buttonStyle(.plain)
                                .listRowBackground(Brand.surface)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) { pendingDelete = record } label: {
                                        Label(settings.t("Delete"), systemImage: "trash")
                                    }
                                    Button { renaming = record; renameText = record.title } label: {
                                        Label(settings.t("Rename"), systemImage: "pencil")
                                    }
                                    .tint(Brand.accent)
                                }
                                .contextMenu {
                                    Button { renaming = record; renameText = record.title } label: { Label(settings.t("Rename"), systemImage: "pencil") }
                                    ShareLink(item: shareText(record)) { Label(settings.t("Share"), systemImage: "square.and.arrow.up") }
                                    Button(role: .destructive) { pendingDelete = record } label: { Label(settings.t("Delete"), systemImage: "trash") }
                                }
                        }
                    } header: {
                        Text(store.records.count == 1 ? settings.t("1 saved calculation") : "\(store.records.count) saved calculations")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Brand.secondaryInk)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .appBackground()
            }
        }
        .navigationTitle(settings.t("History"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !store.records.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button(role: .destructive) { confirmClear = true } label: {
                            Label(settings.t("Clear history"), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .alert(settings.t("Rename calculation"), isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField(settings.t("Name"), text: $renameText)
            Button(settings.t("Save")) { if let record = renaming { store.rename(id: record.id, to: renameText) }; renaming = nil }
            Button(settings.t("Cancel"), role: .cancel) { renaming = nil }
        }
        .alert(settings.t("Delete this calculation?"), isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })) {
            Button(settings.t("Delete"), role: .destructive) { if let record = pendingDelete { store.delete(id: record.id) }; pendingDelete = nil }
            Button(settings.t("Cancel"), role: .cancel) { pendingDelete = nil }
        } message: { Text(settings.t("This cannot be undone.")) }
        .alert(settings.t("Clear all history?"), isPresented: $confirmClear) {
            Button(settings.t("Clear history"), role: .destructive) { store.clear() }
            Button(settings.t("Cancel"), role: .cancel) { }
        } message: { Text(settings.t("Every saved calculation will be removed from this device.")) }
        .alert(settings.t("History problem"), isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
            Button(settings.t("OK"), role: .cancel) { store.errorMessage = nil }
        } message: { Text(settings.localizedIssue(store.errorMessage)) }
    }

    private func row(_ record: HistoryRecord) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(.system(.body, weight: .semibold))
                    .foregroundStyle(Brand.ink)
                    .lineLimit(1)
                Text(record.summary)
                    .font(.subheadline)
                    .foregroundStyle(Brand.secondaryInk)
                    .lineLimit(2)
                Text("\(record.kind == "target" ? settings.t("Target plan") : settings.t("Average")) · \(record.date.formatted(date: dateStyle == .long ? .long : .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(Brand.secondaryInk.opacity(0.85))
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Brand.secondaryInk.opacity(0.5))
                .padding(.top, 4)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var dateFormat: Date.FormatStyle {
        switch dateStyle {
        case .short: return .dateTime.day().month(.twoDigits).year()
        case .long: return .dateTime.day().month(.wide).year()
        default: return .dateTime.day().month(.abbreviated).year()
        }
    }

    private func shareText(_ record: HistoryRecord) -> String {
        "\(record.title)\n\(record.summary)\n\(record.date.formatted(date: dateStyle == .long ? .long : .abbreviated, time: .omitted))"
    }
}
