import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

/// CJK fallback families of the Gallery text stack, in order.
///
/// `IslandGallerySans` holds the characters the Gallery itself shows and is
/// loaded with the application. `IslandGallerySansFull` has the same faces
/// with every GB2312 ideograph and arrives after the first frame
/// (`loadDeferredGalleryFonts`), for text a visitor types.
const galleryCjkFallback = ['IslandGallerySans', 'IslandGallerySansFull'];

/// Ascent and descent of a font per unit of font size, as Chrome on Windows
/// reads them: hhea, or OS/2 win where a font does not set USE_TYPO_METRICS.
typedef GalleryFontMetrics = ({double ascent, double descent});

/// The primary font of the Gallery stack.
const GalleryFontMetrics nunitoMetrics = (ascent: 1.011, descent: .353);

/// Its CJK fallback, `IslandGallerySans`.
const GalleryFontMetrics notoSansScMetrics = (ascent: 1.160, descent: .288);

/// The display font. CanvasKit lays it out by its hhea metrics (.800 / .200),
/// which sets a line of it about 4px too high at 60px.
const GalleryFontMetrics groboldMetrics = (ascent: .990, descent: .202);

/// Browser `line-height: normal` for one line of Gallery text at
/// [fontSize] whose stack is Nunito with the CJK fallback (no explicit
/// line-height in the reference). The browser rounds each used font's
/// ascent and descent to whole pixels and takes the maxima, keeping the
/// Nunito strut even on a line set only in the fallback, so a 12px line is
/// 18px with its baseline 14px below the top (Nunito 12/4, CJK 14/3) for
/// any mix of Latin and CJK; Flutter's paragraph sizes a mixed line by the
/// fractional sum instead (19px at 12px). [font] is the primary font and
/// [fallback] the one that draws the other glyphs of the line, null when
/// there are none.
StrutStyle galleryNormalLine(
  double fontSize, {
  GalleryFontMetrics font = nunitoMetrics,
  GalleryFontMetrics? fallback = notoSansScMetrics,
}) {
  final used = [font, ?fallback];
  final ascent = [for (final font in used) (fontSize * font.ascent).round()]
      .reduce(math.max);
  final descent = [for (final font in used) (fontSize * font.descent).round()]
      .reduce(math.max);
  return galleryLine((ascent + descent).toDouble(), ascent.toDouble());
}

/// The browser's line box for Gallery text of [fontSize] in a line of
/// [line] pixels (an explicit CSS `line-height`): the baseline sits at the
/// primary font's rounded ascent plus the floored half-leading, whatever
/// font draws the glyphs.
StrutStyle galleryCssLine(
  double fontSize,
  double line, {
  GalleryFontMetrics font = nunitoMetrics,
}) {
  final a = (fontSize * font.ascent).round();
  final d = (fontSize * font.descent).round();
  return galleryLine(line, (a + ((line - a - d) / 2).floor()).toDouble());
}

/// CJK and full-width characters, which the Gallery stack draws from its
/// fallback font. Other characters Nunito lacks (arrows, ticks) are not
/// matched: no Gallery text set through [galleryTextLine] has one.
final _fallbackGlyph = RegExp(r'[\u2e80-\u9fff\uff00-\uffef]');

/// The browser's line for one run of Gallery [text] at [fontSize]: the
/// explicit [lineHeight] in pixels when the reference sets one, otherwise
/// `line-height: normal` with or without a glyph from the fallback font.
StrutStyle galleryTextLine(String text, double fontSize, [double? lineHeight]) {
  if (lineHeight != null) return galleryCssLine(fontSize, lineHeight);
  return galleryNormalLine(
    fontSize,
    fallback: _fallbackGlyph.hasMatch(text) ? notoSansScMetrics : null,
  );
}

/// Text lines of [line] pixels, each with its baseline [baseline] below its
/// top, whatever fonts draw them: a CSS line box with known numbers. With
/// even half-leading the baseline is line / 2 + size * (ascent - descent) / 2,
/// and the Nunito strut size below solves it for [baseline].
StrutStyle galleryLine(double line, double baseline) {
  final strutSize =
      2 *
      (baseline - line / 2) /
      (nunitoMetrics.ascent - nunitoMetrics.descent);
  return StrutStyle(
    fontFamily: 'Nunito',
    fontSize: strutSize,
    height: line / strutSize,
    leadingDistribution: TextLeadingDistribution.even,
    forceStrutHeight: true,
  );
}

/// The height of one line of a strut from this file.
double galleryLineHeight(StrutStyle strut) => strut.fontSize! * strut.height!;

ThemeData galleryTheme() => IslandTheme.create(fontFamily: 'Nunito').copyWith(
  textTheme: IslandTheme.create(fontFamily: 'Nunito').textTheme
      .merge(
        const TextTheme(
          displayLarge: TextStyle(letterSpacing: 0),
          displayMedium: TextStyle(letterSpacing: 0),
          displaySmall: TextStyle(letterSpacing: 0),
          headlineLarge: TextStyle(letterSpacing: 0),
          headlineMedium: TextStyle(letterSpacing: 0),
          headlineSmall: TextStyle(letterSpacing: 0),
          titleLarge: TextStyle(letterSpacing: 0),
          titleMedium: TextStyle(letterSpacing: 0),
          titleSmall: TextStyle(letterSpacing: 0),
          bodyLarge: TextStyle(letterSpacing: 0),
          bodyMedium: TextStyle(letterSpacing: 0),
          bodySmall: TextStyle(letterSpacing: 0),
          labelLarge: TextStyle(letterSpacing: 0),
          labelMedium: TextStyle(letterSpacing: 0),
          labelSmall: TextStyle(letterSpacing: 0),
        ),
      )
      .apply(fontFamilyFallback: galleryCjkFallback),
);
