import AppKit
import SwiftUI
import UniformTypeIdentifiers

@main
struct FoldadaApp: App {
    var body: some Scene {
        WindowGroup("Foldada") {
            StudioWindow()
                .followsStudioAppearance()
        }
        .defaultSize(width: 880, height: 630)

        Settings {
            StudioSettingsView()
        }
    }
}

private struct OpenedTheme: Identifiable {
    let id = UUID()
    let url: URL
    let image: CGImage
    let settings: StudioTheme.Settings
}

private struct LibrarySelection {
    let id = UUID()
    let url: URL
    let design: StudioDesign
}

private enum StudioTab: Hashable {
    case editor(StudioDesign)
    case library
}

private struct StudioWindow: View {
    @State private var selectedTab: StudioTab = .editor(.icon)
    @State private var librarySelection: LibrarySelection?
    @State private var pendingTheme: OpenedTheme?
    @State private var showingThemeImporter = false
    @State private var importingTheme = false
    @State private var themeError: String?
    @State private var restoring: FinderIconSheet.Content?

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Icon Editor", systemImage: "square.on.square", value: StudioTab.editor(.icon)) {
                editor(.icon)
            }
            Tab("Wallpaper Studio", systemImage: "desktopcomputer", value: StudioTab.editor(.wallpaper)) {
                editor(.wallpaper)
            }
            Tab("Library", systemImage: "photo.on.rectangle.angled", value: StudioTab.library) {
                StudioLibraryView { url, design in
                    librarySelection = LibrarySelection(url: url, design: design)
                    selectedTab = .editor(design)
                }
            }
        }
        .padding(12)
        .frame(minWidth: 760, minHeight: 540)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button { restoring = .history } label: {
                    Label("Restore…", systemImage: "arrow.uturn.backward")
                        .labelStyle(.titleAndIcon)
                }
                .help("Bring back your previous wallpaper and original icons")
            }
        }
        .sheet(item: $restoring) { FinderIconSheet(content: $0) }
        .fileImporter(isPresented: $showingThemeImporter, allowedContentTypes: [StudioTheme.contentType], onCompletion: importTheme)
        .alert("Open Theme", isPresented: Binding(
            get: { themeError != nil },
            set: { if !$0 { themeError = nil } }
        )) {
            Button("OK") { themeError = nil }
        } message: {
            Text(themeError ?? "")
        }
    }

    private func editor(_ design: StudioDesign) -> some View {
        ImageEditorView(
            mode: design, pendingTheme: $pendingTheme, librarySelection: $librarySelection, importingTheme: importingTheme,
            openTheme: { showingThemeImporter = true }, showLibrary: { selectedTab = .library }
        )
    }

    private func importTheme(_ result: Result<URL, any Error>) {
        do {
            let url = try result.get()
            importingTheme = true
            Task {
                defer { importingTheme = false }
                do {
                    let (image, settings) = try await Task.detached(priority: .userInitiated) {
                        try StudioTheme.load(from: url)
                    }.value
                    pendingTheme = OpenedTheme(url: url, image: image, settings: settings)
                    selectedTab = .editor(settings.design)
                } catch {
                    themeError = error.localizedDescription
                }
            }
        } catch {
            themeError = error.localizedDescription
        }
    }
}

private extension StudioDesign {
    var emptyMessage: String {
        self == .icon
            ? String(localized: "Drop an image here to create an icon.")
            : String(localized: "Drop an image here to create a wallpaper.")
    }
    var exportName: String { self == .icon ? "icon" : "wallpaper" }
    var exportFormats: [StudioImageFormat] { self == .icon ? [.png, .icns] : [.png] }
}

extension StudioDisplay {
    @MainActor static var current: StudioDisplay? {
        guard let screen = NSScreen.main else { return nil }
        let scale = screen.backingScaleFactor
        let dimensions = PixelDimensions(
            width: Int((screen.frame.width * scale).rounded()),
            height: Int((screen.frame.height * scale).rounded())
        )
        guard dimensions.isValidWallpaper else { return nil }
        return StudioDisplay(dimensions: dimensions, notchHeight: Int((screen.safeAreaInsets.top * scale).rounded(.up)))
    }
}

private struct ImageEditorView: View {
    private struct ImportedImage {
        let id = UUID()
        let url: URL
        let image: CGImage
        var restoredName: String?
        var isFromLibrary = false

        var name: String { restoredName ?? url.lastPathComponent }
        var basename: String { restoredName ?? url.deletingPathExtension().lastPathComponent }
    }

    let mode: StudioDesign
    @Binding var pendingTheme: OpenedTheme?
    @Binding var librarySelection: LibrarySelection?
    let importingTheme: Bool
    let openTheme: () -> Void
    let showLibrary: () -> Void
    @State private var source: ImportedImage?
    @State private var placement = ImagePlacement()
    @State private var wallpaperWidth = String(StudioDisplay.current?.dimensions.width ?? 1920)
    @State private var wallpaperHeight = String(StudioDisplay.current?.dimensions.height ?? 1080)
    @State private var coverNotch = false
    @State private var notchCoverage = 8.0
    @State private var showingImporter = false
    @State private var importing = false
    @State private var exporting = false
    @State private var error: String?
    @State private var exportStatus: String?
    @State private var showingVersions = false
    @State private var choosingFinderItems = false
    @State private var finderSheet: FinderIconSheet.Content?
    @State private var dropTargeted = false
    @State private var showingAdjustments = false
    @State private var canRestoreWallpaper = false
    @State private var ownRevision = 0
    @State private var confirmingWallpaper = false
    @State private var settingWallpaper = false
    @State private var canEnhance = false
    @State private var enhanceResolution = false
    @State private var enhancedImage: CGImage?
    @State private var enhancementStatus: String?
    @State private var confirmingModelDownload = false
    @State private var imageDrag: (start: CGPoint, placement: ImagePlacement)?

    private var busy: Bool { importing || importingTheme || exporting || settingWallpaper || enhancementStatus != nil }
    private var canExport: Bool { source != nil && canvas != nil }

    /// The preview keeps the original image, which already exceeds its size.
    private var outputImage: CGImage? {
        enhanceResolution ? enhancedImage ?? source?.image : source?.image
    }

    private var canvas: StudioCanvas? {
        switch mode {
        case .icon: return .icon
        case .wallpaper:
            guard let width = Int(wallpaperWidth) else { return nil }
            if coverNotch {
                guard let image = source?.image else { return nil }
                return .wallpaperWithNotch(source: image, width: width, coverage: notchCoverage)
            }
            guard let height = Int(wallpaperHeight) else { return nil }
            let dimensions = PixelDimensions(width: width, height: height)
            guard dimensions.isValidWallpaper else { return nil }
            return .wallpaper(dimensions: dimensions)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let source {
                editor(for: source)
                Divider()
                actionBar
            } else {
                ContentUnavailableView {
                    Label(mode.title, systemImage: "photo.badge.plus")
                } description: {
                    Text(mode.emptyMessage)
                } actions: {
                    VStack(spacing: 10) {
                        Button("Choose Image…", action: openImage)
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut("o")
                        if canRestoreWallpaper {
                            Button("Restore Previous Wallpaper", action: restoreWallpaper)
                        }
                    }
                    .disabled(busy)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .toolbar {
            if source?.isFromLibrary == true {
                ToolbarItem(placement: .navigation) {
                    Button(action: showLibrary) {
                        Label("Library", systemImage: "chevron.backward")
                            .labelStyle(.titleAndIcon)
                    }
                    .keyboardShortcut("[")
                    .help("Back to the library")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Open Theme…", action: openTheme)
                    Button("Save Theme…", action: saveTheme).disabled(!canExport)
                    Divider()
                    Button("Versions…") { showingVersions = true }
                    Divider()
                    ForEach(mode.exportFormats, id: \.self) { format in
                        Button("Export \(format.label)…") { export(format) }.disabled(!canExport)
                    }
                } label: {
                    Label("More", systemImage: "ellipsis")
                }
                .menuIndicator(.hidden)
                .disabled(busy)
            }
        }
        .contentShape(.rect)
        .dropDestination(for: URL.self) { urls, _ in
            guard !busy, let url = urls.first, url.isFileURL else { return false }
            importImage(.success(url))
            return true
        } isTargeted: { dropTargeted = $0 }
        .overlay {
            if dropTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(.tint, lineWidth: 3)
                    .allowsHitTesting(false)
            }
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: choosingFinderItems ? [.folder, .data] : [.image],
            allowsMultipleSelection: choosingFinderItems
        ) { selection in
            if choosingFinderItems {
                do {
                    guard let source else { return }
                    let targets = try selection.get()
                    let icon = try StudioImageRenderer.render(source.image, placement: placement, canvas: .icon)
                    finderSheet = .apply(icon, targets)
                } catch {
                    self.error = error.localizedDescription
                }
            } else {
                importImage(selection.flatMap { urls in
                    guard let url = urls.first else { return .failure(StudioImageError.invalidImage) }
                    return .success(url)
                })
            }
        }
        .sheet(item: $finderSheet) { FinderIconSheet(content: $0) }
        .onChange(of: pendingTheme?.id, initial: true) { applyPendingTheme() }
        .onChange(of: librarySelection?.id, initial: true) { openLibrarySelection() }
        .sheet(isPresented: $showingVersions) {
            StudioVersionsView(design: mode, draft: versionDraft, hasOpenDesign: source != nil) { restored in
                applyDesign(
                    url: restored.version.url, image: restored.image,
                    settings: restored.settings, restoredName: restored.version.name
                )
            }
        }
        .alert(mode.title, isPresented: Binding(
            get: { error != nil },
            set: { if !$0 { error = nil } }
        )) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
        .alert("Your current wallpaper cannot be restored later", isPresented: $confirmingWallpaper) {
            Button("Set Anyway", action: setWallpaper)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its file was moved or deleted, or it is a system wallpaper Foldada cannot record. You can choose it again in System Settings.")
        }
        .alert("Download the image model?", isPresented: $confirmingModelDownload) {
            Button("Download") { enhance(downloadingModel: true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("macOS downloads it once from Apple. Your images stay on this Mac.")
        }
        .onAppear(perform: refreshWallpaperState)
        .onChange(of: WallpaperChanges.shared.revision) {
            refreshWallpaperState()
            // The message stays only for a change made here.
            if mode == .wallpaper, !settingWallpaper, WallpaperChanges.shared.revision != ownRevision { exportStatus = nil }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshWallpaperState()
        }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.activeSpaceDidChangeNotification)) { _ in
            refreshWallpaperState()
        }
        .onChange(of: placement) { exportStatus = nil }
        .onChange(of: wallpaperWidth) { exportStatus = nil }
        .onChange(of: wallpaperHeight) { exportStatus = nil }
        .onChange(of: coverNotch) { exportStatus = nil }
        .onChange(of: notchCoverage) { exportStatus = nil }
        .onChange(of: enhanceResolution) { exportStatus = nil }
    }

    private func editor(for source: ImportedImage) -> some View {
        HStack(spacing: 0) {
            VStack(spacing: 10) {
                if let canvas {
                    ZStack {
                        if mode == .icon { transparencyGrid }
                        if let image = try? StudioImageRenderer.render(
                            source.image, placement: placement, canvas: canvas, preview: true
                        ) {
                            Image(image, scale: 1, label: Text("\(mode.title) preview"))
                                .resizable()
                        } else {
                            Text(StudioImageError.renderFailed.localizedDescription)
                        }
                    }
                    .aspectRatio(canvas.dimensions.aspectRatio, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 12))
                    .overlay {
                        if !coverNotch { dragSurface(for: source.image, canvas: canvas) }
                    }
                    Text("\(canvas.dimensions.width) × \(canvas.dimensions.height) pixels")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(StudioImageError.invalidDimensions.localizedDescription)
                        .foregroundStyle(.secondary)
                }
                if let exportStatus {
                    Text(exportStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(source.name)
                        .font(.headline)
                        .lineLimit(2)
                    if mode == .wallpaper {
                        outputSizeMenu
                        Toggle("Notch coverage", isOn: Binding(
                            get: { coverNotch },
                            set: {
                                coverNotch = $0
                                if $0 { fitNotchToDisplay() }
                            }
                        ))
                        if canEnhance { enhancementToggle }
                    }
                    if !coverNotch {
                        Slider(value: $placement.scale, in: mode.zoomRange) { Text("Size") }
                        Text("Drag the image to move it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    DisclosureGroup("Adjust", isExpanded: $showingAdjustments) {
                        adjustments.padding(.top, 10)
                    }
                }
                .padding(18)
            }
            .frame(width: 265)
        }
    }

    private var enhancementToggle: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle("Enhance resolution", isOn: Binding(
                get: { enhanceResolution || enhancementStatus != nil },
                set: { $0 ? startEnhancing() : (enhanceResolution = false) }
            ))
            .disabled(busy)
            if let enhancementStatus {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(enhancementStatus)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                Text("Makes small images clearer. The result appears in the finished wallpaper.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func dragSurface(for image: CGImage, canvas: StudioCanvas) -> some View {
        GeometryReader { geometry in
            Color.clear
                .contentShape(.rect)
                .pointerStyle(imageDrag == nil ? .grabIdle : .grabActive)
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { drag in
                            if imageDrag?.start != drag.startLocation {
                                imageDrag = (drag.startLocation, placement)
                            }
                            guard let start = imageDrag?.placement else { return }
                            placement = StudioImageRenderer.move(
                                start,
                                by: CGSize(
                                    width: drag.translation.width / geometry.size.width,
                                    height: drag.translation.height / geometry.size.height
                                ),
                                image: image, canvas: canvas
                            )
                        }
                        .onEnded { _ in imageDrag = nil }
                )
        }
        .help("Drag to move the image")
        .accessibilityHidden(true)
    }

    private var actionBar: some View {
        HStack {
            Button("Change Image…", action: openImage)
                .keyboardShortcut("o")
            Spacer()
            switch mode {
            case .icon:
                Button("Save Image…") { export(.png) }
                    .disabled(!canExport)
                Button("Put on Folder or File…") {
                    choosingFinderItems = true
                    showingImporter = true
                }
                .buttonStyle(.borderedProminent)
            case .wallpaper:
                if canRestoreWallpaper {
                    Button("Restore Previous", action: restoreWallpaper)
                        .help("Return to the wallpaper this one replaced")
                }
                Button("Save Wallpaper…") { export(.png) }
                    .disabled(!canExport)
                Button("Set as Wallpaper") {
                    guard let desktop = WallpaperDesktop.current else { return }
                    if WallpaperChanges.shared.canReturnToCurrent(on: desktop) {
                        setWallpaper()
                    } else {
                        confirmingWallpaper = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canExport)
            }
        }
        .controlSize(.large)
        .disabled(busy)
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    private var outputSizeMenu: some View {
        Menu(coverNotch ? "Output width" : "Output size") {
            if let display = StudioDisplay.current?.dimensions {
                wallpaperPreset(String(localized: "This Display"), width: display.width, height: display.height)
                Divider()
            }
            wallpaperPreset("Full HD", width: 1920, height: 1080)
            wallpaperPreset("QHD", width: 2560, height: 1440)
            wallpaperPreset("4K", width: 3840, height: 2160)
            wallpaperPreset("5K", width: 5120, height: 2880)
        }
    }

    private var adjustments: some View {
        VStack(alignment: .leading, spacing: 12) {
            if mode == .wallpaper {
                TextField("Width (px)", text: $wallpaperWidth)
                if coverNotch {
                    LabeledContent("Output height", value: canvas.map { "\($0.dimensions.height) px" } ?? "—")
                } else {
                    TextField("Height (px)", text: $wallpaperHeight)
                }
            }
            if coverNotch {
                Slider(
                    value: Binding(get: { notchCoverage }, set: { notchCoverage = ($0 * 10).rounded() / 10 }),
                    in: StudioCanvas.notchCoverageRange
                ) {
                    Text("Top coverage · \((notchCoverage / 100).formatted(.percent.precision(.fractionLength(1))))")
                        .monospacedDigit()
                }
                Text("The bar adds height. The image keeps its proportions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Slider(value: $placement.horizontal, in: -0.5...0.5) { Text("Horizontal position") }
                Slider(value: $placement.vertical, in: -0.5...0.5) { Text("Vertical position") }
                Button("Reset Placement") { placement = ImagePlacement() }
                    .disabled(placement == ImagePlacement())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var transparencyGrid: some View {
        Canvas { context, canvas in
            let tile = 14.0
            for row in 0..<Int(ceil(canvas.height / tile)) {
                for column in 0..<Int(ceil(canvas.width / tile)) where (row + column).isMultiple(of: 2) {
                    let rect = CGRect(x: Double(column) * tile, y: Double(row) * tile, width: tile, height: tile)
                    context.fill(Path(rect), with: .color(.primary.opacity(0.10)))
                }
            }
        }
        .background(.primary.opacity(0.04))
        .accessibilityHidden(true)
    }

    private func wallpaperPreset(_ name: String, width: Int, height: Int) -> some View {
        let size = coverNotch ? "\(width) px" : "\(width) × \(height)"
        return Button(String("\(name) · \(size)")) {
            wallpaperWidth = String(width)
            if !coverNotch { wallpaperHeight = String(height) }
        }
    }

    private func openImage() {
        choosingFinderItems = false
        showingImporter = true
    }

    private func importImage(_ result: Result<URL, any Error>, isFromLibrary: Bool = false) {
        do {
            let url = try result.get()
            let maxDimension = mode.importDimension
            importing = true
            Task {
                defer { importing = false }
                do {
                    let image = try await Task.detached(priority: .userInitiated) {
                        try StudioImageRenderer.load(from: url, maxDimension: maxDimension)
                    }.value
                    open(ImportedImage(url: url, image: image, isFromLibrary: isFromLibrary))
                    placement = ImagePlacement()
                    if coverNotch { fitNotchToDisplay() }
                    exportStatus = nil
                } catch {
                    self.error = error.localizedDescription
                }
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func open(_ image: ImportedImage) {
        source = image
        enhancedImage = nil
        enhanceResolution = false
        canEnhance = mode == .wallpaper && ImageEnhancer.supports(image.image)
    }

    private func startEnhancing() {
        guard let source else { return }
        if enhancedImage != nil {
            enhanceResolution = true
        } else if ImageEnhancer.needsModel(for: source.image) {
            confirmingModelDownload = true
        } else {
            enhance(downloadingModel: false)
        }
    }

    private func enhance(downloadingModel: Bool) {
        guard let source else { return }
        let image = source.image
        enhancementStatus = downloadingModel
            ? String(localized: "Downloading the image model…") : String(localized: "Enhancing resolution…")
        Task {
            defer { enhancementStatus = nil }
            do {
                if downloadingModel {
                    try await ImageEnhancer.downloadModel(for: image)
                    enhancementStatus = String(localized: "Enhancing resolution…")
                }
                let result = try await Task.detached(priority: .userInitiated) {
                    try await ImageEnhancer.enhance(image)
                }.value
                guard self.source?.id == source.id else { return }
                enhancedImage = result
                enhanceResolution = true
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func fitNotchToDisplay() {
        guard let image = source?.image else { return }
        let dimensions = PixelDimensions(width: image.width, height: image.height)
        notchCoverage = StudioDisplay.current?.notchCoverage(for: dimensions) ?? 8
    }

    private func applyPendingTheme() {
        guard let theme = pendingTheme, theme.settings.design == mode else { return }
        applyDesign(url: theme.url, image: theme.image, settings: theme.settings)
        pendingTheme = nil
    }

    private func openLibrarySelection() {
        guard let selection = librarySelection, selection.design == mode else { return }
        librarySelection = nil
        importImage(.success(selection.url), isFromLibrary: true)
    }

    private func applyDesign(url: URL, image: CGImage, settings: StudioTheme.Settings, restoredName: String? = nil) {
        open(ImportedImage(url: url, image: image, restoredName: restoredName))
        placement = settings.placement
        if let wallpaper = settings.wallpaper {
            wallpaperWidth = String(wallpaper.dimensions.width)
            wallpaperHeight = String(wallpaper.dimensions.height)
            coverNotch = wallpaper.coverNotch
            notchCoverage = wallpaper.notchCoverage
            if wallpaper.enhanceResolution == true, canEnhance { startEnhancing() }
        }
        exportStatus = nil
    }

    private func export(_ format: StudioImageFormat) {
        guard let source, let image = outputImage, let canvas else { return }
        let snapshot = placement
        saveFile(type: format.type, suffix: mode.exportName, fileExtension: format.rawValue, source: source) {
            let rendered = try StudioImageRenderer.render(image, placement: snapshot, canvas: canvas)
            return try StudioImageRenderer.encode(rendered, as: format)
        }
    }

    private func refreshWallpaperState() {
        guard mode == .wallpaper, let desktop = WallpaperDesktop.current else { return }
        canRestoreWallpaper = WallpaperChanges.shared.canRestore(on: desktop)
    }

    private func setWallpaper() {
        guard let image = outputImage, let canvas else { return }
        let snapshot = placement
        changeWallpaper(status: String(localized: "Wallpaper set")) { desktop in
            let png = try await Task.detached(priority: .userInitiated) {
                try StudioImageRenderer.encode(
                    StudioImageRenderer.render(image, placement: snapshot, canvas: canvas), as: .png
                )
            }.value
            try await WallpaperChanges.shared.apply(png, on: desktop)
        }
    }

    private func restoreWallpaper() {
        changeWallpaper(status: String(localized: "Previous wallpaper restored")) { desktop in
            try await WallpaperChanges.shared.restore(on: desktop)
        }
    }

    private func changeWallpaper(status: String, _ change: @escaping (WallpaperDesktop) async throws -> Void) {
        guard let desktop = WallpaperDesktop.current else { return }
        settingWallpaper = true
        exportStatus = nil
        Task {
            defer {
                settingWallpaper = false
                refreshWallpaperState()
            }
            do {
                try await change(desktop)
                ownRevision = WallpaperChanges.shared.revision
                exportStatus = status
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private var versionDraft: StudioVersionDraft? {
        guard let source, let canvas else { return nil }
        let wallpaper: StudioTheme.WallpaperSettings?
        if mode == .wallpaper {
            let crop = PixelDimensions(width: canvas.dimensions.width, height: Int(wallpaperHeight) ?? 0)
            wallpaper = StudioTheme.WallpaperSettings(
                dimensions: crop.isValidWallpaper ? crop : canvas.dimensions,
                coverNotch: coverNotch, notchCoverage: notchCoverage, enhanceResolution: enhanceResolution
            )
        } else {
            wallpaper = nil
        }
        let settings = StudioTheme.Settings(design: mode, placement: placement, wallpaper: wallpaper)
        return StudioVersionDraft(name: source.basename, image: source.image, settings: settings)
    }

    private func saveTheme() {
        guard let source, let draft = versionDraft else { return }
        saveFile(type: StudioTheme.contentType, suffix: mode.exportName, fileExtension: StudioTheme.fileExtension, source: source) {
            try StudioTheme.encode(image: draft.image, settings: draft.settings)
        }
    }

    private func saveFile(
        type: UTType, suffix: String, fileExtension: String, source: ImportedImage,
        makeData: @escaping @Sendable () throws -> Data
    ) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        let basename = source.basename
        let sourceURL = source.url
        let suggestedName = if sourceURL.pathExtension == StudioTheme.fileExtension {
            fileExtension == StudioTheme.fileExtension ? basename + "-edited" : basename
        } else {
            basename + "-" + suffix
        }
        panel.nameFieldStringValue = suggestedName + "." + fileExtension
        panel.canCreateDirectories = true
        exporting = true
        exportStatus = nil
        Task {
            defer { exporting = false }
            guard await panel.begin() == .OK, let destination = panel.url else { return }
            do {
                try await Task.detached(priority: .userInitiated) {
                    try StudioImageRenderer.save(makeData(), to: destination, protecting: sourceURL)
                }.value
                exportStatus = String(localized: "Saved \(destination.lastPathComponent)")
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}
