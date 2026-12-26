import SwiftUI

/// Puts a set to use in two steps: its wallpaper on the desktop and its icons on a folder's contents.
struct UseSetSheet: View {
    let set: StudioSet
    let library: LibraryModel
    /// Asks for the folder that receives the icons, starting at the given one.
    let chooseFolder: (URL?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var wallpaper: LibraryImage?
    @State private var working = false

    init(set: StudioSet, library: LibraryModel, wallpaper: LibraryImage?, chooseFolder: @escaping (URL?) -> Void) {
        self.set = set
        self.library = library
        self.chooseFolder = chooseFolder
        _wallpaper = State(initialValue: wallpaper.flatMap { set.wallpapers.contains($0) ? $0 : nil } ?? set.wallpapers.first)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Use “\(set.name)”").font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
            Divider()
            VStack(alignment: .leading, spacing: 22) {
                wallpaperStep
                Divider()
                iconStep
            }
            .padding(18)
            Divider()
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            .padding(18)
        }
        .frame(width: 600)
        .interactiveDismissDisabled(working)
    }

    private var wallpaperStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("1. Wallpaper").font(.title3.weight(.semibold))
            Text("Choose one for your desktop.").foregroundStyle(.secondary)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(set.wallpapers) { image in
                        Button { wallpaper = image } label: {
                            LibraryIcon(image: image, model: library)
                                .frame(width: 148, height: 96)
                                .clipShape(.rect(cornerRadius: 8))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(wallpaper == image ? Color.accentColor : .clear, lineWidth: 3)
                                }
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .help(image.name)
                        .accessibilityLabel(image.name)
                        .accessibilityAddTraits(wallpaper == image ? .isSelected : [])
                    }
                }
                .padding(.bottom, 10)
            }
            .disabled(working)
            WallpaperControls(image: wallpaper, working: $working)
        }
    }

    private var iconStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text("2. Icons").font(.title3.weight(.semibold))
                Spacer()
                ForEach(set.preview) { LibraryIcon(image: $0, model: library).frame(width: 40, height: 40) }
            }
            Text("Choose where your folders and files are. Everything inside gets a new icon, and you see the list before anything changes.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button { choose("Desktop") } label: { Label("Desktop", systemImage: "menubar.dock.rectangle") }
                Button { choose("Documents") } label: { Label("Documents", systemImage: "doc") }
                Button { choose("Downloads") } label: { Label("Downloads", systemImage: "arrow.down.circle") }
                Button("Another Folder…") { choose(nil) }
            }
            .disabled(working)
        }
    }

    private func choose(_ name: String?) {
        // The sandbox has a home folder of its own, so the real one comes from the user record.
        let home = getpwuid(getuid()).map { URL(filePath: String(cString: $0.pointee.pw_dir), directoryHint: .isDirectory) }
        chooseFolder(name.map { home?.appending(path: $0, directoryHint: .isDirectory) } ?? home)
    }
}

/// Puts an image on the desktop as it is and returns to the wallpaper it replaced.
struct WallpaperControls: View {
    let image: LibraryImage?
    @Binding var working: Bool

    @State private var status: LocalizedStringKey?
    @State private var canRestore = false
    @State private var ownRevision = 0
    @State private var confirming = false
    @State private var error: String?

    var body: some View {
        HStack(spacing: 12) {
            Button("Set as Wallpaper") {
                guard let desktop = WallpaperDesktop.current else { return }
                if WallpaperChanges.shared.canReturnToCurrent(on: desktop) {
                    apply()
                } else {
                    confirming = true
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(image == nil || working)
            if canRestore {
                Button("Restore Previous") {
                    change(status: "Previous wallpaper restored") { try await WallpaperChanges.shared.restore(on: $0) }
                }
                .help("Return to the wallpaper this one replaced")
                .disabled(working)
            }
            if working {
                ProgressView().controlSize(.small)
            } else if let status {
                Label(status, systemImage: "checkmark.circle.fill").foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .onAppear(perform: refresh)
        .onChange(of: image) { status = nil }
        .onChange(of: WallpaperChanges.shared.revision) {
            refresh()
            // The message stays only for a change made here.
            if !working, WallpaperChanges.shared.revision != ownRevision { status = nil }
        }
        .alert("Your current wallpaper cannot be restored later", isPresented: $confirming) {
            Button("Set Anyway", action: apply)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its file was moved or deleted, or it is a system wallpaper Foldada cannot record. You can choose it again in System Settings.")
        }
        .alert("Library", isPresented: Binding(
            get: { error != nil },
            set: { if !$0 { error = nil } }
        )) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private func refresh() {
        canRestore = WallpaperDesktop.current.map(WallpaperChanges.shared.canRestore) ?? false
    }

    private func apply() {
        guard let image, let display = StudioDisplay.current else { return }
        let url = image.url
        change(status: "Wallpaper set") { desktop in
            let png = try await Task.detached(priority: .userInitiated) {
                let image = try StudioImageRenderer.load(from: url, maxDimension: StudioDesign.wallpaper.importDimension)
                return try StudioImageRenderer.encode(
                    StudioImageRenderer.render(
                        image, placement: ImagePlacement(), canvas: .wallpaper(dimensions: display.dimensions)
                    ), as: .png
                )
            }.value
            try await WallpaperChanges.shared.apply(png, on: desktop)
        }
    }

    private func change(status: LocalizedStringKey, _ action: @escaping (WallpaperDesktop) async throws -> Void) {
        guard let desktop = WallpaperDesktop.current else { return }
        working = true
        self.status = nil
        Task {
            defer {
                working = false
                refresh()
            }
            do {
                try await action(desktop)
                ownRevision = WallpaperChanges.shared.revision
                self.status = status
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

extension View {
    /// Asks for the folder whose contents receive new icons and says so in the panel.
    func lookFolderImporter(
        isPresented: Binding<Bool>, startingAt folder: URL?,
        onCompletion: @escaping (Result<[URL], any Error>) -> Void
    ) -> some View {
        fileImporter(
            isPresented: isPresented, allowedContentTypes: [.folder], allowsMultipleSelection: true,
            onCompletion: onCompletion
        )
        .fileDialogMessage(Text("Choose a folder that already has folders or files in it. Their icons change, not the icon of the folder itself."))
        .fileDialogConfirmationLabel(Text("Use This Folder"))
        .fileDialogDefaultDirectory(folder)
    }
}
