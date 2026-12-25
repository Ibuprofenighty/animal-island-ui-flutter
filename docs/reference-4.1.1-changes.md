# Reference changes: previous pin to v4.1.1

Scope record for catching up to the reference release v4.1.1 (`deb2de38fb988338bdab901bb655e39861229a5c`, 2026-12-13) from the previous pin (`d161f45a58749234777403dbdbd31222e233e81d`, 2026-11-24). Read from the upstream diff on 2026-12-24: 30 commits, 61 files under `src`, `demo` and `package.json`.

This is a list of what changed upstream and what each item means here. It is not evidence that any item is implemented or matches the reference; status is tracked in `docs/ACCEPTANCE.md` as each item is closed.

Disposition:

- **take over**: reproduce in the Flutter library or Gallery.
- **check**: observe the live reference first; the Flutter side may already behave this way or the change may not apply.
- **not applicable**: a React, browser or build concern with no Flutter counterpart.

## Library

| Component | Upstream change | Disposition |
|---|---|---|
| Chart | Canvas fits a narrow container without horizontal scrolling; narrow geometry and labels stay inside the plot. This also shortens labels at ordinary widths: vertical-axis ticks hold 4 characters (`1,200` reads `1,2…`), bar categories 6, pie labels 3 or 4 | taken over as the reference has it |
| Chart | Axis ticks with only one explicit bound pick readable steps (min 0 with data 3–7 gives 0, 2, 4, 6, 8) | taken over |
| Chart | Candles use an explicit series or point colour; the candle legend swatch defaults to the rising colour; the 2px minimum candle width is dropped | taken over for the series colour; a candle has no colour of its own in the reference type either. The default rising colour is the registered `#da7166` on light |
| Chart | First visible render plays a drawing animation; `entryDuration` in ms, default 800, 0 skips it; follows reduced motion | taken over as `Duration? entryDuration` with the declared durations, curve and stagger; texts stay opaque instead of fading (readable motion). Leaving the viewport completes a running drawing. Not watched beside the live reference |
| Chart | Gauge needle sweeps from zero on entry and turns smoothly on updates; `gaugeNeedleAnimation` boolean or `{duration}`, default 350 ms | taken over as `Duration? gaugeNeedleDuration`; `Duration.zero` stands for `{duration: 0}`, and `false` is that together with `entryDuration: Duration.zero`. Not watched beside the live reference |
| Chart | Arc progress grows from an empty track and animates updates; `arcbarAnimation` boolean or `{duration}`, default 350 ms | taken over as `Duration? arcProgressDuration`, mapped like the needle. Not watched beside the live reference |
| Chart | Candlestick tools, each independently switchable: volume sub-chart, 5-period moving average, hand-drawn trend lines. Controlled `candleFeatures`, uncontrolled `defaultCandleFeatures`, `onCandleFeaturesChange`; `'advanced'` enables all three. Candle data gains optional `volume` | taken over as `Set<IslandChartCandleFeature>? candleFeatures`, `initialCandleFeatures` and `onCandleFeaturesChanged`; `IslandChartCandleFeature.values.toSet()` stands for `'advanced'`. The moving average is painted over the candles, as the reference does. Volume bars are opaque since 0.5.1: at the reference 0.7 opacity the default colours measured 2.12–2.15:1 on light and 2.52–2.53:1 on dark; opaque they measure 3.01–3.10:1 and 3.59–3.78:1 ([DESIGN](DESIGN.md#measured-color-differences)) |
| Chart | Candlestick toolbar, volume maximum tick, trend-line drawing editor | taken over from the pinned source and its tests: two clicks or arrow keys with Enter, Escape cancels, undo removes the latest line; the reference has no line selection and none was added. The focus outline of the drawing area is solid, not dashed. The volume maximum is hidden when it does not fit left of the axis. Not watched beside the live reference |
| Chart | Tooltip adjustments | taken over with the narrow geometry: placement no longer depends on a scroll offset |
| Chart | Data table (`details`) opens and closes with a 0.3s height transition | taken over; with reduced motion it switches at once |
| Progress | `tone` preset: `mint` (default), `yellow` `#fdca49`, `green` `#87bf43`, `brown` `#9a835a`, `pink` `#f8a6b2`; explicit `color` and `variant` win over `tone` | taken over; the fills are the reference values and each tone carries the 2px same-hue edge of the mint fill, deepened to 3:1 on the track (`docs/DESIGN.md`) |
| Table | Row hover background `#d6f0ea` to warm sand `#ece4cc` | taken over |
| Scrollbar | `thumbSize` 0 hides the scrollbar while content still scrolls; negative and non-finite values are normalised | taken over for the 0 case; a negative or non-finite value is an assertion failure here instead of being clamped or replaced by the default. The corner where two filled tracks meet takes the track colour, as upstream |
| Image | Smaller default frame and preview corner radius; preview close button and image stay inside the visible area | taken over |
| NoData | Falls back to the inbox icon when the installed icon package lacks the empty-box icon | not applicable; the empty-box glyph is a bundled asset of this library (`IslandGlyph.noData`), so the missing-export case cannot occur |
| Drawer, Modal, Upload | Heights use `svh` so mobile browser bars do not cover the bottom edge | no change; the Flutter view is laid out in the visible viewport, so the `vh`/`svh` difference does not arise. Not verified on a mobile browser (mobile verification is later) |
| Avatar | Layout effect swapped for a server-safe variant | not applicable |
| Time | Locale import path given an explicit extension | not applicable |
| Icons | `naive-icons` 1.17.0 to 1.18.0 | taken over by re-import: 945 glyphs, 9 added, 45 redrawn; two interior strokes keep upstream paint by owner decision of 2026-12-24 |

## Gallery

| Page | Upstream change | Disposition |
|---|---|---|
| Chart | The per-type chart pages are merged into one page, `Chart 图表`, with a type switcher; old per-type links open the merged page at that type | taken over: one page with the sticky switcher, the overview without its former type cards, and one selected type at a time; the 19 links open it and a demo state stays while the type changes, as observed in a local build of the 4.1.1 demo. Switcher boxes and sticky offsets agree within 0.1px with that build at 1440x1000 and 375x812 (host test) |
| Chart | Animated examples: entry duration Select and 重播入场动画 button on one example per type, a gauge and an arc demo that steps its reading and switches the update duration, the disclosure chevron and its 0.3s height animation | taken over. The height animation follows the declared value; it could not be observed running |
| Chart | API table: rows for the entry, needle, arc and candle parameters, new `animated` text | taken over with the Dart names |
| Chart | Candlestick demo gains market data with volume and the tool switches; description text updated | taken over: the 30-day example with all tools, volume in the base example, and the volume-only example |
| Navigation | `isNew` markers removed from Background, NoData, Badge, CountUp | taken over; the menu has 45 entries and the inventory lists the 19 chart links apart |
| Home | Hero version read from the package version instead of a fixed `v3.0.0` | taken over; the version comes from `pubspec.yaml` |
| Progress | New "all tones at 70%" row and four tone examples; `tone` row in the API table | taken over |
| Scrollbar | API table text mentions that 0 hides the scrollbar | taken over |
| Skill | Page description text edited | no change; the removed sentence about the entry Loading was not in the Flutter-adapted text |

## Not taken over

Build, release and repository housekeeping upstream: commit-message hooks, bundle import check, demo deployment workflow, README badges and links.

## Outside this pin

On 2026-12-24 upstream `main` was 10 commits past the v4.1.1 tag and unreleased: form validation and reset, overlay focus and dismissal, popup positioning and keyboard navigation, date selection, table scrolling, upload ordering and request failures, the pagination quick jumper, and Loading under reduced motion. The live reference does not serve them, so they cannot be observed there. They are left for the next upstream release.
