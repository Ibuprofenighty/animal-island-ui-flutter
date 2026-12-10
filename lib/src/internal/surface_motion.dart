import 'package:flutter/widgets.dart';

/// Rounds a pure translation to whole device pixels so glyphs and vector
/// edges of one moving surface land on the same pixel phase in every frame.
Offset snapToDevicePixels(Offset offset, double devicePixelRatio) => Offset(
  (offset.dx * devicePixelRatio).roundToDouble() / devicePixelRatio,
  (offset.dy * devicePixelRatio).roundToDouble() / devicePixelRatio,
);

/// Resampling for a surface moved by [transform].
///
/// A filtered transform draws its child into an offscreen layer in every
/// frame. That keeps glyphs and edges on one pixel phase while the surface
/// sits between device pixels, and is wasted work once it lies on whole
/// device pixels without scaling (every unmoved surface does), where the
/// child paints directly with the same result.
FilterQuality? motionFilter(Matrix4 transform, double devicePixelRatio) {
  final m = transform.storage;
  final dx = m[12] * devicePixelRatio, dy = m[13] * devicePixelRatio;
  final rests =
      dx == dx.roundToDouble() &&
      dy == dy.roundToDouble() &&
      m[0] == 1 &&
      m[5] == 1 &&
      m[1] == 0 &&
      m[4] == 0;
  return rests ? null : FilterQuality.low;
}

/// Moves one readable surface. Never fades, clones, or inspects its contents.
/// The caller owns visibility, timers, focus, and the animation timeline.
class SurfaceMotion extends StatelessWidget {
  const SurfaceMotion({
    super.key,
    required this.progress,
    required this.child,
    this.offset = Offset.zero,
    this.beginScale = 1,
    this.pulse = false,
    this.alignment = Alignment.center,
  });
  final double progress, beginScale;
  final Offset offset;
  final bool pulse;
  final Alignment alignment;
  final Widget child;
  static double bounce(double progress) {
    final t = progress.clamp(0.0, 1.0);
    return t < .6
        ? 1 + .08 * Curves.easeOut.transform(t / .6)
        : 1.08 - .08 * Curves.easeInOut.transform((t - .6) / .4);
  }

  @override
  Widget build(BuildContext context) {
    final t = MediaQuery.disableAnimationsOf(context) ? 1.0 : progress;
    final scale = pulse ? bounce(t) : beginScale + (1 - beginScale) * t;
    final translation = offset * (1 - t);
    final transform = Matrix4.translationValues(
      translation.dx,
      translation.dy,
      0,
    )..scaleByDouble(scale, scale, 1, 1);
    return Transform(
      transform: transform,
      alignment: alignment,
      filterQuality: motionFilter(
        transform,
        MediaQuery.devicePixelRatioOf(context),
      ),
      child: child,
    );
  }
}
