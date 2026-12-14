import Foundation

/// How strong urgency or pain was. The raw values are what is stored, and
/// they never change.
nonisolated enum Severity: String, CaseIterable, Sendable, Identifiable {
    case none, mild, moderate, severe

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .none: "None"
        case .mild: "Mild"
        case .moderate: "Moderate"
        case .severe: "Severe"
        }
    }

    /// "Mild urgency" and so on, for the details line; nil for `none`.
    var urgencySummary: LocalizedStringResource? {
        switch self {
        case .none: return nil
        case .mild: return "Mild urgency"
        case .moderate: return "Moderate urgency"
        case .severe: return "Severe urgency"
        }
    }

    /// "Mild pain" and so on, for the details line; nil for `none`.
    var painSummary: LocalizedStringResource? {
        switch self {
        case .none: return nil
        case .mild: return "Mild pain"
        case .moderate: return "Moderate pain"
        case .severe: return "Severe pain"
        }
    }
}

/// The colour of a movement. The raw values are what is stored, and they
/// never change.
nonisolated enum StoolColour: String, CaseIterable, Sendable, Identifiable {
    case brown, lightBrown, darkBrown, yellow, green, black, red, pale

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .brown: "Brown"
        case .lightBrown: "Light brown"
        case .darkBrown: "Dark brown"
        case .yellow: "Yellow"
        case .green: "Green"
        case .black: "Black"
        case .red: "Red"
        case .pale: "Pale"
        }
    }
}

/// The size of a movement. The raw values are what is stored, and they
/// never change.
nonisolated enum StoolSize: String, CaseIterable, Sendable, Identifiable {
    case small, medium, large

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }
}
