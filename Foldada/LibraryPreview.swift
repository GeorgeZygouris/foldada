import SwiftUI

/// The images of a grid and the one being viewed.
struct LibraryPreviewItem {
    let images: [LibraryImage]
    var index: Int

    var image: LibraryImage { images[index] }

    /// Moves to a neighbor and continues from the other end.
    mutating func move(by step: Int) {
        index = (index + step + images.count) % images.count
    }
}

/// Shows one library image as large as the window allows, or with one image pixel for each screen pixel.
struct LibraryPreview: View {
    @Binding var item: LibraryPreviewItem
    let model: LibraryModel
    let open: (URL, StudioDesign) -> Void
    let putOnItems: (LibraryImage) -> Void
    /// Offered while the image is viewed as part of a set.
    let useSet: (() -> Void)?
    let close: () -> Void

    @Environment(\.displayScale) private var displayScale
    @FocusState private var focused: Bool
    @State private var loaded: LibraryThumbnail?
    @State private var isComplete = false
    @State private var failed = false
    /// The point of the image that stays in view while it is enlarged.
    @State private var zoomPoint: UnitPoint?
    @State private var settingWallpaper = false

    var body: some View {
        VStack(spacing: 0) {
            bar
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            Divider()
            GeometryReader { stage(in: $0.size) }
                .overlay(alignment: .leading) { arrow("Previous Design", systemImage: "chevron.left", step: -1) }
                .overlay(alignment: .trailing) { arrow("Next Design", systemImage: "chevron.right", step: 1) }
            if useSet != nil || loaded?.design == .wallpaper {
                Divider()
                actions
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onAppear { focused = true }
        .onKeyPress(.leftArrow) { move(by: -1) }
        .onKeyPress(.rightArrow) { move(by: 1) }
        .onKeyPress(.space) {
            zoomPoint = zoomPoint == nil ? .center : nil
            return .handled
        }
        .onKeyPress(.escape) {
            if zoomPoint == nil { close() } else { zoomPoint = nil }
            return .handled
        }
        .task(id: item.image) { await load(item.image) }
    }

    private var bar: some View {
        HStack(spacing: 14) {
            Button(action: close) { Label("Library", systemImage: "chevron.backward") }
            VStack(alignment: .leading, spacing: 1) {
                Text(item.image.name).font(.headline).lineLimit(1).truncationMode(.middle)
                HStack(spacing: 6) {
                    Text("\(item.index + 1) of \(item.images.count)")
                    if let dimensions = loaded?.dimensions {
                        Text(verbatim: "·")
                        Text(verbatim: "\(dimensions.width) × \(dimensions.height)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
            Spacer()
            if let design = loaded?.design {
                Button(zoomPoint == nil ? "Enlarge" : "Fit to Window") {
                    zoomPoint = zoomPoint == nil ? .center : nil
                }
                .help("You can also click the image or press Space")
                if design == .icon {
                    Button("Open in Icon Editor") { open(item.image.url, .icon) }
                    Button("Put on Folder or File…") { putOnItems(item.image) }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("Open in Wallpaper Studio") { open(item.image.url, .wallpaper) }
                }
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 12) {
            if loaded?.design == .wallpaper {
                WallpaperControls(image: item.image, working: $settingWallpaper)
            }
            Spacer()
            if let useSet {
                Button("Use This Set…", action: useSet)
                    .help("Set its wallpaper and put its icons on your folders and files")
                    .disabled(settingWallpaper)
            }
        }
    }

    @ViewBuilder private func stage(in available: CGSize) -> some View {
        if let loaded {
            let actual = CGSize(
                width: CGFloat(loaded.dimensions.width) / displayScale,
                height: CGFloat(loaded.dimensions.height) / displayScale
            )
            let fit = min(1, (available.width - 24) / actual.width, (available.height - 24) / actual.height)
            if let zoomPoint {
                // Images that already show every pixel are enlarged to twice their size.
                let scale: CGFloat = fit < 1 ? 1 : 2
                ScrollView([.horizontal, .vertical]) {
                    picture(loaded, size: CGSize(width: actual.width * scale, height: actual.height * scale))
                        .onTapGesture { self.zoomPoint = nil }
                        .frame(minWidth: available.width, minHeight: available.height)
                }
                .defaultScrollAnchor(zoomPoint)
                .id(item.image)
            } else {
                let size = CGSize(width: max(1, actual.width * fit), height: max(1, actual.height * fit))
                picture(loaded, size: size)
                    .onTapGesture { location in
                        zoomPoint = UnitPoint(x: location.x / size.width, y: location.y / size.height)
                    }
                    .frame(width: available.width, height: available.height)
            }
        } else if failed {
            ContentUnavailableView("Cannot be opened", systemImage: "exclamationmark.triangle")
        } else {
            ProgressView().frame(width: available.width, height: available.height)
        }
    }

    private func picture(_ loaded: LibraryThumbnail, size: CGSize) -> some View {
        Image(decorative: loaded.image, scale: 1)
            .resizable()
            .interpolation(.high)
            .frame(width: size.width, height: size.height)
            .contentShape(.rect)
            .overlay(alignment: .bottom) {
                if !isComplete { ProgressView().controlSize(.small).padding(8) }
            }
            .accessibilityElement()
            .accessibilityLabel(item.image.name)
            .accessibilityAddTraits(.isImage)
    }

    private func arrow(_ title: LocalizedStringKey, systemImage: String, step: Int) -> some View {
        Button { _ = move(by: step) } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .font(.title2.weight(.semibold))
                .frame(width: 40, height: 56)
                .background(.regularMaterial, in: .rect(cornerRadius: 10))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(title)
        .padding(10)
        .disabled(item.images.count < 2)
    }

    private func move(by step: Int) -> KeyPress.Result {
        item.move(by: step)
        zoomPoint = nil
        focused = true
        return .handled
    }

    /// Starts with the thumbnail and replaces it with every pixel of the image.
    private func load(_ image: LibraryImage) async {
        isComplete = false
        failed = false
        loaded = model.cachedThumbnail(for: image)
        // Images that are only passed by are not read.
        try? await Task.sleep(for: .milliseconds(80))
        guard !Task.isCancelled else { return }
        let url = image.url
        let full = await Task.detached(priority: .userInitiated) {
            try? StudioImageRenderer.thumbnail(from: url, maxDimension: 16_384)
        }.value
        guard !Task.isCancelled else { return }
        if let full { loaded = LibraryThumbnail(image: full.image, dimensions: full.dimensions) }
        failed = loaded == nil
        isComplete = true
    }
}
