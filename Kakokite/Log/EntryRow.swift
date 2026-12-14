import SwiftUI

/// One entry as a row that opens its details: the type's image and title,
/// which details are filled in, and the time. Used on Log and on History.
struct EntryRow: View {
    let entry: Entry
    /// Opens the entry's details.
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric private var imageSize: CGFloat = 30

    var body: some View {
        let details = EntryDraft.summaryLine(of: EntryDraft(entry: entry))
        Button(action: action) {
            HStack(spacing: 12) {
                // Decorative: the title always sits next to it.
                Image(entry.stoolType.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: imageSize, height: imageSize)
                    .accessibilityHidden(true)
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 2) {
                        title
                        time
                        detailsLine(details)
                    }
                    Spacer(minLength: 8)
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        title
                        detailsLine(details)
                    }
                    Spacer(minLength: 8)
                    time
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Self.accessibilityLabel(for: entry)))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Opens entry details"))
    }

    private var title: some View {
        Text(entry.stoolType.title)
            .font(.headline)
            .foregroundStyle(.primary)
    }

    private var time: some View {
        Text(Self.time(of: entry))
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(.secondary)
    }

    /// Which details are filled in; nothing when none are.
    @ViewBuilder private func detailsLine(_ details: String?) -> some View {
        if let details {
            Text(details)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Formatting

    /// The time in the short style, following the device's 12 or 24 hour setting.
    static func time(of entry: Entry) -> String {
        entry.date.formatted(date: .omitted, time: .shortened)
    }

    /// Type, time and details, in that order, as one list.
    private static func accessibilityLabel(for entry: Entry) -> String {
        var parts = [String(localized: entry.stoolType.title), time(of: entry)]
        parts += EntryDraft.summary(of: EntryDraft(entry: entry)).map { String(localized: $0) }
        return parts.formatted(.list(type: .and, width: .narrow))
    }
}

/// A list row that dims while pressed.
private struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}
