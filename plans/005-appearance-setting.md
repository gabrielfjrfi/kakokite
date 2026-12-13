# 005 — Appearance setting: System, Light or Dark

## Goal
The user can make Kakokite always light or always dark, whatever the iPhone
is set to. A gear button on Log opens a small Settings sheet with one
choice, Appearance: System (the default), Light or Dark. The choice applies
at once and is remembered.

## Milestone
A1 Appearance setting. Builds `S6-settings` and adds the gear button to
`S1`.

## Why
The owner asked for a way to keep the app in Light Mode while the system is
in Dark Mode.

## Scope
The `Kakokite` app target and `KakokiteTests`. No model or schema change.

### 1. `Kakokite/Settings/Appearance.swift` (new)
```swift
/// How the app looks. The raw values are stored and never change.
nonisolated enum Appearance: String, CaseIterable, Sendable, Identifiable {
    case system, light, dark

    /// The UserDefaults key the choice is stored under.
    static let storageKey = "appearance"

    var id: String { rawValue }
    var title: LocalizedStringResource   // "System", "Light", "Dark"
    var colorScheme: ColorScheme?        // nil for .system

    /// The stored choice; anything unknown or missing is `.system`.
    init(storedValue: String?)
}
```

### 2. `Kakokite/Settings/SettingsView.swift` (new)
The sheet `S6`: a `NavigationStack` with the title "Settings" (inline), a
`Form` with one section holding an inline `Picker` labelled "Appearance"
over `Appearance.allCases` (a checkmark marks the selection, so it is not
told by colour alone), the footer "System follows your iPhone's setting.",
and a Done button in the toolbar that dismisses. It reads and writes the
choice with `@AppStorage(Appearance.storageKey)`.

### 3. `Kakokite/KakokiteApp.swift`
Read the choice with `@AppStorage(Appearance.storageKey)` and apply
`.preferredColorScheme(...)` to the root content (both the normal content
and `StoreErrorView`), so a change takes effect immediately everywhere,
including an open sheet. If the sheet does not follow, apply the same
modifier inside `SettingsView` too.

### 4. `Kakokite/Log/LogView.swift`
A toolbar button (top trailing) with the SF Symbol `gearshape` and the
accessibility label "Settings" that presents `SettingsView` as a sheet.
Nothing else on the screen changes.

### 5. `Localizable.xcstrings`
The new strings: "Settings", "Appearance", "System", "Light", "Dark",
"Done", "System follows your iPhone's setting."

## Must not change
The Log screen's layout and behaviour apart from the gear button. The
model, the schema, `LogService`. Signing, bundle ID, entitlements,
versions. The fixture arguments: the appearance is a preference in
UserDefaults in every mode. For screenshots, the standard argument-domain
override sets it without code: launch with `-appearance light` (or `dark`,
`system`) next to the fixture argument.

## Acceptance criteria
1. With `-FixtureData`, Log shows a gear button; tapping it opens Settings
   with Appearance and three options, System selected (`S6-settings`).
2. With the simulator in Dark Mode, choosing Light turns the sheet and the
   Log screen behind it light at once (screenshots of the sheet and of Log
   after Done, with the simulator still in Dark Mode).
3. After quitting and relaunching (no `-appearance` argument), the app is
   still light while the simulator is in Dark Mode.
4. With the simulator in Light Mode, choosing Dark turns the app dark.
5. Choosing System again follows the simulator's appearance.
6. Settings at the largest accessibility text size, with nothing clipped,
   and the gear button has the accessibility label "Settings".
Reset the simulator's stored choice and appearance afterwards.

## Tests
`AppearanceTests`:
- `rawValuesAreStable`: the raw values are "system", "light", "dark".
- `colorSchemes`: system maps to nil, light to `.light`, dark to `.dark`.
- `unknownStoredValueFallsBackToSystem`: nil, "" and "sepia" give
  `.system`; "dark" gives `.dark`.
All 17 existing tests still pass unchanged.
