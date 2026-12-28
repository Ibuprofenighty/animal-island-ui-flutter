import 'support/gallery_fonts.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:island_gallery/shared/story.dart';
import 'package:island_gallery/shared/theme.dart';

/// Height and first baseline of the one paragraph under [child].
Future<(double, double)> line(WidgetTester t, Widget child) async {
  await t.pumpWidget(
    MaterialApp(
      theme: galleryTheme(),
      home: Material(child: Align(alignment: Alignment.topLeft, child: child)),
    ),
  );
  final paragraph = t.renderObject<RenderParagraph>(find.byType(RichText));
  return (
    paragraph.size.height,
    paragraph.getDryBaseline(paragraph.constraints, TextBaseline.alphabetic)!,
  );
}

Widget text(String value, double size, StrutStyle strut) =>
    Text(value, strutStyle: strut, style: TextStyle(fontSize: size));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGalleryFonts);

  // Nunito rounds to 14 / 5 at 14px and the CJK fallback to 16 / 4, so the
  // premise of every case is the browser rule: whole-pixel ascent and
  // descent, floored half-leading.
  testWidgets('a line with an explicit height has the floored half-leading', (
    t,
  ) async {
    for (final (size, height, baseline) in [
      (14.0, 22.0, 15.0), // 14 + floor(3 / 2)
      (12.0, 18.0, 13.0), // 12 + floor(2 / 2)
      (12.0, 13.2, 10.0), // 12 + floor(-2.8 / 2), a line shorter than the font
      (12.0, 21.6, 14.0), // 12 + floor(5.6 / 2), a fractional line
    ]) {
      final (h, b) = await line(
        t,
        text('Island 岛屿', size, galleryCssLine(size, height)),
      );
      // A paragraph is a whole number of pixels tall.
      expect(h, height.roundToDouble(), reason: '$size / $height');
      expect(
        b,
        moreOrLessEquals(baseline, epsilon: .01),
        reason: '$size / $height',
      );
    }
  });

  testWidgets('a normal line grows only with a glyph of the fallback font', (
    t,
  ) async {
    for (final (value, height, baseline) in [
      ('Island', 19.0, 14.0),
      ('岛屿 Island', 21.0, 16.0),
      ('隐藏「今天」', 21.0, 16.0),
    ]) {
      final (h, b) = await line(
        t,
        text(value, 14, galleryTextLine(value, 14)),
      );
      expect(h, moreOrLessEquals(height, epsilon: .01), reason: value);
      expect(b, moreOrLessEquals(baseline, epsilon: .01), reason: value);
    }
  });

  testWidgets('a caption takes its line without being told', (t) async {
    for (final (label, height, baseline) in [
      (const StoryLabel('size', spaceBefore: 0, spaceAfter: 0), 19.0, 14.0),
      (const StoryLabel('尺寸', spaceBefore: 0, spaceAfter: 0), 21.0, 16.0),
      (
        const StoryLabel('尺寸', spaceBefore: 0, spaceAfter: 0, lineHeight: 1.5),
        21.0,
        15.0,
      ),
    ]) {
      final (h, b) = await line(t, label);
      expect(h, moreOrLessEquals(height, epsilon: .01));
      expect(b, moreOrLessEquals(baseline, epsilon: .01));
    }
  });
}
