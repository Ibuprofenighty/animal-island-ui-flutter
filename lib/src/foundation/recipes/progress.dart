import 'package:flutter/widgets.dart';

import '../palette.dart';
import '../reference_palette.dart';
import '../theme.dart';

/// Progress colour recipe.
abstract final class ProgressColors {
  static const track = Primitive.neutral977;
  static const trackDot = Primitive.sand786A10;

  /// In-progress fill gradient (stops 0, .6, 1) and the complete gradient.
  static const fillTop = Primitive.teal790;
  static const fillMiddle = Primitive.teal750;
  static const fillBottom = Primitive.teal699;
  static const completeTop = Primitive.teal844;
  static const completeBottom = Primitive.teal790;
  static const highlight = Primitive.neutral1000A45;

  /// The reference fill (#19c8b9, 1.9:1 on the track) needs a 3:1 edge:
  /// the same hue, OKLCH-deepened.
  static const fillEdge = Primitive.teal626;

  /// Tone presets (reference 4.1.1 `tone`): a solid in-progress fill, the
  /// brightened gradient at 100%, and the same 2px same-hue edge as the mint
  /// fill, OKLCH-deepened to 3:1 on the track because the reference fills are
  /// 1.4:1 (yellow), 2.1:1 (green) and 1.8:1 (pink) there. Brown is 3.4:1 in
  /// progress, so its edge is the fill itself and shows only beside the
  /// lighter 100% gradient (1.8–2.7:1).
  static const yellowTone = (
    fill: Primitive.yellow862,
    completeTop: Primitive.yellow930,
    completeBottom: Primitive.yellow879,
    edge: Primitive.yellow654,
  );
  static const greenTone = (
    fill: Primitive.green741,
    completeTop: Primitive.green880,
    completeBottom: Primitive.green788,
    edge: Primitive.green638,
  );
  static const brownTone = (
    fill: Primitive.brown621,
    completeTop: Primitive.brown786,
    completeBottom: Primitive.brown682,
    edge: Primitive.brown621,
  );
  static const pinkTone = (
    fill: Primitive.red808,
    completeTop: Primitive.red900,
    completeBottom: Primitive.red755,
    edge: Primitive.red665,
  );

  /// Sheen over a caller fill colour (reference stops 0, .6, .6, 1: white .24
  /// fading out, then warm shade .08 fading in).
  static const customSheen = [
    Primitive.neutral1000A24,
    Primitive.neutral1000A0,
    Primitive.brown331A0,
    Primitive.brown331A8,
  ];

  /// Ocean wave inside the fill.
  static const wave = Primitive.neutral1000;

  /// Track boundary. The reference `@track-border` #e2d6bd is 1.3–1.4:1
  /// against the #f8f8f0 track and the light papers, and the boundary alone
  /// shows the track extent (the 100% end): the same hue, OKLCH-deepened to
  /// #9a8e77 (3.0:1 on the track, 3.2:1 on white).
  static const trackBorder = Primitive.sand651;

  /// Percentage ink beside the track: the reference `.info` #725d42 (5.9:1+
  /// on the light papers) under the reference palette; dark or customized
  /// token sets keep their `ink` role.
  static Color info(BuildContext context) => usesReferencePalette(context)
      ? Primitive.brown492
      : IslandTheme.of(context).ink;
}
