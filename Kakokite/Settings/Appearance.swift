import SwiftUI

/// How the app looks. The raw values are stored and never change.
nonisolated enum Appearance: String, CaseIterable, Sendable, Identifiable {
    case system, light, dark

    /// The UserDefaults key the choice is stored under.
    static let storageKey = "appearance"

    var id: String { rawValue }

    /// "System", "Light" or "Dark".
    var title: LocalizedStringResource {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// The colour scheme to force; nil follows the iPhone's setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    /// The stored choice; anything unknown or missing is `.system`.
    init(storedValue: String?) {
        self = storedValue.flatMap(Appearance.init(rawValue:)) ?? .system
    }
}
