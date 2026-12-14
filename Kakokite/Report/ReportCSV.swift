import Foundation

/// The report's CSV files as text: RFC 4180, CRLF line ends, UTF-8. The
/// headers and the values are fixed identifiers, the same in every locale.
nonisolated enum ReportCSV {

    static let entriesHeader = "date,time,type,urgency,pain,blood,colour,size,duration_minutes,note"
    static let fiberHeader = "date,fiber_grams"

    private static let lineEnd = "\r\n"

    /// One row per entry, in the order given. Date and time are in the
    /// calendar's time zone.
    static func entries(_ entries: [ReportEntry], calendar: Calendar) -> String {
        var lines = [entriesHeader]
        for entry in entries {
            let fields = [
                dayStamp(entry.date, calendar: calendar),
                timeStamp(entry.date, calendar: calendar),
                String(entry.type.rawValue),
                entry.urgency?.rawValue ?? "",
                entry.pain?.rawValue ?? "",
                entry.blood.map { $0 ? "yes" : "no" } ?? "",
                entry.colour?.rawValue ?? "",
                entry.size?.rawValue ?? "",
                entry.durationMinutes.map { String($0) } ?? "",
                guarded(entry.note ?? ""),
            ]
            lines.append(fields.map(quoted).joined(separator: ","))
        }
        return lines.map { $0 + lineEnd }.joined()
    }

    /// One row per day that has a value, in the order given, with one
    /// decimal.
    static func fiber(_ days: [ReportSummary.FiberDay], calendar: Calendar) -> String {
        var lines = [fiberHeader]
        for day in days {
            let grams = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), day.grams)
            lines.append([dayStamp(day.day, calendar: calendar), grams].map(quoted).joined(separator: ","))
        }
        return lines.map { $0 + lineEnd }.joined()
    }

    /// `yyyy-MM-dd` in the calendar's time zone: always the Gregorian
    /// calendar and Western digits, whatever the user's locale.
    static func dayStamp(_ date: Date, calendar: Calendar) -> String {
        let parts = fixedCalendar(for: calendar).dateComponents([.year, .month, .day], from: date)
        return padded(parts.year ?? 0, 4) + "-" + padded(parts.month ?? 0, 2) + "-" + padded(parts.day ?? 0, 2)
    }

    /// `HH:mm` (24 hours) in the calendar's time zone.
    static func timeStamp(_ date: Date, calendar: Calendar) -> String {
        let parts = fixedCalendar(for: calendar).dateComponents([.hour, .minute], from: date)
        return padded(parts.hour ?? 0, 2) + ":" + padded(parts.minute ?? 0, 2)
    }

    private static func fixedCalendar(for calendar: Calendar) -> Calendar {
        var fixed = Calendar(identifier: .gregorian)
        fixed.timeZone = calendar.timeZone
        return fixed
    }

    private static func padded(_ number: Int, _ width: Int) -> String {
        let digits = String(number)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// A note that starts with `=`, `+`, `-` or `@` gets a leading
    /// apostrophe, so that a spreadsheet does not run it as a formula.
    private static func guarded(_ note: String) -> String {
        guard let first = note.first, "=+-@".contains(first) else { return note }
        return "'" + note
    }

    /// A field with a comma, quote, CR or LF is quoted, and its quotes are
    /// doubled.
    private static func quoted(_ field: String) -> String {
        // By Unicode scalar: Swift reads CR LF as one character.
        guard field.unicodeScalars.contains(where: { $0 == "," || $0 == "\"" || $0 == "\r" || $0 == "\n" }) else {
            return field
        }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
