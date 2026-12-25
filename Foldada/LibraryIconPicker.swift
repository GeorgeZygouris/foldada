import SwiftUI

/// A library thumbnail that loads itself.
struct LibraryIcon: View {
    let image: LibraryImage
    let model: LibraryModel

    @State private var thumbnail: LibraryThumbnail?

    var body: some View {
        ZStack {
            Color.clear
            if let thumbnail {
                Image(decorative: thumbnail.image, scale: 1).resizable().scaledToFit()
            }
        }
        .task {
            if let cached = model.cachedThumbnail(for: image) {
                thumbnail = cached
            } else {
                thumbnail = await model.loadThumbnail(for: image)
            }
        }
    }
}

struct LibraryIconPicker: View {
    /// Nil while the library is being read.
    let sections: [LibrarySection]?
    let model: LibraryModel
    let canClear: Bool
    let choose: (LibraryImage?) -> Void

    @State private var search = ""

    private var matches: [LibrarySection] {
        guard !search.isEmpty else { return sections ?? [] }
        return (sections ?? []).compactMap { section in
            let images = section.images.filter { $0.name.localizedStandardContains(search) }
            return images.isEmpty ? nil : LibrarySection(path: section.path, images: images, title: section.title)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search Icons", text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(12)
            Divider()
            if sections == nil {
                ProgressView().frame(maxHeight: .infinity)
            } else if matches.isEmpty {
                Text("No matching icons").foregroundStyle(.secondary).frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], alignment: .leading, spacing: 8) {
                        ForEach(matches) { section in
                            Section {
                                ForEach(section.images, content: cell)
                            } header: {
                                Text(model.title(of: section))
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.top, 4)
                            }
                        }
                    }
                    .padding(12)
                }
            }
            if canClear {
                Divider()
                Button("Leave Item Unchanged") { choose(nil) }
                    .padding(10)
            }
        }
        .frame(width: 360, height: 340)
    }

    private func cell(_ image: LibraryImage) -> some View {
        Button { choose(image) } label: {
            VStack(spacing: 4) {
                LibraryIcon(image: image, model: model).frame(height: 60)
                Text(image.name).font(.caption).lineLimit(1).truncationMode(.middle)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(image.name)
    }
}
