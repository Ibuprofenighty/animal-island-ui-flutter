import 'package:flutter/material.dart';

import '../foundation/recipes/divider.dart';
import '../internal/static_raster.dart';
import '../internal/wave.dart';

/// Line style of an [IslandDivider] without an icon.
enum IslandDividerVariant {
  /// 2px brown dashes on a 12px rhythm (the default).
  dashedBrown,

  /// 1px solid line.
  thin,

  /// 1px fine dashes on a 6px rhythm.
  hairline,

  /// Yellow 40px-period wave line.
  waveYellow,

  /// Teal 120px-period squiggle.
  squiggle,

  /// 24px-high double-layer mint ocean wave; [IslandDivider.animated] drifts it.
  oceanWave,
}

/// Decorative separator; adds no semantics node.
class IslandDivider extends StatelessWidget {
  const IslandDivider({
    super.key,
    this.variant = IslandDividerVariant.dashedBrown,
    this.animated = true,
    this.iconBuilder,
    this.iconSize = 24,
    this.iconGap = 8,
  }) : assert(iconSize > 0),
       assert(iconGap >= 0);

  /// Line style; ignored when [iconBuilder] is set.
  final IslandDividerVariant variant;

  /// Whether the [IslandDividerVariant.oceanWave] wave drifts. It plays only
  /// while visible and motion is enabled, and otherwise keeps a static wave.
  /// Other variants ignore it.
  final bool animated;

  /// A builder gives each repeated decorative slot its own widget identity.
  final WidgetBuilder? iconBuilder;

  /// Icon edge length and the connector gap between repeated icons.
  final double iconSize, iconGap;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: iconBuilder == null
        ? SizedBox(
            width: double.infinity,
            height: switch (variant) {
              IslandDividerVariant.thin || IslandDividerVariant.hairline => 1,
              IslandDividerVariant.waveYellow => 14,
              IslandDividerVariant.squiggle => 10,
              IslandDividerVariant.dashedBrown => 12,
              IslandDividerVariant.oceanWave => 24,
            },
            child: variant == IslandDividerVariant.oceanWave
                ? OceanWave(color: DividerColors.oceanWave, animated: animated)
                : CustomPaint(painter: _DividerPainter(variant)),
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final count = (constraints.maxWidth / (iconSize + iconGap))
                  .floor()
                  .clamp(1, 1 << 30);
              // A full row of small vector glyphs is kept as one image.
              return ClipRect(
                child: StaticRaster(
                  child: SizedBox(
                    height: iconSize,
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: 0,
                      maxWidth: count * iconSize + (count - 1) * iconGap,
                      child: Row(
                        children: [
                          for (var i = 0; i < count; i++) ...[
                            SizedBox(
                              width: iconSize,
                              height: iconSize,
                              child: iconBuilder!(context),
                            ),
                            if (i < count - 1)
                              SizedBox(
                                width: iconGap,
                                child: Center(
                                  child: Container(
                                    width: 4,
                                    height: 2,
                                    color: DividerColors.iconGap,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
  );
}

class _DividerPainter extends CustomPainter {
  const _DividerPainter(this.variant);
  final IslandDividerVariant variant;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke;
    final path = Path();
    switch (variant) {
      case IslandDividerVariant.oceanWave:
        return;
      case IslandDividerVariant.thin:
        paint
          ..color = DividerColors.thin
          ..strokeWidth = 1;
        path
          ..moveTo(0, .5)
          ..lineTo(size.width, .5);
      case IslandDividerVariant.hairline:
      case IslandDividerVariant.dashedBrown:
        final thin = variant == IslandDividerVariant.hairline;
        paint
          ..color = thin ? DividerColors.hairline : DividerColors.dashedBrown
          ..strokeWidth = thin ? 1 : 2;
        final step = thin ? 6.0 : 12.0;
        // Reference `background-position: center`: one tile is centred, so
        // the dash phase is symmetric and both ends may show partial dashes.
        final start = ((size.width - step) / 2) % step - step;
        for (double x = start; x < size.width; x += step) {
          path
            ..moveTo(x, size.height / 2)
            ..lineTo(x + step / 2, size.height / 2);
        }
      case IslandDividerVariant.waveYellow:
        paint
          ..color = DividerColors.waveYellow
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        final start = ((size.width - 40) / 2) % 40 - 40;
        path.moveTo(start, 7);
        for (double x = start; x < size.width; x += 40) {
          path
            ..quadraticBezierTo(x + 10, 0, x + 20, 7)
            ..quadraticBezierTo(x + 30, 14, x + 40, 7);
        }
      case IslandDividerVariant.squiggle:
        paint
          ..color = DividerColors.squiggle
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        final start = ((size.width - 120) / 2) % 120 - 120;
        path.moveTo(start, 2.5);
        for (double x = start; x < size.width; x += 120) {
          path
            ..cubicTo(x + 30, 2.5, x + 30, 7.5, x + 60, 7.5)
            ..cubicTo(x + 90, 7.5, x + 90, 2.5, x + 120, 2.5);
        }
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DividerPainter old) => old.variant != variant;
}
