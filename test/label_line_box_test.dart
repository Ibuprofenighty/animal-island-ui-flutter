import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:animal_island_ui/src/internal/css_line_box.dart';
import 'package:animal_island_ui/src/internal/number_plate.dart';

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

  Future<void> pump(
    WidgetTester t,
    Widget child, {
    double scale = 1,
    Locale locale = const Locale('en'),
    bool settle = true,
  }) async {
    final base = IslandTheme.create(fontFamily: 'LabelNunito');
    await t.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: IslandLocalizations.supportedLocales,
        localizationsDelegates: IslandLocalizations.delegates,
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
    settle ? await t.pumpAndSettle() : await t.pump();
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
      // A parent that asks for the intrinsic height gets the same line.
      final line = t.renderObject<RenderBox>(
        find.ancestor(of: find.text(label), matching: find.byType(CssLabel)),
      );
      expect(
        line.getMaxIntrinsicHeight(double.infinity),
        line.size.height,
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

  const en = Locale('en'), zh = Locale('zh');

  // Ascent and descent of a `line-height: normal` line of [size] in whole
  // pixels, and how far under the centre of that line its baseline is.
  (int, int) font(double size, {bool cjk = false}) {
    final a = (size * 1.011).round(), d = (size * .353).round();
    return cjk ? (_max(a, (size * 1.16).round()), d) : (a, d);
  }

  double underCentre(double size, {bool cjk = false}) {
    final (a, d) = font(size, cjk: cjk);
    return (a - d) / 2;
  }

  // The baseline below the top of a line with an explicit line-height.
  double inLine(double size, double line) {
    final (a, d) = font(size);
    return a + ((line - a - d) / 2).floorToDouble();
  }

  Rect around(WidgetTester t, String text, Type type) => t.getRect(
    find.ancestor(of: find.text(text), matching: find.byType(type)).first,
  );

  void onBaseline(WidgetTester t, String text, double expected) =>
      expect(baseline(t, text), closeTo(expected, .01), reason: text);

  testWidgets('calendar weekdays, day numbers, counts and event bars', (
    t,
  ) async {
    t.view
      ..physicalSize = const Size(1000, 1200)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final (locale, weekday, today, cjk) in [
      (en, 'Wed', 'Today', false),
      (zh, '三', '今天', true),
    ]) {
      final title = cjk ? '钓鱼' : 'Fishing';
      await pump(
        t,
        locale: locale,
        SizedBox(
          width: 750,
          child: IslandCalendar(
            value: DateTime(2026, 11, 20),
            now: () => DateTime(2026, 11, 17),
            onChanged: (_) {},
            events: [
              IslandCalendarEvent(
                id: 0,
                title: title,
                start: DateTime(2026, 11, 11, 9, 30),
                showTime: true,
              ),
              for (final id in ['a', 'b', 'c'])
                IslandCalendarEvent(
                  id: id,
                  title: id,
                  start: DateTime(2026, 11, 25),
                ),
            ],
          ),
        ),
      );
      onBaseline(
        t,
        weekday,
        around(t, weekday, Center).center.dy + underCentre(12, cjk: cjk),
      );
      // 13px in a line as tall as the 28px disc; today's ring is an inset
      // shadow and leaves the digit where it is.
      for (final day in ['17', '18']) {
        final disc = around(t, day, AnimatedContainer);
        expect(disc.height, 28);
        onBaseline(t, day, disc.top + inLine(13, 28));
      }
      onBaseline(
        t,
        '+1',
        around(t, '+1', DecoratedBox).top + 1 + inLine(10, 15),
      );
      // The line of the 17px bar starts inside its 1px border.
      final bar = around(t, title, Container);
      expect(bar.height, 17);
      onBaseline(t, title, bar.top + 1 + inLine(11, 17));
      final (a, d) = font(13, cjk: cjk);
      final button = around(t, today, AnimatedContainer);
      expect(button.height, 8 + a + d, reason: today);
      onBaseline(t, today, button.top + 4 + a);
    }
  });

  testWidgets('time dates are lines of normal height', (t) async {
    for (final (locale, weekday, date, cjk) in [
      (en, 'MONDAY', 'Dec 28', false),
      (zh, '星期一', '12月28日', true),
    ]) {
      for (final variant in IslandTimeVariant.values) {
        await pump(
          t,
          IslandTime(
            now: _monday,
            variant: variant,
            locale: cjk ? IslandTimeLocale.zhCn : IslandTimeLocale.en,
          ),
          locale: locale,
        );
        final game = variant == IslandTimeVariant.game;
        final text = game && !cjk ? 'Monday' : weekday;
        expect(find.text(date), findsOneWidget);
        expect(find.text(text), findsOneWidget);
        final row = game ? around(t, text, Container) : around(t, date, Row);
        onBaseline(
          t,
          date,
          row.center.dy + underCentre(game ? 22 : 12, cjk: cjk),
        );
      }
    }
  });

  testWidgets('badge and avatar text in a size of its own', (t) async {
    for (final label in ['Go', '岛']) {
      final child = Text(label, style: const TextStyle(fontSize: 20));
      await pump(
        t,
        IslandBadge(key: const ValueKey('box'), count: 3, child: child),
      );
      var box = t.getRect(find.byKey(const ValueKey('box')));
      expect(box.height, 20, reason: label);
      onBaseline(t, label, box.top + inLine(20, 20));
      await pump(t, IslandAvatar(key: const ValueKey('box'), child: child));
      box = t.getRect(find.byKey(const ValueKey('box')));
      onBaseline(t, label, box.center.dy - 10 + inLine(20, 20));
    }
  });

  testWidgets('a progress value in a size of its own', (t) async {
    for (final label in ['46%', '46 分']) {
      await pump(
        t,
        SizedBox(
          width: 300,
          child: IslandProgress(
            key: const ValueKey('box'),
            percent: 46,
            label: 'progress',
            size: IslandSize.small,
            infoBuilder: (_) =>
                Text(label, style: const TextStyle(fontSize: 11)),
          ),
        ),
      );
      // The 11px line is centred in the 14px track and leaves its height.
      final box = t.getRect(find.byKey(const ValueKey('box')));
      expect(box.height, 14, reason: label);
      onBaseline(t, label, box.center.dy - 5.5 + inLine(11, 11));
    }
  });

  testWidgets('a text field is one line of the primary font', (t) async {
    for (final (size, height, fontSize) in [
      (IslandSize.small, 32.0, 12.0),
      (IslandSize.middle, 40.0, 14.0),
      (IslandSize.large, 48.0, 16.0),
    ]) {
      for (final text in ['name', '昵称', 'A 岛']) {
        await pump(
          t,
          SizedBox(
            width: 300,
            child: IslandTextField(label: 'field', size: size, hint: text),
          ),
        );
        final box = t.getRect(find.byType(TextField));
        expect(box.height, height, reason: '$size');
        final expected = box.center.dy + underCentre(fontSize);
        onBaseline(t, text, expected);
        await t.enterText(find.byType(TextField), text);
        await t.pump();
        expect(t.getSize(find.byType(TextField)).height, height);
        final editable = t.renderObject<RenderBox>(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_Editable',
          ),
        );
        expect(
          editable
              .localToGlobal(
                Offset(
                  0,
                  editable.getDryBaseline(
                    editable.constraints,
                    TextBaseline.alphabetic,
                  )!,
                ),
              )
              .dy,
          closeTo(expected, .01),
          reason: 'typed $text, $size',
        );
      }
    }
  });

  testWidgets('a horizontal form label shares the baseline of its control', (
    t,
  ) async {
    double labelLine(String label) {
      final paragraph = t
          .renderObjectList<RenderParagraph>(find.byType(RichText))
          .firstWhere((p) => p.text.toPlainText().startsWith(label));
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

    for (final (label, hint) in [('Name', '昵称'), ('昵称', 'Name')]) {
      await pump(
        t,
        SizedBox(
          width: 600,
          child: IslandForm(
            layout: IslandFormLayout.horizontal,
            children: [
              IslandFormTextField(name: 'n', label: label, hint: hint),
            ],
          ),
        ),
      );
      final field = t.getRect(find.byType(TextField));
      expect(
        labelLine(label),
        closeTo(field.center.dy + underCentre(14), .01),
        reason: label,
      );
      // No text: CSS takes the bottom edge of the control's box for its
      // baseline, with or without a help line under it.
      for (final help in [null, const Text('help')]) {
        await pump(
          t,
          SizedBox(
            width: 600,
            child: IslandForm(
              layout: IslandFormLayout.horizontal,
              children: [
                IslandFormItem(
                  label: label,
                  help: help,
                  child: const SizedBox(key: ValueKey('box'), height: 20),
                ),
              ],
            ),
          ),
        );
        final box = t.getRect(find.byKey(const ValueKey('box')));
        expect(labelLine(label), closeTo(box.bottom, .01), reason: label);
        // The box is centred in the 32px control row.
        expect(
          box.center.dy - t.getTopLeft(find.byType(IslandFormItem)).dy,
          closeTo(16, .01),
        );
      }
    }
  });

  testWidgets('pagination jumper texts are lines of normal height', (t) async {
    t.view
      ..physicalSize = const Size(1200, 600)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final (locale, text, cjk) in [
      (en, 'Go to', false),
      (zh, '跳至', true),
    ]) {
      await pump(
        t,
        IslandPagination(
          total: 200,
          value: const IslandPaginationValue(page: 1),
          showQuickJumper: true,
          onChanged: (_) {},
        ),
        locale: locale,
      );
      onBaseline(
        t,
        text,
        around(t, text, Row).center.dy + underCentre(13, cjk: cjk),
      );
      onBaseline(
        t,
        '···',
        around(t, '···', Center).center.dy + underCentre(14),
      );
    }
  });

  testWidgets('countdown and count-up texts around the number', (t) async {
    t.view
      ..physicalSize = const Size(1200, 600)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final now = DateTime(2026);
    for (final (label, unit, cjk) in [
      ('Closes in', ' d ', false),
      ('距离关门', ' 天 ', true),
    ]) {
      await pump(
        t,
        settle: false,
        IslandCountdown(
          value: now.add(const Duration(days: 1, seconds: 5)),
          now: () => now,
          format: cjk ? 'DD 天 HH:mm' : 'DD d HH:mm',
          bordered: true,
          prefix: Text(label),
        ),
      );
      final plate = t.getRect(find.byType(NumberPlate).first);
      // 26px on a line of 1.2, 3px padding, a 1.5px border that is 1px on
      // this grid.
      expect(plate.height, closeTo(31.2 + 6 + 2, 1 / 32));
      expect(find.text(':'), findsOneWidget);
      onBaseline(t, unit, plate.center.dy + underCentre(14, cjk: cjk));
      onBaseline(t, label, plate.center.dy + underCentre(14, cjk: cjk));
      onBaseline(t, ':', plate.center.dy + underCentre(26) - 26 * .08);
      await t.pumpWidget(const SizedBox());

      await pump(
        t,
        IslandCountUp(
          key: const ValueKey('box'),
          end: 5,
          isCounting: false,
          suffix: Text(label),
        ),
      );
      final number = t.getRect(find.byType(NumberPlate));
      // 26px on a line of 1.2 in 3px padding; the affix shares its baseline.
      final line = number.top + 3 + inLine(26, 31.2);
      onBaseline(t, '0', line);
      onBaseline(t, label, line);
    }
  });

  testWidgets('upload name and size, carousel control', (t) async {
    for (final (locale, name, pause, cjk) in [
      (en, 'island.png', 'Pause', false),
      (zh, '海岛游记.png', '暂停', true),
    ]) {
      await pump(
        t,
        SizedBox(
          width: 500,
          child: IslandUpload.uncontrolled(
            pickFiles: ({required multiple, required accept}) async => const [],
            request: (_) async => null,
            initialFiles: [
              IslandUploadFile(
                id: 'a',
                name: name,
                size: 2048,
                status: IslandUploadStatus.done,
              ),
            ],
          ),
        ),
        locale: locale,
      );
      final row = around(t, '2.0 KB', Row);
      onBaseline(t, '2.0 KB', row.center.dy + underCentre(11));
      onBaseline(t, name, row.center.dy + underCentre(13, cjk: cjk));

      await pump(
        t,
        SizedBox(
          width: 500,
          child: IslandCarousel.uncontrolled(
            autoplay: true,
            items: [
              for (final id in ['a', 'b'])
                IslandSlide(value: id, child: const SizedBox(height: 200)),
            ],
          ),
        ),
        locale: locale,
        settle: false,
      );
      onBaseline(
        t,
        pause,
        around(t, pause, Center).center.dy + underCentre(12, cjk: cjk),
      );
      await t.pumpWidget(const SizedBox());
    }
  });
}

int _max(int a, int b) => a > b ? a : b;
DateTime _monday() => DateTime(2026, 12, 28, 9, 30);
