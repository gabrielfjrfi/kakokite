import Foundation

/// The seven types of the Bristol stool scale. The raw values 1 to 7 are
/// what is stored, and they never change.
nonisolated enum StoolType: Int, CaseIterable, Sendable, Identifiable {
    case type1 = 1, type2, type3, type4, type5, type6, type7

    var id: Int { rawValue }

    /// "Type 1" … "Type 7".
    var title: LocalizedStringResource {
        switch self {
        case .type1: "Type 1"
        case .type2: "Type 2"
        case .type3: "Type 3"
        case .type4: "Type 4"
        case .type5: "Type 5"
        case .type6: "Type 6"
        case .type7: "Type 7"
        }
    }

    /// A short description of the type, in our own wording.
    var summary: LocalizedStringResource {
        switch self {
        case .type1: "Separate hard lumps"
        case .type2: "Lumpy and sausage-shaped"
        case .type3: "Sausage-shaped with cracks"
        case .type4: "Smooth and soft"
        case .type5: "Soft blobs with clear edges"
        case .type6: "Mushy with ragged edges"
        case .type7: "Watery, no solid pieces"
        }
    }

    /// The asset catalog image for the type ("Type1" … "Type7").
    var imageName: String { "Type\(rawValue)" }
}
