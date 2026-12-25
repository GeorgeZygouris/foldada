import AppKit
import SwiftUI

enum StudioAppearance: String, CaseIterable {
    case system, light, dark

    static let key = "Appearance"

    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    @MainActor func apply() {
        NSApplication.shared.appearance = switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

struct StudioSettingsView: View {
    @AppStorage(StudioAppearance.key) private var appearance = StudioAppearance.system

    var body: some View {
        Form {
            Picker("Appearance", selection: $appearance) {
                ForEach(StudioAppearance.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(24)
        .frame(width: 420)
        .followsStudioAppearance()
    }
}

private struct StudioAppearanceModifier: ViewModifier {
    @AppStorage(StudioAppearance.key) private var appearance = StudioAppearance.system

    func body(content: Content) -> some View {
        content.onChange(of: appearance, initial: true) { appearance.apply() }
    }
}

extension View {
    /// Applies the chosen appearance to the whole app, including its sheets and panels.
    func followsStudioAppearance() -> some View {
        modifier(StudioAppearanceModifier())
    }
}
