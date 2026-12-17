# 014 — Entry details: size chips, duration slider, colour swatches

The owner wants fewer taps in Entry details (S3). Today Size and How long it
took and Colour are menu pickers, which take two taps. Change, in
`Kakokite/Log/EntrySheet.swift` (plus one new pure file and its tests, and
eight colour sets in `Assets.xcassets`):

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
4. **Colour as one row of swatches.** Replace the Colour `Picker` with its
   own `Section` (header "Colour", with the chosen colour's name or "Not set"
   as value text on the header line, like the duration value). Inside: one
   row of eight round swatches, no labels, in `StoolColour.allCases` order.
   The swatches share the row width equally (circle up to 36 pt, each tap
   area the full slot and at least 44 pt tall) so all eight fit on the
   smallest iPhone; they stay one row at every text size. Tap sets the
   colour; tapping the selected swatch again clears it (same rule as the
   chips). Each swatch has a 1 pt `AppSeparator` outline so black and pale
   show on both backgrounds. Selected: a 3 pt accent ring around it plus a
   checkmark (white on dark swatches, black on Yellow, Light brown and Pale),
   so selection is not shown by colour alone. Swatch fills are new colour
   sets `StoolBrown`, `StoolLightBrown`, `StoolDarkBrown`, `StoolYellow`,
   `StoolGreen`, `StoolBlack`, `StoolRed`, `StoolPale` with the same value in
   Light and Dark (DESIGN.md table, already updated). VoiceOver: each swatch
   is a button labelled with the colour name ("Brown"), with the selected
   trait when chosen. The last card then holds only Note.
5. Strings through the String Catalog ("Size", "Colour" and "How long it
   took" headers, "%lld min", "%lld minutes" for VoiceOver, "Not set" already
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
4. History, Add (S3-new): Size unset, Colour Not set, slider at Not set.
4b. Colour: tap Green, the value text says Green and the swatch shows ring
   and checkmark; tap Green again, it says Not set; Save stores a chosen
   colour (reopen to show it). Screenshot on the smallest iPhone shows all
   eight swatches in one row.
5. Light, Dark and the largest accessibility text size: the sheet holds
   (chips stack as Urgency does; slider and value text readable, nothing
   clipped; black and pale swatches visible in both modes). Screenshots of
   each.
6. VoiceOver element dump for the slider shows the label, the spoken value
   and the adjustable trait, and for the swatches shows eight buttons named
   by colour with the selected trait on the chosen one.

## Tests
`DurationStopsTests`: index 0 is Not set; every standard choice maps both
ways; an extra value is inserted in order and maps both ways; an unknown
index returns nil or is clamped (say which); `index(of: nil) == 0`.
