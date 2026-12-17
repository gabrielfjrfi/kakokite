# 014 — Entry details: size as chips, duration as a slider

The owner wants fewer taps in Entry details (S3). Today Size and How long it
took are menu pickers, which take two taps. Change, in
`Kakokite/Log/EntrySheet.swift` only (plus one new pure file and its tests):

1. **Size as chips, first.** Replace the Size `Picker` with
   `OptionalSegments(label: "Size", options: StoolSize.allCases.map { ($0, $0.title) }, selection: $draft.size)`
   in its own `Section` with the header "Size", placed after the type
   section and before Urgency. Same look and behaviour as Urgency: tapping
   the selected chip again clears it.
2. **How long it took as a slider.** Replace the duration `Picker` with its
   own `Section` (header "How long it took"), placed after Blood. Inside: one
   row with the current value as text ("Not set" or "10 min", in the
   secondary style, right-aligned on the header line or above the slider,
   your choice as long as it reads clearly), and a `Slider` with discrete
   steps. The stops are, left to right: Not set, then the duration choices
   (1, 2, 3, 5, 10, 15, 20, 30, 45, 60), plus the entry's own value in order
   if it is another number (as `durationOptions` does today). Dragging to
   the far left clears the duration. Tint the slider with the accent colour;
   the track must use palette colours in Light and Dark (DESIGN.md colour
   rule), or say in the response which system colour remains.
   VoiceOver: label "How long it took", value "Not set" or "10 minutes",
   adjustable up and down one stop at a time.
3. **New pure type** `Kakokite/Log/DurationStops.swift`: `nonisolated struct
   DurationStops` built from the standard choices and an optional existing
   value. It exposes `count`, `minutes(at index: Int) -> Int?` (index 0 is
   nil = Not set) and `index(of minutes: Int?) -> Int`. The view binds the
   slider to the index through it; no rounding of real values.
4. **Colour stays a menu picker for now** (a separate decision is pending).
   With Size and duration gone, the last card holds Colour and Note.
5. Strings through the String Catalog ("Size" header, "How long it took"
   header, "%lld min", "%lld minutes" for VoiceOver, "Not set" already
   exists). No model, migration, service, fixture or other screen change.

Must not change: `Entry`, `EntryDraft`, `LogService`, stored values,
fixtures, existing tests, other screens, `OptionalSegments` behaviour,
PRODUCT/ROADMAP/SCREENS/RELEASE/CHANGELOG.

## Acceptance criteria
1. With `-FixtureData`, tap a today entry on Log: Entry details shows Size
   chips (Small, Medium, Large) above Urgency, with the entry's size
   selected; tapping it again clears it; Save stores the change (reopen to
   show it).
2. The duration slider shows the entry's value; dragging changes the value
   text stop by stop (show at least Not set, 5 min and 60 min); Save stores
   it (reopen to show it).
3. An entry whose duration is not a standard choice (use a test, or a
   fixture entry if one exists; do not edit fixtures) keeps its value on the
   slider and in the text.
4. History, Add (S3-new): Size unset and slider at Not set.
5. Light, Dark and the largest accessibility text size: the sheet holds
   (chips stack as Urgency does; slider and value text readable, nothing
   clipped). Screenshots of each.
6. VoiceOver element dump for the slider shows the label, the spoken value
   and the adjustable trait.

## Tests
`DurationStopsTests`: index 0 is Not set; every standard choice maps both
ways; an extra value is inserted in order and maps both ways; an unknown
index returns nil or is clamped (say which); `index(of: nil) == 0`.
