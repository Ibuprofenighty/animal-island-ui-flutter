import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import '../../../shared/palette.dart';
import '../../../shared/story.dart';
import 'example.dart';

const _ease = Cubic(0.4, 0, 0.2, 1);
const _short = Duration(milliseconds: 200);

/// CSS margin collapsing between adjacent blocks: a block whose leading
/// margin is [margin] after a sibling that already left [preceding] adds only
/// the difference, so the gap is the larger margin, not the sum.
double collapseMargin(double margin, double preceding) =>
    math.max(0, margin - preceding);

/// Reference `.note` bottom margin (`margin: 12px 0 20px`).
const chartNoteSpaceAfter = 20.0;

/// Reference `.gallery` bottom margin (`margin: 24px 0 32px`).
const chartGallerySpaceAfter = 32.0;

/// Opens another Gallery route through the app router (reference
/// `<a href="#/chart-…">`). Hosts without a router ignore it.
void openGalleryRoute(BuildContext context, String id) {
  final provider = Router.maybeOf(context)?.routeInformationProvider;
  if (provider is PlatformRouteInformationProvider) {
    provider.didPushRouteInformation(RouteInformation(uri: Uri(path: '/$id')));
  }
}

/// Reference demo text with a fixed CSS `line-height`: every line box has
/// that height and is placed by the primary font, so a line mixing Latin and
/// CJK runs is as tall as an all-CJK one. [StoryText] keeps the fractional
/// line pitch (13px / 1.8 is 23.4px a line, not Flutter's whole 23px) and
/// the browser's baseline, so wrapped notes and descriptions do not pull the
/// following blocks up.
class ChartLineText extends StatelessWidget {
  const ChartLineText(
    this.text, {
    super.key,
    required this.style,
    this.underline,
  });
  final String text;
  final TextStyle style;

  /// Colour of a link underline.
  final Color? underline;
  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: style,
    child: StoryText(text, underline: underline),
  );
}

/// Reference demo.module.less `.note` (margin 12 0 20, 13px / 1.8).
class ChartNote extends StatelessWidget {
  const ChartNote(this.text, {super.key, this.status = false});
  final String text;

  /// Reference `role="status"`: announced when it changes.
  final bool status;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: chartNoteSpaceAfter),
    child: Semantics(
      liveRegion: status,
      child: ChartLineText(
        text,
        style: const TextStyle(
          fontSize: 13,
          height: 1.8,
          color: GalleryPalette.chartNote,
        ),
      ),
    ),
  );
}

/// Reference `sectionTitleStyle` used inside a section (18 / 600 #725d42).
class ChartSectionTitle extends StatelessWidget {
  const ChartSectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: GalleryPalette.storyInk,
      ),
    ),
  );
}

/// Reference CSS grid of equal `minmax(0, 1fr)` columns, rows aligned to
/// the start (`align-items: start`).
class ChartGrid extends StatelessWidget {
  const ChartGrid({
    super.key,
    required this.columns,
    required this.children,
    this.rowGap = 24,
    this.columnGap = 20,
  });
  final int columns;
  final double rowGap, columnGap;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: columnGap,
          children: [
            for (var j = i; j < i + columns; j++)
              Expanded(
                child: j < children.length ? children[j] : const SizedBox(),
              ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: rowGap,
      children: rows,
    );
  }
}

/// Reference gallery.module.less `.gallery`: a headed block of examples with
/// a bottom rule, laid out by its own width (container queries).
class ChartGallerySection extends StatelessWidget {
  const ChartGallerySection({
    super.key,
    required this.semanticLabel,
    required this.title,
    required this.body,
    required this.children,
    this.comparison = false,
    this.footer,
    this.precedingMargin = 0,
  });
  final String semanticLabel, title, body;
  final List<Widget> children;

  /// Reference `.comparison-grid`: two columns, never four.
  final bool comparison;
  final Widget? footer;

  /// Space the previous sibling already leaves below itself; the reference
  /// 24px top margin collapses with it.
  final double precedingMargin;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    child: Container(
      margin: EdgeInsets.only(
        top: collapseMargin(24, precedingMargin),
        bottom: chartGallerySpaceAfter,
      ),
      padding: const EdgeInsets.only(bottom: 28),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: GalleryPalette.rule)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final columns = width <= 719
              ? 1
              : (!comparison && width >= 1400 ? 4 : 2);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: ChartLineText(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                          color: GalleryPalette.demoStrongInk,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ChartLineText(
                      body,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.8,
                        color: GalleryPalette.chartGalleryBody,
                      ),
                    ),
                  ],
                ),
              ),
              ChartGrid(columns: columns, children: children),
              ?footer,
            ],
          );
        },
      ),
    ),
  );
}

/// Reference `entryDurations` (null: the chart's default).
const _entryDurations = [
  IslandOption(value: 'default', label: '入场 · 默认'),
  IslandOption(value: '1200', label: '入场 · 1.2 秒'),
  IslandOption(value: '2000', label: '入场 · 2 秒'),
];

/// Reference `ChartGalleryItem`: the chart, a 查看配置 disclosure and, when
/// [replayable], the entry duration and replay controls; in the overview a
/// link to the type instead.
class ChartGalleryItem extends StatefulWidget {
  const ChartGalleryItem({
    super.key,
    required this.example,
    this.link,
    this.replayable = false,
    this.controls,
  });
  final ChartExample example;

  /// Link text and target route of the overview showcase.
  final (String, String)? link;
  final bool replayable;

  /// Reference `children`: a row between the chart and its actions.
  final Widget? controls;
  @override
  State<ChartGalleryItem> createState() => _ChartGalleryItemState();
}

class _ChartGalleryItemState extends State<ChartGalleryItem> {
  int replay = 0;
  String duration = 'default';

  @override
  Widget build(BuildContext context) {
    final base = widget.example;
    final milliseconds = widget.replayable ? int.tryParse(duration) : null;
    final example = milliseconds == null
        ? base
        : ChartExample(
            base.id,
            base.title,
            base.description,
            base.spec.copyWith(
              entryDuration: Duration(milliseconds: milliseconds),
            ),
          );
    return Semantics(
      container: true,
      label: '${example.title}示例',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Reference `key={`${duration}-${replay}`}`: a new chart draws again.
          KeyedSubtree(
            key: ValueKey('$duration-$replay'),
            child: example.chart(),
          ),
          ?widget.controls,
          ChartActions(
            disclosure: '查看配置',
            code: example.code,
            trailing: [
              if (widget.replayable) ...[
                IslandSelect<String>(
                  label: '入场动画时长',
                  options: _entryDurations,
                  value: duration,
                  onChanged: (value) =>
                      setState(() => duration = value ?? duration),
                ),
                IslandButton(
                  size: IslandSize.small,
                  onPressed: () => setState(() => replay++),
                  child: const Text('重播入场动画'),
                ),
              ],
              if (widget.link case (final text, final route))
                ChartPressable(
                  label: text,
                  link: true,
                  onPressed: () => openGalleryRoute(context, route),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Reference `.actions`: items spread to both ends with `gap: 4px 12px`,
/// wrapping, 8px under the previous block.
class ChartActionRow extends StatelessWidget {
  const ChartActionRow({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: DefaultTextStyle.merge(
      style: const TextStyle(
        fontSize: 12,
        color: GalleryPalette.chartActionInk,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 4,
        children: children,
      ),
    ),
  );
}

/// Reference `.actions` with its `<details>` code disclosure first; the open
/// disclosure takes a whole row and the [trailing] items follow under it.
class ChartActions extends StatefulWidget {
  const ChartActions({
    super.key,
    required this.disclosure,
    required this.code,
    this.trailing = const [],
  });
  final String disclosure, code;
  final List<Widget> trailing;
  @override
  State<ChartActions> createState() => _ChartActionsState();
}

class _ChartActionsState extends State<ChartActions>
    with SingleTickerProviderStateMixin {
  bool open = false;

  /// Reference `::details-content { transition: height 0.3s }`.
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final _height = CurvedAnimation(
    parent: _reveal,
    curve: _ease,
    reverseCurve: _ease.flipped,
  );

  void _toggle() {
    setState(() => open = !open);
    if (MediaQuery.disableAnimationsOf(context)) {
      _reveal.value = open ? 1 : 0;
    } else {
      open ? _reveal.forward() : _reveal.reverse();
    }
  }

  @override
  void dispose() {
    _height.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChartActionRow(
    children: [
      AnimatedBuilder(
        animation: _reveal,
        builder: (context, code) {
          final shown = open || !_reveal.isDismissed;
          return SizedBox(
            width: shown ? double.infinity : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ChartPressable(
                  label: widget.disclosure,
                  expanded: open,
                  onPressed: _toggle,
                ),
                if (shown)
                  // Reference `[open] summary { margin-bottom: 8px }`.
                  Padding(
                    padding: EdgeInsets.only(top: open ? 8 : 0),
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.topLeft,
                        heightFactor: _height.value,
                        child: code,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        // The library CodeBlock keeps `.wrapper { margin: 1em 0 }` (12px at
        // the 12px `.actions` size). The clipped details content holds both
        // margins, so the block starts 8 + 12 under the summary.
        child: IslandCodeBlock(
          code: widget.code,
          margin: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
      ...widget.trailing,
    ],
  );
}

/// Keys of a focused reference `<a>`: Enter follows it; Space scrolls the
/// page as in a browser instead of activating it.
const _linkKeys = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.space): ScrollIntent(
    direction: AxisDirection.down,
    type: ScrollIncrementType.page,
  ),
  SingleActivator(LogicalKeyboardKey.space, shift: true): ScrollIntent(
    direction: AxisDirection.up,
    type: ScrollIncrementType.page,
  ),
};

/// Reference `summary` / `.actions a`: radius 12, `#f0e8d8` hover over 0.2s,
/// 2px focus ring 2px outside. A link has 8px padding; a disclosure
/// ([expanded] set) `8px 12px 8px 10px` and a chevron 6px before its label.
class ChartPressable extends StatefulWidget {
  const ChartPressable({
    super.key,
    required this.label,
    required this.onPressed,
    this.expanded,
    this.link = false,
  });
  final String label;
  final bool? expanded;
  final bool link;
  final VoidCallback onPressed;
  @override
  State<ChartPressable> createState() => _ChartPressableState();
}

class _ChartPressableState extends State<ChartPressable> {
  bool hover = false, focus = false;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final expanded = widget.expanded;
    final style = TextStyle(
      height: 1.6,
      color: expanded != null ? GalleryPalette.chartSummaryInk : null,
    );
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (value) => setState(() => hover = value),
      onShowFocusHighlight: (value) => setState(() => focus = value),
      shortcuts: widget.link ? _linkKeys : null,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed();
            return null;
          },
        ),
      },
      child: Semantics(
        container: true,
        button: !widget.link,
        link: widget.link,
        expanded: expanded,
        label: widget.label,
        child: ExcludeSemantics(
          child: GestureDetector(
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: reduced ? Duration.zero : _short,
              curve: _ease,
              padding: expanded != null
                  ? const EdgeInsets.fromLTRB(10, 8, 12, 8)
                  : const EdgeInsets.all(8),
              foregroundDecoration: focus
                  ? BoxDecoration(
                      border: Border.all(
                        color: IslandTokens.light.focus,
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignOutside + 2,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    )
                  : null,
              decoration: BoxDecoration(
                color: hover
                    ? GalleryPalette.chartActionHover
                    : GalleryPalette.chartActionHover.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (expanded != null) _SummaryMarker(open: expanded),
                  Flexible(
                    child: ChartLineText(
                      widget.label,
                      style: style,
                      underline: widget.link
                          ? GalleryPalette.chartActionInk
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reference `summary::before`: a 6px box with a 1.5px right and bottom
/// border, `translateY(-1px) rotate(-45deg)`, turned to 45deg over 0.2s when
/// open.
class _SummaryMarker extends StatelessWidget {
  const _SummaryMarker({required this.open});
  final bool open;
  @override
  Widget build(BuildContext context) {
    final side = BorderSide(
      color: GalleryPalette.chartSummaryInk,
      width: IslandTheme.borderWidth(context, 1.5),
    );
    return Transform.translate(
      offset: const Offset(0, -1),
      child: AnimatedRotation(
        turns: open ? 1 / 8 : -1 / 8,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _short,
        curve: _ease,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            border: Border(right: side, bottom: side),
          ),
        ),
      ),
    );
  }
}
