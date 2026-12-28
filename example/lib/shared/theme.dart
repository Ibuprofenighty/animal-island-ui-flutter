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

// hhea ascent / descent per 1000 units of the Gallery stack: Nunito first,
// then the Noto Sans SC CJK fallback (IslandGallerySans).
const _nunitoAscent = 1.011, _nunitoDescent = .353;
const _cjkAscent = 1.160, _cjkDescent = .288;

/// Browser `line-height: normal` for one line of Gallery text at
/// [fontSize] whose stack is Nunito with the CJK fallback (no explicit
/// line-height in the reference). The browser rounds each used font's
/// ascent and descent to whole pixels and takes the maxima, keeping the
/// Nunito strut even on a line set only in the fallback, so a 12px line is
/// 18px with its baseline 14px below the top (Nunito 12/4, CJK 14/3) for
/// any mix of Latin and CJK; Flutter's paragraph sizes a mixed line by the
/// fractional sum instead (19px at 12px).
StrutStyle galleryNormalLine(double fontSize) {
  final ascent = math.max(
    (fontSize * _nunitoAscent).round(),
    (fontSize * _cjkAscent).round(),
  );
  final descent = math.max(
    (fontSize * _nunitoDescent).round(),
    (fontSize * _cjkDescent).round(),
  );
  return galleryLine((ascent + descent).toDouble(), ascent.toDouble());
}

/// The browser's line box for Gallery text of [fontSize] in a line of
/// [line] pixels (an explicit CSS `line-height`): the baseline sits at the
/// primary font's rounded ascent plus the floored half-leading, whatever
/// font draws the glyphs. [ascent] and [descent] are the primary font's per
/// unit of font size and default to Nunito's.
StrutStyle galleryCssLine(
  double fontSize,
  double line, {
  double ascent = _nunitoAscent,
  double descent = _nunitoDescent,
}) {
  final a = (fontSize * ascent).round(), d = (fontSize * descent).round();
  return galleryLine(line, (a + ((line - a - d) / 2).floor()).toDouble());
}

/// A character the Gallery stack draws from its CJK fallback font.
final _fallbackGlyph = RegExp(r'[\u2e80-\u9fff\uff00-\uffef]');

/// The browser's line for one run of Gallery [text] at [fontSize]: the
/// explicit [lineHeight] in pixels when the reference sets one, otherwise
/// `line-height: normal` with or without a glyph from the fallback font.
StrutStyle galleryTextLine(String text, double fontSize, [double? lineHeight]) {
  if (lineHeight != null) return galleryCssLine(fontSize, lineHeight);
  if (_fallbackGlyph.hasMatch(text)) return galleryNormalLine(fontSize);
  return galleryCssLine(
    fontSize,
    ((fontSize * _nunitoAscent).round() + (fontSize * _nunitoDescent).round())
        .toDouble(),
  );
}

/// Text lines of [line] pixels, each with its baseline [baseline] below its
/// top, whatever fonts draw them: a CSS line box with known numbers. With
/// even half-leading the baseline is line / 2 + size * (ascent - descent) / 2,
/// and the Nunito strut size below solves it for [baseline].
StrutStyle galleryLine(double line, double baseline) {
  final strutSize =
      2 * (baseline - line / 2) / (_nunitoAscent - _nunitoDescent);
  return StrutStyle(
    fontFamily: 'Nunito',
    fontSize: strutSize,
    height: line / strutSize,
    leadingDistribution: TextLeadingDistribution.even,
    forceStrutHeight: true,
  );
}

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
