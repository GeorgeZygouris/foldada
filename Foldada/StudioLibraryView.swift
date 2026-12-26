import AppKit
import SwiftUI

struct LibraryThumbnail: Sendable {
    let image: CGImage
    let dimensions: PixelDimensions

    /// Square images are treated as icons and the rest as wallpapers.
    var design: StudioDesign { dimensions.width == dimensions.height ? .icon : .wallpaper }
}

@MainActor
@Observable
final class LibraryModel {
    private final class CachedThumbnail {
        let value: LibraryThumbnail
        init(_ value: LibraryThumbnail) { self.value = value }
    }

    private(set) var folder: URL?
    private(set) var contents = LibraryContents()
    private(set) var loading = true
    private(set) var unavailable = false
    var error: String?

    @ObservationIgnored private let store = LibraryFolderStore(defaults: .standard)
    @ObservationIgnored private let cache = NSCache<NSString, CachedThumbnail>()

    init() {
        cache.totalCostLimit = 150_000_000
    }

    func refresh() async {
        defer { loading = false }
        do {
            if folder == nil {
                guard let saved = try store.resolve() else { return }
                // Access stays open while the folder is in use so its images can be opened and protected.
                guard saved.startAccessingSecurityScopedResource() else { throw CocoaError(.fileReadNoPermission) }
                folder = saved
            }
            guard let folder else { return }
            let found = try await Task.detached(priority: .userInitiated) { try StudioLibrary.scan(folder) }.value
            guard folder == self.folder else { return }
            contents = found
            unavailable = false
        } catch {
            close()
            unavailable = store.hasFolder
        }
    }

    func choose(_ result: Result<URL, any Error>) async {
        do {
            try store.save(result.get())
            close()
            loading = true
            await refresh()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func title(of section: LibrarySection) -> String {
        section.title ?? (section.path.isEmpty ? folder?.lastPathComponent ?? "" : section.path)
    }

    /// Icons from the library folder followed by the ones that ship with Foldada.
    func iconSections() async -> [LibrarySection] {
        let sections = contents.sections
        return await Task.detached(priority: .userInitiated) {
            StudioLibrary.icons(in: sections) + BuiltInCollection.icons
        }.value
    }

    func remove() {
        store.remove()
        close()
        unavailable = false
    }

    func cachedThumbnail(for image: LibraryImage) -> LibraryThumbnail? {
        cache.object(forKey: cacheKey(image))?.value
    }

    func loadThumbnail(for image: LibraryImage) async -> LibraryThumbnail? {
        let url = image.url
        let loaded = await Task.detached(priority: .utility) {
            try? StudioImageRenderer.thumbnail(from: url, maxDimension: 360)
        }.value
        guard let loaded else { return nil }
        let thumbnail = LibraryThumbnail(image: loaded.image, dimensions: loaded.dimensions)
        cache.setObject(
            CachedThumbnail(thumbnail), forKey: cacheKey(image),
            cost: loaded.image.bytesPerRow * loaded.image.height
        )
        return thumbnail
    }

    private func close() {
        folder?.stopAccessingSecurityScopedResource()
        folder = nil
        contents = LibraryContents()
    }

    private func cacheKey(_ image: LibraryImage) -> NSString {
        "\(image.modified.timeIntervalSinceReferenceDate) \(image.url.path)" as NSString
    }
}

struct StudioLibraryView: View {
    private enum Selection {
        case libraryFolder
        /// Items that all receive this image.
        case items(LibraryImage)
        /// Items that each receive their own image.
        case separateItems
    }

    private enum Source: String {
        case sets, collection, folder
    }

    private enum Kind {
        case all, wallpapers, folders, files
    }

    private struct LookFolders: Identifiable {
        let id = UUID()
        let urls: [URL]
        let set: StudioSet
        let part: LookPart
    }

    let open: (URL, StudioDesign) -> Void

    @State private var model = LibraryModel()
    @State private var showingImporter = false
    @State private var selecting = Selection.libraryFolder
    @State private var finderSheet: FinderIconSheet.Content?
    @State private var lookFolders: LookFolders?
    @State private var openedSet: StudioSet?
    @State private var usedSet: StudioSet?
    @State private var choosingLook = false
    /// The folder dialog waits for the open sheet to close.
    @State private var choosesLookNext = false
    @State private var lookStart: URL?
    /// The set and the part of it that the chosen folders receive.
    @State private var look = (set: BuiltInCollection.sets[0], part: LookPart.everything)
    @State private var preview: LibraryPreviewItem?
    @State private var kind = Kind.all
    /// The only icon style shown in the collection, or nothing for all of them.
    @State private var style: String?
    @AppStorage("LibrarySource") private var source = Source.sets

    var body: some View {
        VStack(spacing: 0) {
            Picker("Show", selection: $source) {
                Text("Suggested Sets").tag(Source.sets)
                Text("Foldada Collection").tag(Source.collection)
                Text(model.folder?.lastPathComponent ?? String(localized: "My Folder")).tag(Source.folder)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: 520)
            .padding(.vertical, 10)
            content
        }
        // The grid stays in place below the preview and keeps its position.
        .opacity(preview == nil ? 1 : 0)
        .disabled(preview != nil)
        .accessibilityHidden(preview != nil)
        .overlay {
            if let preview {
                // The view can read its binding once more while it closes, so the last item stays available.
                LibraryPreview(
                    item: Binding { self.preview ?? preview } set: { self.preview = $0 }, model: model, open: open,
                    putOnItems: { select(.items($0)) },
                    useSet: source == .sets ? openedSet.map { set in { usedSet = set } } : nil,
                    close: { self.preview = nil }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Unify Look…") { chooseFolders(for: currentSet, .everything) }
                    .help("Give a whole folder one style, by file type")
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Different Icon for Each Item…") { select(.separateItems) }
                    Button("Finder Icon Changes…") { finderSheet = .history }
                    Divider()
                    Button("Change Folder…") { select(.libraryFolder) }
                    Button("Show in Finder") {
                        if let folder = model.folder { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
                    }
                    .disabled(model.folder == nil)
                    Divider()
                    Button("Remove Folder from Library") {
                        model.remove()
                        source = .collection
                    }
                    .disabled(model.folder == nil && !model.unavailable)
                } label: {
                    Label("More", systemImage: "ellipsis")
                }
                .menuIndicator(.hidden)
            }
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: selectsItems ? [.folder, .data] : [.folder],
            allowsMultipleSelection: selectsSeveral
        ) { selection in
            switch selecting {
            case .items(let image):
                putIcon(image, on: selection)
            case .separateItems:
                do {
                    finderSheet = .assign(try selection.get(), model)
                } catch {
                    model.error = error.localizedDescription
                }
            case .libraryFolder:
                if case .success = selection { source = .folder }
                Task {
                    await model.choose(selection.flatMap { urls in
                        urls.first.map { .success($0) } ?? .failure(CocoaError(.fileNoSuchFile))
                    })
                }
            }
        }
        .sheet(item: $finderSheet) { FinderIconSheet(content: $0) }
        .background {
            // Each view presents a single file dialog.
            Color.clear.lookFolderImporter(isPresented: $choosingLook, startingAt: lookStart) { selection in
                do {
                    lookFolders = LookFolders(urls: try selection.get(), set: look.set, part: look.part)
                } catch {
                    model.error = error.localizedDescription
                }
            }
        }
        .sheet(item: $usedSet, onDismiss: chooseNextLook) { set in
            UseSetSheet(set: set, library: model, wallpaper: preview?.image) { folder in
                look = (set, .everything)
                lookStart = folder
                choosesLookNext = true
                usedSet = nil
            }
        }
        .sheet(item: $lookFolders, onDismiss: chooseNextLook) {
            UnifyLookSheet(folders: $0.urls, library: model, set: $0.set, part: $0.part) {
                choosesLookNext = true
                lookFolders = nil
            }
        }
        .task { await model.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await model.refresh() }
        }
        .alert("Library", isPresented: Binding(
            get: { model.error != nil },
            set: { if !$0 { model.error = nil } }
        )) {
            Button("OK") { model.error = nil }
        } message: {
            Text(model.error ?? "")
        }
    }

    @ViewBuilder private var content: some View {
        Group {
            if source == .sets {
                if let openedSet {
                    detail(of: openedSet)
                } else {
                    setGrid
                }
            } else if source == .collection {
                collection
            } else if model.folder != nil, !model.contents.sections.isEmpty {
                grid(model.contents.sections)
            } else if model.loading {
                ProgressView()
            } else if model.folder != nil {
                emptyState("No Images in This Folder", message: "Add images to the folder or choose another one.")
            } else if model.unavailable {
                emptyState("Folder Unavailable", message: "The library folder was moved, deleted or disconnected.")
            } else {
                emptyState("Library", message: "Choose a folder to see its images here. They stay where they are.")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The set on screen, or the first one.
    private var currentSet: StudioSet {
        (source == .sets ? openedSet : nil) ?? BuiltInCollection.sets[0]
    }

    private var setGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 18)], spacing: 18) {
                ForEach(BuiltInCollection.sets) { set in
                    Button { openedSet = set } label: { StudioSetCard(set: set, model: model) }
                        .buttonStyle(.plain)
                }
            }
            .padding(18)
        }
    }

    private func detail(of set: StudioSet) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button { openedSet = nil } label: { Label("All Sets", systemImage: "chevron.backward") }
                Text(verbatim: set.name).font(.title3.weight(.semibold))
                Spacer()
                Button("Use This Set…") { usedSet = set }
                    .buttonStyle(.borderedProminent)
                    .help("Set its wallpaper and put its icons on your folders and files")
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
            Divider()
            grid(set.sections)
        }
    }

    private var collection: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Picker("Show", selection: $kind) {
                    Text("All").tag(Kind.all)
                    Text("Wallpapers").tag(Kind.wallpapers)
                    Text("Folders").tag(Kind.folders)
                    Text("File Types").tag(Kind.files)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
                Picker("Style", selection: $style) {
                    Text("All Styles").tag(String?.none)
                    Divider()
                    ForEach(BuiltInCollection.styles, id: \.self) { Text(verbatim: $0).tag(Optional($0)) }
                }
                .fixedSize()
                .disabled(kind == .wallpapers)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
            Divider()
            grid(collectionSections)
                // A new filter starts at the top.
                .id([String(describing: kind), style ?? ""])
        }
    }

    private var collectionSections: [LibrarySection] {
        BuiltInCollection.sections.filter { section in
            guard let look = BuiltInCollection.look(of: section) else {
                return kind == .wallpapers || kind == .all && style == nil
            }
            guard style == nil || style == look.style else { return false }
            return switch kind {
            case .all: true
            case .wallpapers: false
            case .folders: look.part == .folders
            case .files: look.part == .files
            }
        }
    }

    private func header(of section: LibrarySection) -> some View {
        HStack {
            Text(model.title(of: section)).font(.headline)
            Spacer()
            if let look = BuiltInCollection.look(of: section) {
                Button(look.part == .folders ? "Apply to Folders…" : "Apply to Files…") {
                    let set = (source == .sets ? openedSet : nil)
                        ?? StudioSet(look.style, folders: look.style, files: look.style, wallpapers: [])
                    chooseFolders(for: set, look.part)
                }
                .help("Use only these icons, without the rest of the set")
            }
        }
        .padding(.top, 8)
    }

    private func grid(_ sections: [LibrarySection]) -> some View {
        ScrollViewReader { proxy in
            scrollingGrid(sections)
                .onChange(of: preview?.image) { last, current in
                    if current == nil, let last { proxy.scrollTo(last) }
                }
        }
    }

    private func scrollingGrid(_ sections: [LibrarySection]) -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], alignment: .leading, spacing: 16) {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.images) { image in
                            LibraryCell(image: image, model: model, open: open) {
                                let images = sections.flatMap(\.images)
                                preview = images.firstIndex(of: image).map { LibraryPreviewItem(images: images, index: $0) }
                            } putOnItems: {
                                select(.items(image))
                            }
                        }
                    } header: {
                        header(of: section)
                    }
                }
            }
            .padding(18)
            if source == .folder, model.contents.isTruncated {
                Text("Showing the first \(StudioLibrary.maximumImages) images.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 18)
            }
        }
    }

    private var selectsItems: Bool {
        switch selecting {
        case .items, .separateItems: true
        case .libraryFolder: false
        }
    }

    private var selectsSeveral: Bool {
        if case .libraryFolder = selecting { false } else { true }
    }

    private func select(_ selection: Selection) {
        selecting = selection
        showingImporter = true
    }

    private func chooseFolders(for set: StudioSet, _ part: LookPart) {
        look = (set, part)
        lookStart = nil
        choosingLook = true
    }

    private func chooseNextLook() {
        guard choosesLookNext else { return }
        choosesLookNext = false
        choosingLook = true
    }

    private func putIcon(_ image: LibraryImage, on selection: Result<[URL], any Error>) {
        Task {
            do {
                let targets = try selection.get()
                let url = image.url
                let icon = try await Task.detached(priority: .userInitiated) {
                    try StudioImageRenderer.icon(from: url)
                }.value
                finderSheet = .apply(icon, targets)
            } catch {
                model.error = error.localizedDescription
            }
        }
    }

    private func emptyState(_ title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: "photo.on.rectangle.angled")
        } description: {
            Text(message)
        } actions: {
            Button("Choose Folder…") { select(.libraryFolder) }
                .buttonStyle(.borderedProminent)
        }
    }
}

private struct StudioSetCard: View {
    let set: StudioSet
    let model: LibraryModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let wallpaper = set.wallpapers.first {
                LibraryIcon(image: wallpaper, model: model)
                    .aspectRatio(1496.0 / 967, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 8))
            }
            HStack(spacing: 4) {
                ForEach(set.preview) { LibraryIcon(image: $0, model: model).frame(width: 44, height: 44) }
            }
            Text(verbatim: set.name).font(.headline)
            Text("\(set.wallpaperNames.count) wallpapers and matching icons")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

private struct LibraryCell: View {
    let image: LibraryImage
    let model: LibraryModel
    let open: (URL, StudioDesign) -> Void
    let view: () -> Void
    let putOnItems: () -> Void

    @State private var thumbnail: LibraryThumbnail?
    @State private var failed = false

    var body: some View {
        Button(action: view) {
            VStack(alignment: .leading, spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.5))
                    if let thumbnail {
                        Image(decorative: thumbnail.image, scale: 1)
                            .resizable()
                            .scaledToFit()
                            .clipShape(.rect(cornerRadius: 6))
                            .padding(4)
                    } else if failed {
                        Image(systemName: "exclamationmark.triangle").foregroundStyle(.secondary)
                    }
                }
                .frame(height: 112)
                Text(image.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Group {
                    if let dimensions = thumbnail?.dimensions {
                        Text(verbatim: "\(dimensions.width) × \(dimensions.height)")
                    } else {
                        Text(failed ? "Cannot be opened" : " ")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(thumbnail == nil)
        .help(image.isBuiltIn ? image.name : image.url.lastPathComponent)
        .contextMenu {
            Button("Put on Folder or File…", action: putOnItems)
                .disabled(thumbnail == nil)
            Divider()
            Button("Open in Wallpaper Studio") { open(image.url, .wallpaper) }
            Button("Open in Icon Editor") { open(image.url, .icon) }
            if !image.isBuiltIn {
                Divider()
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([image.url]) }
            }
        }
        .task {
            if let cached = model.cachedThumbnail(for: image) {
                thumbnail = cached
            } else {
                thumbnail = await model.loadThumbnail(for: image)
                failed = thumbnail == nil
            }
        }
    }
}
