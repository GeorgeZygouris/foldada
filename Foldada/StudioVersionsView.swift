import SwiftUI

struct StudioVersionsView: View {
    private enum PendingAction {
        case restore(StudioVersion)
        case delete(StudioVersion)

        var title: String {
            switch self {
            case .restore: String(localized: "Restore this version?")
            case .delete: String(localized: "Delete this version?")
            }
        }

        var message: String {
            switch self {
            case .restore: String(localized: "This opens the saved design in this editor. Save the current version first if you want to keep those edits.")
            case .delete(let version): String(localized: "The saved copy of \(version.name) will be permanently removed from version history.")
            }
        }
    }

    let design: StudioDesign
    let draft: StudioVersionDraft?
    let hasOpenDesign: Bool
    let onRestore: (RestoredStudioVersion) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var versions: [StudioVersion] = []
    @State private var working = true
    @State private var error: String?
    @State private var pendingAction: PendingAction?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(design.title) Versions")
                    .font(.headline)
                Spacer()
                Button("Save Current Version", action: save)
                    .disabled(draft == nil || working)
            }
            .padding(18)
            Divider()
            if working && versions.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if versions.isEmpty {
                ContentUnavailableView("No Saved Versions", systemImage: "clock",
                                       description: Text("Save a version to keep a local copy of your design."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(versions) { version in
                            versionRow(version)
                            Divider()
                        }
                    }
                    .padding(.horizontal, 18)
                }
            }
            Divider()
            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(working)
            }
            .padding(18)
        }
        .frame(width: 530, height: 390)
        .interactiveDismissDisabled(working)
        .task {
            await run { versions = try await StudioVersionStore.shared.list(for: design) }
        }
        .alert(pendingAction?.title ?? "", isPresented: Binding(
            get: { pendingAction != nil },
            set: { if !$0 { pendingAction = nil } }
        ), presenting: pendingAction) { action in
            switch action {
            case .restore(let version):
                Button("Restore") { restore(version) }
            case .delete(let version):
                Button("Delete", role: .destructive) { delete(version) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { action in
            Text(action.message)
        }
        .alert("Versions", isPresented: Binding(
            get: { error != nil },
            set: { if !$0 { error = nil } }
        )) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private func versionRow(_ version: StudioVersion) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(version.name)
                    .lineLimit(1)
                Text(version.date, format: .dateTime.year().month().day().hour().minute().second())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Restore") {
                if hasOpenDesign {
                    pendingAction = .restore(version)
                } else {
                    restore(version)
                }
            }
            Menu {
                Button("Delete Version…", role: .destructive) {
                    pendingAction = .delete(version)
                }
            } label: {
                Label("Version Actions", systemImage: "ellipsis.circle")
                    .labelStyle(.iconOnly)
            }
            .fixedSize()
        }
        .disabled(working)
        .padding(.vertical, 10)
    }

    private func save() {
        guard let draft else { return }
        Task {
            await run {
                try await StudioVersionStore.shared.save(draft)
                versions = try await StudioVersionStore.shared.list(for: design)
            }
        }
    }

    private func restore(_ version: StudioVersion) {
        Task {
            await run {
                let restored = try await StudioVersionStore.shared.restore(version)
                onRestore(restored)
                dismiss()
            }
        }
    }

    private func delete(_ version: StudioVersion) {
        Task {
            await run {
                try await StudioVersionStore.shared.delete(version)
                versions = try await StudioVersionStore.shared.list(for: design)
            }
        }
    }

    private func run(_ operation: () async throws -> Void) async {
        working = true
        defer { working = false }
        do {
            try await operation()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
