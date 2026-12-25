import SwiftUI

/// Gives every item without a custom icon the icon of its kind.
struct UnifyLookSheet: View {
    let folders: [URL]
    let library: LibraryModel
    @State var set: StudioSet

    @Environment(\.dismiss) private var dismiss
    @State private var includesSubfolders = false
    @State private var matchesFolderNames = true
    @State private var selected = Set(LookCategory.allCases.filter(\.isSelectedByDefault))
    /// Icons chosen by hand, which replace those of the set.
    @State private var chosen: [LookCategory: LibraryImage] = [:]
    @State private var choosingIcon: LookCategory?
    @State private var pickerSections: [LibrarySection]?

    @State private var targets: [LookCategory: [FinderIconTarget]] = [:]
    @State private var customized = 0
    @State private var unsupported = 0
    @State private var repositories = 0
    @State private var isTruncated = false
    @State private var scanning = true

    @State private var working = false
    @State private var finished = false
    @State private var stopRequested = false
    @State private var progress = 0
    @State private var total = 0
    @State private var applied: [FinderIconChange] = []
    @State private var restored = 0
    @State private var failures: [String] = []
    @State private var error: String?

    private var icons: [LookCategory: LibraryImage] {
        Dictionary(uniqueKeysWithValues: LookCategory.allCases.compactMap { category in
            (chosen[category] ?? set.icon(category.rawValue)).map { (category, $0) }
        })
    }

    private var categories: [LookCategory] {
        LookCategory.allCases.filter { targets[$0]?.isEmpty == false }
    }

    private var ready: [(LookCategory, FinderIconTarget)] {
        categories.filter { selected.contains($0) && icons[$0] != nil }
            .flatMap { category in (targets[category] ?? []).map { (category, $0) } }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Unify Look").font(.headline)
                Spacer()
                Text(folders.map(\.lastPathComponent).formatted(.list(type: .and)))
                    .foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
            .padding(18)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if finished { results } else { options }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            footer.padding(18)
        }
        .frame(width: 560, height: 540)
        .interactiveDismissDisabled(working)
        .task(id: includesSubfolders) { await scan() }
        .task { pickerSections = await library.iconSections() }
        .alert("Unify Look", isPresented: Binding(
            get: { error != nil },
            set: { if !$0 { error = nil } }
        )) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    @ViewBuilder private var options: some View {
        Text("Everything inside the folder gets the icon of its kind. Items that already have their own icon stay as they are. You can undo this at any time.")
            .foregroundStyle(.secondary)
        Group {
            Picker("Set", selection: $set) {
                ForEach(BuiltInCollection.sets) { Text(verbatim: $0.name).tag($0) }
            }
            .fixedSize()
            Toggle("Include subfolders", isOn: $includesSubfolders)
            Toggle("Match folder icons to folder names", isOn: $matchesFolderNames)
        }
        .disabled(working)
        Divider()
        if scanning {
            ProgressView().controlSize(.small)
        } else if categories.isEmpty {
            Text("No items to change in this folder.").foregroundStyle(.secondary)
        } else {
            ForEach(categories, content: row)
        }
        if !scanning { skipped }
    }

    /// Icons of the same kind come first, starting with the current set.
    private func sections(for category: LookCategory) -> [LibrarySection]? {
        guard let pickerSections else { return nil }
        let kind = category == .folder ? "Folders" : "Files"
        let first = category == .folder ? BuiltInCollection.folders(in: set.folderStyle) : BuiltInCollection.files(in: set.fileStyle)
        let others = BuiltInCollection.icons.filter { $0 != first }
        return [first].compactMap { $0 } + pickerSections.filter { $0.title == nil }
            + others.filter { $0.path.hasSuffix(kind) } + others.filter { !$0.path.hasSuffix(kind) }
    }

    private func row(_ category: LookCategory) -> some View {
        HStack(spacing: 12) {
            Toggle(isOn: Binding(
                get: { selected.contains(category) },
                set: { if $0 { selected.insert(category) } else { selected.remove(category) } }
            )) {
                EmptyView()
            }
            .labelsHidden()
            .accessibilityLabel(category.title)
            Button { choosingIcon = category } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.5))
                    if let image = icons[category] {
                        LibraryIcon(image: image, model: library).id(image).padding(3)
                    }
                }
                .frame(width: 48, height: 48)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Choose Icon for \(category.title)")
            .help("Choose Icon")
            .popover(isPresented: Binding(
                get: { choosingIcon == category },
                set: { if !$0, choosingIcon == category { choosingIcon = nil } }
            ), arrowEdge: .trailing) {
                LibraryIconPicker(sections: sections(for: category), model: library, canClear: false) { image in
                    if let image { chosen[category] = image }
                    choosingIcon = nil
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(category.title).fontWeight(.medium)
                if let note = category.note {
                    Text(note).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Text(targets[category]?.count ?? 0, format: .number).foregroundStyle(.secondary).monospacedDigit()
        }
        .disabled(working)
    }

    @ViewBuilder private var skipped: some View {
        VStack(alignment: .leading, spacing: 4) {
            if customized > 0 { Text("Already have their own icon: \(customized)") }
            if unsupported > 0 { Text("Cannot be changed: \(unsupported)") }
            if repositories > 0 { Text("Code repositories left alone: \(repositories)") }
            if isTruncated { Text("Only the first \(UnifiedLook.maximumItems) items are included.") }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    @ViewBuilder private var results: some View {
        Text("Items changed: \(applied.count)").fontWeight(.medium)
        if restored > 0 { Text("Original icons restored: \(restored)") }
        if !failures.isEmpty {
            Text("Items with a problem: \(failures.count)")
            ForEach(failures.prefix(20).indices, id: \.self) { index in
                Text(failures[index]).font(.caption).foregroundStyle(.secondary)
            }
        }
        if !applied.isEmpty {
            Text("To undo this later, choose Finder Icon Changes in the More menu.")
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack {
            if working {
                ProgressView(value: Double(progress), total: Double(max(total, 1))).frame(width: 160)
                Text(verbatim: "\(progress) / \(total)").foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer()
            if working {
                Button("Cancel Remaining") { stopRequested = true }
                    .disabled(stopRequested)
            } else if finished {
                if !applied.isEmpty { Button("Undo All", action: undo) }
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Apply to \(ready.count) Items", action: apply)
                    .buttonStyle(.borderedProminent)
                    .disabled(ready.isEmpty || scanning)
            }
        }
    }

    private func scan() async {
        scanning = true
        do {
            let folders = folders, includesSubfolders = includesSubfolders
            let scan = Task.detached(priority: .userInitiated) {
                try UnifiedLook.scan(folders, includingSubfolders: includesSubfolders)
            }
            let contents = try await withTaskCancellationHandler { try await scan.value } onCancel: { scan.cancel() }
            var found: [LookCategory: [FinderIconTarget]] = [:]
            var seen = Set<FinderItemIdentity>()
            var customized = 0, unsupported = 0
            for (index, item) in contents.items.enumerated() {
                if index.isMultiple(of: 25) {
                    await Task.yield()
                    try Task.checkCancellation()
                }
                do {
                    let target = try FinderIconChanges.shared.inspectDefault(item.url, in: item.folder)
                    guard let identity = target.identity, seen.insert(identity).inserted else { continue }
                    found[item.category, default: []].append(target)
                } catch FinderIconError.custom {
                    customized += 1
                } catch {
                    unsupported += 1
                }
            }
            targets = found
            self.customized = customized
            self.unsupported = unsupported
            repositories = contents.repositories
            isTruncated = contents.isTruncated
            scanning = false
        } catch {
            // A newer scan replaces a cancelled one.
            guard !Task.isCancelled else { return }
            targets = [:]
            scanning = false
            self.error = error.localizedDescription
        }
    }

    private func apply() {
        let ready = ready, icons = icons, style = set.folderStyle
        let batch = FinderIconBatch(id: UUID(), name: folders.map(\.lastPathComponent).formatted(.list(type: .and)))
        start(ready.count)
        Task {
            var rendered: [LibraryImage: CGImage] = [:]
            var expected: [LibraryImage: [Bool: String]] = [:]
            for (category, target) in ready {
                await Task.yield()
                if stopRequested { break }
                do {
                    let match = category == .folder && matchesFolderNames ? UnifiedLook.folderIcon(for: target.name, style: style) : nil
                    guard let source = match ?? icons[category] else { continue }
                    let image: CGImage
                    if let icon = rendered[source] {
                        image = icon
                    } else {
                        let url = source.url
                        image = try await Task.detached(priority: .userInitiated) {
                            try StudioImageRenderer.icon(from: url)
                        }.value
                        rendered[source] = image
                    }
                    let appearance = try expected[source]?[target.isDirectory]
                        ?? FinderIconChanges.shared.expectedAppearance(for: image, isDirectory: target.isDirectory)
                    expected[source, default: [:]][target.isDirectory] = appearance
                    applied.append(try FinderIconChanges.shared.apply(
                        image, expectedAppearance: appearance, to: target, batch: batch
                    ))
                } catch {
                    failures.append("\(target.name): \(error.localizedDescription)")
                }
                progress += 1
            }
            finish()
        }
    }

    private func undo() {
        let changes = applied
        start(changes.count)
        failures = []
        Task {
            var remaining: [FinderIconChange] = []
            for change in changes {
                await Task.yield()
                if stopRequested {
                    remaining.append(change)
                    continue
                }
                do {
                    try FinderIconChanges.shared.restore(change)
                    restored += 1
                } catch {
                    remaining.append(change)
                    failures.append("\(change.name): \(error.localizedDescription)")
                }
                progress += 1
            }
            applied = remaining
            finish()
        }
    }

    private func start(_ count: Int) {
        working = true
        stopRequested = false
        progress = 0
        total = count
    }

    private func finish() {
        working = false
        finished = true
    }
}

private extension LookCategory {
    var title: String {
        self == .folder ? String(localized: "Folders") : defaultIcon?.name ?? rawValue
    }

    var note: LocalizedStringKey? {
        switch self {
        case .image, .video: "The icon replaces the preview Finder shows."
        case .archive: "macOS may check apps inside them again."
        case .other: "Files Foldada does not recognize."
        default: nil
        }
    }
}
