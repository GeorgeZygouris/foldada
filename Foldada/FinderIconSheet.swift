import SwiftUI

struct FinderIconSheet: View {
    enum Content: Identifiable {
        case apply(CGImage, [URL])
        case assign([URL], LibraryModel)
        case history

        var id: String {
            switch self {
            case .apply: "apply"
            case .assign: "assign"
            case .history: "history"
            }
        }
    }

    private struct Sample: Hashable {
        let source: LibraryImage?
        let isDirectory: Bool
    }

    /// One change, or several that were made together.
    private struct HistoryEntry: Identifiable {
        var changes: [FinderIconChange]

        var id: UUID { changes[0].id }
        var name: String { changes.count > 1 ? changes[0].batch?.name ?? "" : changes[0].name }
        var recoverable: [FinderIconChange] { changes.filter(\.status.canRecover) }
        var status: FinderIconChange.Status {
            changes.first { $0.status == .pending }?.status ?? recoverable.first?.status ?? changes[0].status
        }
    }

    let content: Content

    @Environment(\.dismiss) private var dismiss
    @State private var targets: [FinderIconTarget] = []
    @State private var assigned: [UUID: LibraryImage] = [:]
    @State private var icons: [LibrarySection]?
    @State private var choosingIcon: UUID?
    @State private var addingItems = false
    @State private var changes: [HistoryEntry] = []
    @State private var results: [UUID: String] = [:]
    @State private var applied: [UUID: FinderIconChange] = [:]
    @State private var restoring: HistoryEntry?
    @State private var error: String?
    @State private var busy = true
    @State private var stopRequested = false
    @State private var canRestoreWallpaper = false
    @State private var wallpaperRestored = false

    private var eligible: [FinderIconTarget] {
        var seen = Set<FinderItemIdentity>()
        return targets.filter { target in
            guard let identity = target.identity else { return false }
            return seen.insert(identity).inserted
        }
    }

    private var ready: [FinderIconTarget] {
        if case .assign = content { eligible.filter { assigned[$0.id] != nil } } else { eligible }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                switch content {
                case .apply(let image, _):
                    Image(image, scale: 1, label: Text("Icon to apply")).resizable().frame(width: 42, height: 42)
                    Text("Put Icon on Folder or File").font(.headline)
                case .assign:
                    Text("Different Icon for Each Item").font(.headline)
                case .history:
                    Text("Restore").font(.headline)
                }
                Spacer()
                if case .assign = content, results.isEmpty {
                    Button("Add Items…") { addingItems = true }
                        .disabled(busy)
                }
            }
            .padding(18)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch content {
                    case .apply:
                        Text("You can undo this at any time. Items with a custom icon from another source are skipped.")
                            .foregroundStyle(.secondary)
                        ForEach(targets) { row($0, library: nil) }
                    case .assign(_, let library):
                        Text("Choose an icon for each item. Items without one stay as they are. You can undo this at any time.")
                            .foregroundStyle(.secondary)
                        ForEach(targets) { row($0, library: library) }
                    case .history:
                        wallpaperRow
                        Divider()
                        HStack {
                            Text("Icons").font(.title3.weight(.semibold))
                            Spacer()
                            if changes.filter({ !$0.recoverable.isEmpty }).count > 1 {
                                Button("Restore All Icons…") {
                                    restoring = HistoryEntry(changes: changes.flatMap(\.recoverable))
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(busy)
                            }
                        }
                        if changes.isEmpty && !busy {
                            Text("No Finder icon changes yet.").foregroundStyle(.secondary)
                        }
                        ForEach(changes) { change in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(change.name).fontWeight(.medium)
                                    if change.changes.count > 1 { Text("\(change.changes.count) items") }
                                    Text(change.changes[0].date, format: .dateTime.month().day().hour().minute())
                                    Text(change.status.label).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if !change.recoverable.isEmpty {
                                    Button(change.status == .applied ? "Restore…" : "Check Recovery…") { restoring = change }
                                        .disabled(busy)
                                }
                            }
                            Divider()
                        }
                    }
                    if busy { ProgressView().controlSize(.small) }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            HStack {
                Spacer()
                if busy && !targets.isEmpty {
                    Button("Cancel Remaining") { stopRequested = true }
                        .disabled(stopRequested)
                }
                if canApply {
                    Button("Cancel") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .disabled(busy)
                    Button("Apply Icon", action: apply)
                        .buttonStyle(.borderedProminent)
                        .disabled(ready.isEmpty || busy)
                } else {
                    if !applied.isEmpty {
                        Button(applied.count == 1 ? "Undo" : "Undo All") { applied.keys.forEach(undo) }
                            .disabled(busy)
                    }
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .buttonStyle(.borderedProminent)
                        .disabled(busy)
                }
            }
            .padding(18)
        }
        .frame(width: 560, height: 410)
        .interactiveDismissDisabled(busy)
        .task {
            switch content {
            case .apply(_, let urls), .assign(let urls, _): add(urls)
            case .history:
                refreshWallpaper()
                loadHistory()
            }
            busy = false
            if case .assign(_, let library) = content {
                icons = await library.iconSections()
            }
        }
        .fileImporter(
            isPresented: $addingItems, allowedContentTypes: [.folder, .data], allowsMultipleSelection: true
        ) { selection in
            do {
                add(try selection.get())
            } catch {
                self.error = error.localizedDescription
            }
        }
        .alert("Restore original Finder icon?", isPresented: Binding(
            get: { restoring != nil },
            set: { if !$0 { restoring = nil } }
        ), presenting: restoring) { change in
            Button("Restore") { restore(change) }
            Button("Cancel", role: .cancel) {}
        } message: { change in
            if change.recoverable.count > 1 {
                Text("Foldada will check \(change.recoverable.count) items before restoring their original icons.")
            } else {
                Text("Foldada will check \(change.recoverable.first?.name ?? change.name) before restoring its original icon.")
            }
        }
        .alert("Finder Icons", isPresented: Binding(
            get: { error != nil },
            set: { if !$0 { error = nil } }
        )) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private var wallpaperRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Wallpaper").font(.title3.weight(.semibold))
            HStack {
                Group {
                    if canRestoreWallpaper {
                        Text("Bring back the wallpaper you had before this one.")
                    } else if wallpaperRestored {
                        Label("Previous wallpaper restored", systemImage: "checkmark.circle.fill")
                    } else {
                        Text("The wallpaper on this display was not set by Foldada.")
                    }
                }
                .foregroundStyle(.secondary)
                Spacer()
                if canRestoreWallpaper {
                    Button("Restore Previous Wallpaper", action: restoreWallpaper)
                        .buttonStyle(.borderedProminent)
                        .disabled(busy)
                }
            }
        }
    }

    private func refreshWallpaper() {
        canRestoreWallpaper = WallpaperDesktop.current.map(WallpaperChanges.shared.canRestore) ?? false
    }

    private func restoreWallpaper() {
        guard let desktop = WallpaperDesktop.current else { return }
        busy = true
        Task {
            do {
                try await WallpaperChanges.shared.restore(on: desktop)
                wallpaperRestored = true
            } catch {
                self.error = error.localizedDescription
            }
            refreshWallpaper()
            busy = false
        }
    }

    private var canApply: Bool {
        if case .history = content { false } else { results.isEmpty }
    }

    private func add(_ urls: [URL]) {
        targets += urls.map { FinderIconChanges.shared.inspect($0) }
    }

    private func row(_ target: FinderIconTarget, library: LibraryModel?) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                if let library { iconButton(for: target, library: library) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(target.name).fontWeight(.medium)
                    Text(target.url.deletingLastPathComponent().path).lineLimit(1).truncationMode(.middle)
                    Text(status(of: target)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                if applied.count > 1, applied[target.id] != nil {
                    Button("Undo") { undo(target.id) }
                        .disabled(busy)
                }
            }
            Divider()
        }
    }

    private func iconButton(for target: FinderIconTarget, library: LibraryModel) -> some View {
        Button { choosingIcon = target.id } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.5))
                if let image = assigned[target.id] {
                    LibraryIcon(image: image, model: library).id(image).padding(3)
                } else {
                    Image(systemName: "plus").foregroundStyle(.secondary)
                }
            }
            .frame(width: 48, height: 48)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(busy || !results.isEmpty || !eligible.contains { $0.id == target.id })
        .accessibilityLabel("Choose Icon for \(target.name)")
        .help("Choose Icon")
        .popover(isPresented: Binding(
            get: { choosingIcon == target.id },
            set: { if !$0, choosingIcon == target.id { choosingIcon = nil } }
        ), arrowEdge: .trailing) {
            LibraryIconPicker(sections: icons, model: library, canClear: assigned[target.id] != nil) { image in
                assigned[target.id] = image
                choosingIcon = nil
            }
        }
    }

    private func status(of target: FinderIconTarget) -> String {
        if let status = results[target.id] ?? target.exclusion { return status }
        guard eligible.contains(where: { $0.id == target.id }) else { return String(localized: "Already selected") }
        if case .assign = content, assigned[target.id] == nil { return String(localized: "No icon chosen") }
        return target.replacedChange == nil
            ? String(localized: "Ready") : String(localized: "Ready. Replaces the icon Foldada added earlier.")
    }

    private func apply() {
        busy = true
        Task {
            defer { busy = false }
            var rendered: [LibraryImage: CGImage] = [:]
            var expected: [Sample: String] = [:]
            for target in ready {
                await Task.yield()
                if stopRequested {
                    results[target.id] = String(localized: "Cancelled before application.")
                    continue
                }
                do {
                    let source = assigned[target.id]
                    let image: CGImage
                    if case .apply(let icon, _) = content {
                        image = icon
                    } else if let source {
                        if let icon = rendered[source] {
                            image = icon
                        } else {
                            let url = source.url
                            image = try await Task.detached(priority: .userInitiated) {
                                try StudioImageRenderer.icon(from: url)
                            }.value
                            rendered[source] = image
                        }
                    } else {
                        continue
                    }
                    let sample = Sample(source: source, isDirectory: target.isDirectory)
                    let appearance = try expected[sample]
                        ?? FinderIconChanges.shared.expectedAppearance(for: image, isDirectory: target.isDirectory)
                    expected[sample] = appearance
                    applied[target.id] = try FinderIconChanges.shared.apply(image, expectedAppearance: appearance, to: target)
                    results[target.id] = String(localized: "Applied. Undo returns the original icon.")
                } catch {
                    results[target.id] = error.localizedDescription
                }
            }
        }
    }

    private func undo(_ target: UUID) {
        guard let change = applied[target] else { return }
        do {
            try FinderIconChanges.shared.restore(change)
            applied[target] = nil
            results[target] = String(localized: "Original icon restored.")
        } catch {
            results[target] = error.localizedDescription
        }
    }

    private func restore(_ entry: HistoryEntry) {
        busy = true
        Task {
            var failures: [String] = []
            for change in entry.recoverable {
                await Task.yield()
                do {
                    try FinderIconChanges.shared.restore(change)
                } catch {
                    failures.append("\(change.name): \(error.localizedDescription)")
                }
            }
            if !failures.isEmpty { error = failures.prefix(5).joined(separator: "\n") }
            loadHistory()
            busy = false
        }
    }

    private func loadHistory() {
        do {
            var entries: [HistoryEntry] = []
            var batches: [UUID: Int] = [:]
            for change in try FinderIconChanges.shared.history() {
                if let batch = change.batch, let index = batches[batch.id] {
                    entries[index].changes.append(change)
                } else {
                    if let batch = change.batch { batches[batch.id] = entries.count }
                    entries.append(HistoryEntry(changes: [change]))
                }
            }
            // What can still be restored comes first.
            changes = entries.filter { !$0.recoverable.isEmpty } + entries.filter(\.recoverable.isEmpty)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
