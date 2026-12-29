import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// [Opacity] for a state that is usually off: a disabled control.
///
/// [Opacity] keeps its child behind a repaint boundary even when fully
/// opaque. A label set on a whole pixel (`CssLabel`) is then not painted
/// again when layout moves the control by a fraction of a pixel, and keeps
/// the correction of its old place. This takes a layer only while it fades.
class Fade extends Opacity {
  const Fade({super.key, required super.opacity, super.child});

  @override
  RenderOpacity createRenderObject(BuildContext context) => _RenderFade(
    opacity: opacity,
    alwaysIncludeSemantics: alwaysIncludeSemantics,
  );
}

class _RenderFade extends RenderOpacity {
  _RenderFade({super.opacity, super.alwaysIncludeSemantics});

  @override
  bool get alwaysNeedsCompositing =>
      opacity < 1 && super.alwaysNeedsCompositing;

  @override
  bool get isRepaintBoundary => alwaysNeedsCompositing;
}
