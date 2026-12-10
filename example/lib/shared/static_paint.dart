import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Gallery artwork that never changes for a painter and size, kept as an image.
///
/// Flutter's web renderer rasterizes the whole scene again in every frame, so
/// a wallpaper of thousands of dots is paid for whenever anything else moves.
/// The image is taken at the device pixel ratio, drawn one image pixel per
/// device pixel, and retaken on a resize, a pixel-ratio change or when the
/// painter asks to repaint.
class StaticPaint extends StatefulWidget {
  const StaticPaint({super.key, required this.painter});
  final CustomPainter painter;
  @override
  State<StaticPaint> createState() => _StaticPaintState();
}

class _StaticPaintState extends State<StaticPaint> {
  final controller = SnapshotController(allowSnapshotting: true);
  static final snapshot = _DevicePixelPainter();

  @override
  void didUpdateWidget(StaticPaint old) {
    super.didUpdateWidget(old);
    if (old.painter.runtimeType != widget.painter.runtimeType ||
        widget.painter.shouldRepaint(old.painter)) {
      controller.clear();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
    controller: controller,
    autoresize: true,
    painter: snapshot,
    child: CustomPaint(painter: widget.painter, child: const SizedBox.expand()),
  );
}

class _DevicePixelPainter extends SnapshotPainter {
  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => painter(context, offset);

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    // The image is a whole number of device pixels; drawing it at its own
    // size avoids scaling the pattern by a fraction of a pixel.
    final width = image.width.toDouble(), height = image.height.toDouble();
    context.canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, width, height),
      offset & Size(width / pixelRatio, height / pixelRatio),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_DevicePixelPainter oldPainter) => false;
}
