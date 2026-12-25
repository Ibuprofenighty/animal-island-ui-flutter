import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import '../../../shared/palette.dart';
import 'data.dart';
import 'widgets.dart';

const _ease = Cubic(0.4, 0, 0.2, 1);

/// Reference `ChartTypeSwitcher` (demo.module.less `.switcher`): 全部 and the
/// 19 types; the page below shows only the selected one.
class ChartTypeSwitcher extends StatelessWidget {
  const ChartTypeSwitcher({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  /// Null is 全部.
  final IslandChartType? selected;
  final ValueChanged<IslandChartType?> onSelect;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: '图表类型切换',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: GalleryPalette.demoSurface,
        border: Border.all(color: GalleryPalette.rule),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _SwitcherButton(
            label: '全部',
            active: selected == null,
            onPressed: () => onSelect(null),
          ),
          for (final page in chartPages)
            // Reference `title`, shown as other native titles are.
            IslandTooltip(
              message: page.fullLabel,
              child: _SwitcherButton(
                label: page.label,
                active: selected == page.type,
                onPressed: () => onSelect(page.type),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Reference `.switcher-button`: 13px / 600 / 1.6 in a `6px 14px` pill with a
/// 1.5px border; fill, border and text change over 0.2s.
class _SwitcherButton extends StatefulWidget {
  const _SwitcherButton({
    required this.label,
    required this.active,
    required this.onPressed,
  });
  final String label;
  final bool active;
  final VoidCallback onPressed;
  @override
  State<_SwitcherButton> createState() => _SwitcherButtonState();
}

class _SwitcherButtonState extends State<_SwitcherButton> {
  bool hover = false, focus = false;
  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    const tokens = IslandTokens.light;
    final (fill, border, ink) = switch ((widget.active, hover)) {
      (true, false) => (tokens.leaf, tokens.leaf, tokens.onLeaf),
      (true, true) => (
        GalleryPalette.chartSwitcherActiveHover,
        GalleryPalette.chartSwitcherActiveHover,
        tokens.onLeaf,
      ),
      (false, true) => (tokens.paper, tokens.link, tokens.link),
      (false, false) => (
        tokens.paper,
        GalleryPalette.rule,
        GalleryPalette.storyInk,
      ),
    };
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (value) => setState(() => hover = value),
      onShowFocusHighlight: (value) => setState(() => focus = value),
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
        button: true,
        // Reference `aria-current`.
        selected: widget.active,
        label: widget.label,
        onTap: widget.onPressed,
        child: ExcludeSemantics(
          child: GestureDetector(
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: duration,
              curve: _ease,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              foregroundDecoration: focus
                  ? ShapeDecoration(
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: tokens.focus,
                          width: 2,
                          strokeAlign: BorderSide.strokeAlignOutside + 2,
                        ),
                      ),
                    )
                  : null,
              decoration: BoxDecoration(
                color: fill,
                border: Border.all(
                  color: border,
                  width: IslandTheme.borderWidth(context, 1.5),
                ),
                borderRadius: BorderRadius.circular(50),
              ),
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: _ease,
                style: DefaultTextStyle.of(context).style.copyWith(
                  fontSize: 13,
                  height: 1.6,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
                child: ChartLineText(widget.label, style: const TextStyle()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reference `.switcher { position: sticky }`: [header] stands 20px above
/// [body] and stays near the top of the page while the body scrolls under it.
class ChartStickyLayout extends StatefulWidget {
  const ChartStickyLayout({
    super.key,
    required this.header,
    required this.body,
  });
  final Widget header, body;
  @override
  State<ChartStickyLayout> createState() => _ChartStickyLayoutState();
}

class _ChartStickyLayoutState extends State<ChartStickyLayout> {
  final _header = GlobalKey();

  /// Tab moves to the header first whatever the scroll offset, as in the
  /// document order of the reference.
  final _order = OrderedTraversalPolicy();
  late final _bodyOrder = ReadingOrderTraversalPolicy(
    requestFocusCallback: _focusBelowHeader,
  );

  /// Moves focus as usual, then scrolls a target out from under the header.
  void _focusBelowHeader(
    FocusNode node, {
    ScrollPositionAlignmentPolicy? alignmentPolicy,
    double? alignment,
    Duration? duration,
    Curve? curve,
  }) {
    FocusTraversalPolicy.defaultTraversalRequestFocusCallback(
      node,
      alignmentPolicy: alignmentPolicy,
      alignment: alignment,
      duration: duration,
      curve: curve,
    );
    final header = _header.currentContext?.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (header is! RenderBox || position == null) return;
    // 8px clears a focus ring.
    final edge = header.localToGlobal(Offset(0, header.size.height)).dy + 8;
    final hidden = edge - node.rect.top;
    if (hidden > 0) {
      position.jumpTo(
        math.max(position.minScrollExtent, position.pixels - hidden),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Reference `top: -20px` (-8px to 768px) counts from the content box of
    // the page, whose top padding below the mobile bar or the window top is
    // 16 or 32: the header rests 8 or 12px under that edge.
    final narrow = width <= 768;
    final top = (width < 768 ? 16.0 : 32.0) + (narrow ? -8 : -20);
    return FocusTraversalGroup(
      policy: _order,
      child: _StickyLayout(
        top: top,
        position: Scrollable.maybeOf(context)?.position,
        children: [
          FocusTraversalOrder(
            order: const NumericFocusOrder(0),
            child: FocusTraversalGroup(
              child: Stack(
                key: _header,
                fit: StackFit.passthrough,
                clipBehavior: Clip.none,
                children: [
                  // Reference `::before`: 14px (10px to 768px) of blur above
                  // the header, 1px of it over the border, for the content
                  // that scrolls through the gap. Painted first, so it blurs the
                  // page and not the white of the header.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: narrow ? -9 : -13,
                    height: narrow ? 9 : 13,
                    child: IgnorePointer(
                      child: ClipRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                  widget.header,
                ],
              ),
            ),
          ),
          FocusTraversalOrder(
            order: const NumericFocusOrder(1),
            child: FocusTraversalGroup(policy: _bodyOrder, child: widget.body),
          ),
        ],
      ),
    );
  }
}

/// A header (first child) over a body (second child). The layout is that of
/// a column; only the painted, hit-tested position of the header follows the
/// scroll offset, so scrolling lays nothing out.
class _StickyLayout extends MultiChildRenderObjectWidget {
  const _StickyLayout({
    required this.top,
    required this.position,
    required super.children,
  });
  final double top;
  final ScrollPosition? position;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStickyLayout(top, position);
  @override
  void updateRenderObject(BuildContext context, _RenderStickyLayout object) {
    object
      ..top = top
      ..position = position;
  }
}

class _StickyChild extends ContainerBoxParentData<RenderBox> {}

class _RenderStickyLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _StickyChild>,
        RenderBoxContainerDefaultsMixin<RenderBox, _StickyChild> {
  _RenderStickyLayout(this._top, this._position);

  /// Reference `.switcher` bottom margin.
  static const gap = 20.0;

  double _top;
  set top(double value) {
    if (value == _top) return;
    _top = value;
    _moved();
  }

  ScrollPosition? _position;
  set position(ScrollPosition? value) {
    if (value == _position) return;
    if (attached) _position?.removeListener(_moved);
    _position = value;
    if (attached) _position?.addListener(_moved);
    _moved();
  }

  void _moved() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(_moved);
  }

  @override
  void detach() {
    _position?.removeListener(_moved);
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _StickyChild) child.parentData = _StickyChild();
  }

  RenderBox get _header => firstChild!;
  RenderBox get _body => lastChild!;

  /// How far the header has left its place at the top of this box.
  double get _shift {
    final viewport = RenderAbstractViewport.maybeOf(this);
    if (viewport == null) return 0;
    final top = MatrixUtils.transformPoint(
      getTransformTo(viewport),
      Offset.zero,
    ).dy;
    return (_top - top).clamp(0, math.max(0, _body.size.height));
  }

  Offset _offsetOf(RenderBox child) => child == _header
      ? Offset(0, _shift)
      : Offset(0, _header.size.height + gap);

  @override
  void performLayout() {
    final box = BoxConstraints.tightFor(width: constraints.maxWidth);
    _header.layout(box, parentUsesSize: true);
    _body.layout(box, parentUsesSize: true);
    size = constraints.constrain(
      Size(constraints.maxWidth, _header.size.height + gap + _body.size.height),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = _offsetOf(child);
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(_body, offset + _offsetOf(_body));
    context.paintChild(_header, offset + _offsetOf(_header));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in [_header, _body]) {
      final hit = result.addWithPaintOffset(
        offset: _offsetOf(child),
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      );
      if (hit) return true;
    }
    return false;
  }
}
