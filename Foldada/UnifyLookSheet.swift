import SwiftUI

/// Gives every item without a custom icon the icon of its kind.
struct UnifyLookSheet: View {
    let folders: [URL]
    let library: LibraryModel
    let chooseAnotherFolder: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var includesSubfolders = false
    @State private var matchesFolderNames = true
    @State private var selected: Set<LookCategory>
    /// The chosen set, or nothing once its styles are changed by hand.
    @State private var set: StudioSet?
    @State private var folderStyle: String
    @State private var fileStyle: String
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

    init(folders: [URL], library: LibraryModel, set: StudioSet, part: LookPart, chooseAnotherFolder: @escaping () -> Void) {
        self.folders = folders
        self.chooseAnotherFolder = chooseAnotherFolder
        self.library = library
        _set = State(initialValue: BuiltInCollection.sets.contains(set) ? set : nil)
        _folderStyle = State(initialValue: set.folderStyle)
        _fileStyle = State(initialValue: set.fileStyle)
        _selected = State(initialValue: Set(LookCategory.allCases.filter { $0.isSelectedByDefault && part.includes($0) }))
    }

    private var icons: [LookCategory: LibraryImage] {
        Dictionary(uniqueKeysWithValues: LookCategory.allCases.compactMap { category in
            (chosen[category] ?? BuiltInCollection.icon(category.rawValue, style: category == .folder ? folderStyle : fileStyle)).map { (category, $0) }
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
            Picker("Set", selection: Binding(
                get: { set },
                set: { newSet in
                    set = newSet
                    if let newSet {
                        folderStyle = newSet.folderStyle
                        fileStyle = newSet.fileStyle
                    }
                }
            )) {
                if set == nil { Text("Custom").tag(StudioSet?.none) }
                ForEach(BuiltInCollection.sets) { Text(verbatim: $0.name).tag(Optional($0)) }
            }
            .fixedSize()
            HStack(spacing: 18) {
                stylePicker("Folder Style", style: $folderStyle)
                stylePicker("File Style", style: $fileStyle)
            }
            Toggle("Include subfolders", isOn: $includesSubfolders)
            Toggle("Match folder icons to folder names", isOn: $matchesFolderNames)
        }
        .disabled(working)
        Divider()
        if scanning {
            ProgressView().controlSize(.small)
        } else if categories.isEmpty {
            nothingToChange
        } else {
            if ready.isEmpty {
                Label("Nothing is ticked. Tick a kind below to change its icons.", systemImage: "info.circle")
            }
            ForEach(categories, content: row)
        }
        if !scanning { skipped }
    }

    /// Explains an empty list and offers the way out of it.
    private var nothingToChange: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(customized + unsupported + repositories == 0 ? "This folder is empty" : "No items to change in this folder.")
                .font(.headline)
            Text(customized + unsupported + repositories == 0
                ? "Foldada changes the icons of the things inside a folder. Choose one that already has folders or files in it, such as your Desktop or Documents."
                : "Everything in it keeps its icon for the reasons below. Choose another folder to go on.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Choose Another Folder…", action: chooseAnotherFolder)
        }
    }

    private func stylePicker(_ title: LocalizedStringKey, style: Binding<String>) -> some View {
        Picker(title, selection: Binding(
            get: { style.wrappedValue },
            set: { newStyle in
                guard newStyle != style.wrappedValue else { return }
                style.wrappedValue = newStyle
                set = nil
            }
        )) {
            ForEach(BuiltInCollection.styles, id: \.self) { Text(verbatim: $0).tag($0) }
        }
        .fixedSize()
    }

    /// Icons of the same kind come first, starting with the current set.
    private func sections(for category: LookCategory) -> [LibrarySection]? {
        guard let pickerSections else { return nil }
        let kind = category == .folder ? "Folders" : "Files"
        let first = category == .folder ? BuiltInCollection.folders(in: folderStyle) : BuiltInCollection.files(in: fileStyle)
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
        let ready = ready, icons = icons, style = folderStyle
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
