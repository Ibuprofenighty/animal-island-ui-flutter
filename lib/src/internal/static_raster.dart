import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps a child that is still as an image and draws that image in later
/// frames.
///
/// Flutter's web renderer rasterizes the whole scene again in every frame, so
/// a pattern made of thousands of vector shapes is paid for whenever anything
/// else on screen moves. The image is taken at the device pixel ratio and drawn
/// one image pixel per device pixel.
///
/// The child is painted directly in any frame in which it asked to repaint
/// and in the frame after; the image is taken once it has been still for a
/// frame. A resize is such a request; a change of the device pixel ratio
/// retakes the image as well. A
/// child that owns compositing layers (a repaint boundary, a video, a
/// platform view) is always painted directly, because such a layer can
/// change without this box hearing of it. So is a box larger than
/// [maxPixels] device pixels, so the image cannot grow without bound.
class StaticRaster extends StatefulWidget {
  const StaticRaster({
    super.key,
    required this.child,
    this.maxPixels = 16 * 1024 * 1024,
  });

  final int maxPixels;
  final Widget child;

  @override
  State<StaticRaster> createState() => _StaticRasterState();
}

class _StaticRasterState extends State<StaticRaster> {
  final controller = SnapshotController();
  final probe = GlobalKey();
  static final painter = _DevicePixelPainter();

  /// The child asked to repaint since the last frame ended.
  bool moved = true;
  bool watching = false;

  @override
  void initState() {
    super.initState();
    watch();
  }

  void childRepaints() {
    moved = true;
    controller.allowSnapshotting = false;
    if (mounted) watch();
  }

  void watch() {
    if (watching) return;
    watching = true;
    WidgetsBinding.instance.addPostFrameCallback(frameEnded);
  }

  void frameEnded(Duration _) {
    watching = false;
    if (!mounted) return;
    if (moved) {
      // Wait for one whole frame without a repaint request.
      moved = false;
      watch();
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    final box = probe.currentContext?.findRenderObject();
    if (box is! _RenderRepaintProbe || !box.hasSize) return;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final size = box.size;
    controller.allowSnapshotting =
        !box.ownsLayers &&
        size.isFinite &&
        size.width * ratio * size.height * ratio <= widget.maxPixels;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
    controller: controller,
    painter: painter,
    child: _RepaintProbe(
      key: probe,
      onRepaint: childRepaints,
      child: widget.child,
    ),
  );
}

class _RepaintProbe extends SingleChildRenderObjectWidget {
  const _RepaintProbe({super.key, required this.onRepaint, super.child});
  final VoidCallback onRepaint;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRepaintProbe(onRepaint);
  @override
  void updateRenderObject(BuildContext context, _RenderRepaintProbe box) =>
      box.onRepaint = onRepaint;
}

/// Reports every repaint request that reaches it from its subtree. A request
/// stops at a repaint boundary, so a subtree with layers is not covered.
class _RenderRepaintProbe extends RenderProxyBox {
  _RenderRepaintProbe(this.onRepaint);
  VoidCallback onRepaint;

  bool get ownsLayers => needsCompositing;

  @override
  void markNeedsPaint() {
    onRepaint();
    super.markNeedsPaint();
  }
}

/// A static painted backdrop behind [child], kept as an image. The child
/// keeps the constraints and size it would have as the painter's own child.
class StaticBackdrop extends StatelessWidget {
  const StaticBackdrop({super.key, required this.painter, required this.child});
  final CustomPainter painter;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: StaticRaster(
          child: CustomPaint(painter: painter, child: const SizedBox.expand()),
        ),
      ),
      child,
    ],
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
    // The image is a whole number of device pixels and may be a fraction of a
    // pixel larger than the box. Drawing it at its own size keeps one image
    // pixel on one device pixel instead of scaling the whole pattern.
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
