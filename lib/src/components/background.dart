import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation/background_type.dart';
import '../internal/background_painter.dart';
import '../internal/static_raster.dart';

/// Paints behind the child; never rewrites child styles or intercepts input.
class IslandBackground extends StatelessWidget {
  const IslandBackground({
    super.key,
    this.type = IslandBackgroundType.cream,
    this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = BorderRadius.zero,
    this.sceneScale = 1,
  }) : assert(sceneScale > 0);
  final IslandBackgroundType type;
  final Widget? child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final double sceneScale;
  @override
  Widget build(BuildContext context) {
    final scene =
        type == IslandBackgroundType.sweetCorner ||
        type == IslandBackgroundType.coffeeBreak;
    final content = Stack(
      children: [
        Positioned.fill(
          // A pattern is thousands of shapes that never change for a type and
          // size, and a scene is a drawing of hundreds of curves, so both are
          // kept as an image. A scene's artwork loads later; its arrival is a
          // repaint, after which the image is taken again.
          child: RepaintBoundary(
            child: StaticRaster(
              child: CustomPaint(
                painter: BackgroundPainter(type),
                child: scene
                    // An enlarged scene stays inside the box, as a
                    // background image does.
                    ? ExcludeSemantics(
                        child: ClipRect(
                          child: Transform.scale(
                            scale: sceneScale,
                            child: SvgPicture.asset(
                              'assets/scenes/${type.referenceName}.svg',
                              package: 'animal_island_ui',
                              fit: sceneScale == 1
                                  ? BoxFit.cover
                                  : BoxFit.fitWidth,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ),
        ),
        Padding(padding: padding, child: child ?? const SizedBox.expand()),
      ],
    );
    if (borderRadius == BorderRadius.zero) return content;
    return ClipRRect(borderRadius: borderRadius, child: content);
  }
}
