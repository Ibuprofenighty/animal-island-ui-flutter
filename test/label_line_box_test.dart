import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

// Component labels sit where a browser sets the same line: Nunito with a Noto
// Sans SC fallback (hhea ascent / descent 1011 / 353 and 1160 / 288 per
// 1000). A browser rounds the primary font's ascent A and descent D to whole
// pixels and, with an explicit line-height L, puts the baseline at
// A + floor((L - A - D) / 2) whatever font draws the glyphs; with
// `line-height: normal` the line is the largest rounded ascent plus the
// largest rounded descent of the fonts in it and of the primary font.
void main() {
  setUpAll(() async {
    for (final (family, files) in [
      (
        'LabelNunito',
        ['nunito-latin-500-normal.ttf', 'nunito-latin-900-normal.ttf'],
      ),
      ('LabelSans', ['IslandGallerySans-500.ttf', 'IslandGallerySans-900.ttf']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(
          File('example/assets/fonts/$file')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)),
        );
      }
      await loader.load();
    }
  });

  Future<void> pump(WidgetTester t, Widget child, {double scale = 1}) async {
    final base = IslandTheme.create(fontFamily: 'LabelNunito');
    await t.pumpWidget(
      MaterialApp(
        theme: base.copyWith(
          textTheme: base.textTheme.apply(fontFamilyFallback: ['LabelSans']),
        ),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          maxScaleFactor: scale,
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  // The first baseline of [text], in the view.
  double baseline(WidgetTester t, String text) {
    final paragraph = t.renderObject<RenderParagraph>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)),
    );
    return paragraph
        .localToGlobal(
          Offset(
            0,
            paragraph.getDryBaseline(
              paragraph.constraints,
              TextBaseline.alphabetic,
            )!,
          ),
        )
        .dy;
  }

  testWidgets('a button label has the baseline of a 14px line of height 1', (
    t,
  ) async {
    // 14px: A 14, D 5, baseline 14 + floor(-5 / 2) = 11 in a 14px line that
    // is centred in the 45px button.
    for (final label in ['Primary', '搜索', 'Go 去']) {
      await pump(
        t,
        IslandButton(
          key: const ValueKey('box'),
          onPressed: () {},
          child: Text(label),
        ),
      );
      final box = t.getRect(find.byKey(const ValueKey('box')));
      expect(box.height, 45, reason: label);
      expect(baseline(t, label) - box.top, closeTo(26.5, .01), reason: label);
    }
  });

  testWidgets('a title has the baseline of its line of height 1', (t) async {
    // 20px: A 20, D 7, baseline 20 + floor(-7 / 2) = 16. 28px: A 28, D 10,
    // baseline 23. 14px: baseline 11. A ribbon adds 0.11em above the line.
    for (final (variant, size, height, expected) in [
      (IslandTitleVariant.ribbon, IslandSize.middle, 40.0, 27.1),
      (IslandTitleVariant.layer, IslandSize.middle, 42.0, 27.0),
      (IslandTitleVariant.tab, IslandSize.middle, 40.0, 26.0),
      (IslandTitleVariant.ribbon, IslandSize.large, 56.0, 38.54),
      (IslandTitleVariant.ribbon, IslandSize.small, 28.0, 18.77),
    ]) {
      for (final label in ['Play', '飘带类型']) {
        await pump(
          t,
          IslandTitle(
            key: const ValueKey('box'),
            variant: variant,
            size: size,
            child: Text(label),
          ),
        );
        final box = t.getRect(find.byKey(const ValueKey('box')));
        final reason = '$variant $size $label';
        expect(box.height, closeTo(height, .01), reason: reason);
        expect(
          baseline(t, label) - box.top,
          closeTo(expected, .01),
          reason: reason,
        );
      }
    }
  });

  testWidgets('tag, avatar and badge text are lines of height 1', (t) async {
    for (final label in ['solid', '标签']) {
      await pump(t, IslandTag(key: const ValueKey('box'), child: Text(label)));
      final box = t.getRect(find.byKey(const ValueKey('box')));
      // 14px line centred in the tag, baseline 11 below the line top.
      expect(
        baseline(t, label) - box.center.dy,
        closeTo(4, .01),
        reason: label,
      );
    }
    for (final label in ['L', '岛']) {
      await pump(
        t,
        IslandAvatar(key: const ValueKey('box'), child: Text(label)),
      );
      final box = t.getRect(find.byKey(const ValueKey('box')));
      // 16px: A 16, D 6, baseline 16 + floor(-6 / 2) = 13, 5 under the centre.
      expect(
        baseline(t, label) - box.center.dy,
        closeTo(5, .01),
        reason: label,
      );
    }
  });

  testWidgets('a choice label is a line of normal height, or the form line', (
    t,
  ) async {
    // 14px normal: Latin 14 + 5 = 19 with the baseline 14 down; with a CJK
    // glyph 16 + 5 = 21 with the baseline 16 down.
    for (final (label, expected) in [('Beach', 4.5), ('海滩', 5.5)]) {
      await pump(
        t,
        IslandCheckbox(
          key: const ValueKey('box'),
          label: label,
          value: false,
          onChanged: (_) {},
        ),
      );
      final box = t.getRect(find.byKey(const ValueKey('box')));
      expect(
        baseline(t, label) - box.center.dy,
        closeTo(expected, .01),
        reason: label,
      );
    }
    // Inside a form the label inherits line-height 1.6: a 22.4px line with
    // the baseline 14 + floor(3.4 / 2) = 15 down, for either script.
    for (final label in ['Beach', '海滩']) {
      await pump(
        t,
        IslandForm(
          children: [
            IslandCheckbox(
              key: const ValueKey('box'),
              label: label,
              value: false,
              onChanged: (_) {},
            ),
          ],
        ),
      );
      final box = t.getRect(find.byKey(const ValueKey('box')));
      expect(
        baseline(t, label) - box.center.dy,
        closeTo(3.8, .01),
        reason: label,
      );
    }
  });

  testWidgets('labels keep their place at a text scale of 2', (t) async {
    // 28px: A 28, D 10, baseline 28 + floor(-10 / 2) = 23 in a 28px line.
    for (final label in ['Primary', '搜索']) {
      await pump(
        t,
        IslandButton(
          key: const ValueKey('box'),
          onPressed: () {},
          child: Text(label),
        ),
        scale: 2,
      );
      final box = t.getRect(find.byKey(const ValueKey('box')));
      expect(
        baseline(t, label) - box.center.dy,
        closeTo(9, .01),
        reason: label,
      );
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('text in a style of its own and icons are left where they are', (
    t,
  ) async {
    await pump(
      t,
      IslandButton(
        key: const ValueKey('box'),
        onPressed: () {},
        child: const Text('Big', style: TextStyle(fontSize: 30)),
      ),
    );
    final box = t.getRect(find.byKey(const ValueKey('box')));
    final text = t.getRect(find.text('Big'));
    expect(text.center.dy, closeTo(box.center.dy, .01));
    await pump(
      t,
      IslandButton(
        key: const ValueKey('box'),
        onPressed: () {},
        child: const SizedBox(key: ValueKey('mark'), width: 12, height: 12),
      ),
    );
    expect(
      t.getCenter(find.byKey(const ValueKey('mark'))).dy,
      closeTo(t.getCenter(find.byKey(const ValueKey('box'))).dy, .01),
    );
  });
}
