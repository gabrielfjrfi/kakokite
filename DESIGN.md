# Design

The look of Kakokite, approved by the owner on 14 December 2026. UI plans
build against this file and the mockups in `design/`. The mockups show
intent (layout, hierarchy, colour); where a mockup and a system component
disagree on a detail, the system component wins.

## Feel
Calm and clean, like a health app: system components, white space, one warm
accent. The seven type icons and the app icon are the playful part. Wording
stays plain and matter-of-fact (see `SCREENS.md`).

## Colour
The backgrounds are warm, not the system greys. Text uses the semantic
system label colours. Colour sets are in `Kakokite/Assets.xcassets`.

| Role | Light | Dark | In code |
|---|---|---|---|
| Background (screens, sheets) | `#F6F4F1` | `#121110` | `AppBackground` |
| Surface (cards, rows, type buttons) | `#FFFFFF` | `#1E1C1A` | `AppSurface` |
| Separator (the app's own hairlines) | `#E4DFD9` | `#34302C` | `AppSeparator` |
| Segment track | `#E9E5E0` | `#2B2825` | `AppTrack` |
| Selected option background | `#F3E7DC` | `#33271D` | `AccentTint` |
| Selected segment (raised) | `#FFFFFF` | `#4A443E` | `AppRaised` |
| Text | primary label | same | `.primary` / `Color(.label)` |
| Secondary text | secondary label | same | `.secondary` |
| Accent (toolbar buttons, selected tab, selection, Save and other main buttons, links) | `#9A5B2E` | `#E3A676` | `AccentColor` |
| Fiber (charts only) | `#2C6E91` | `#7DB8D6` | `Fiber` |
| Destructive (delete only) | system red | same | `.red` / `role: .destructive` |
| Swatch outline (1 pt ring on every colour swatch, so black and pale show) | `#C9C1B8` | `#7A726A` | `SwatchOutline` |
| Stool colour swatches (Entry details only; same in both modes, with the swatch outline) | Brown `#7A4A23`, Light brown `#B07C4F`, Dark brown `#4A2C17`, Yellow `#D9B53A`, Green `#5E7D3A`, Black `#1C1A18`, Red `#A8322D`, Pale `#E3DCCB` | same | `StoolBrown` … `StoolPale` |

**Colour is consistent across the whole app, in Light and Dark Mode.** Every
screen, sheet and state uses the colours in this table and nothing else for
backgrounds, surfaces and controls: no system greys beside them, and no
screen that looks different from the rest. Each colour has a Light and a
Dark value, and both are checked in every plan that touches the interface.
A new screen or control that needs a colour not listed here adds it to this
table first.

No type is coloured as good or bad. Nothing is told apart by colour alone:
selection also changes weight or adds an outline.

## Type
San Francisco through the system text styles, always with Dynamic Type:
large title for screen titles, title 2 bold for section headings, headline
for buttons and row titles, body for text and values, subheadline for times
and counts, footnote for descriptions and details.

## Spacing and shape
Screen margin 16. Gap between cards 8 to 14. Corner radius 16 for cards and
buttons, 12 for small controls. Tap targets at least 44 pt. Layouts stack
vertically at accessibility text sizes.

## Type icons
Seven shaded characters, one per type, drawn for this app: image sets
`Type1` to `Type7` in `Kakokite/Assets.xcassets` (vector, 48 pt design
size). All seven use the same browns (`#9C6640`, shade `#74472A`, highlight
`#C08A5E`). They are decorative: the number and description always sit next
to the icon, and the icon is hidden from VoiceOver.

## App icon
A smiling orange kite (`#F0702A`) on cream (`#F8E1BE`), a play on the name:
`AppIcon` in the asset catalog.

## Mockups (`design/`)
| Screen | File |
|---|---|
| S1 Log, just logged | `s1-log.jpg` (dark: `s1-log-dark.jpg`) |
| S1 Log, nothing today | `s1-log-empty.jpg` |
| S2 History | `s2-history.jpg` |
| S3 Entry sheet | `s3-entry.jpg` |
| S4 Trends | `s4-trends.jpg` |
| S4 Trends, Apple Health not connected | `s4-trends-nohealth.jpg` |
| S5 Report | `s5-report.jpg` |
| Style guide, type icons | `style-guide.jpg`, `type-icons.jpg` |

Decisions shown in the mockups: type buttons in a two-column grid of cards that are all
the same size (type 7 sits alone in the last row, left column); Trends plots each movement as a dot by day and type, above
fiber bars against the target, with a weekly table as the text equivalent;
in the entry sheet, tapping a selected option again clears it.
