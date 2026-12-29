import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Chart text sits where a browser sets the same SVG and HTML text: Nunito
// with a Noto Sans SC fallback. A browser paints a root `<svg>` with its
// corner on a whole pixel and an SVG text with its baseline (`y`) on the
// nearest one, and rounds the ascent and descent of each font of an HTML
// line with `line-height: normal`.
void main() {
  setUpAll(() async {
    for (final (family, file) in [
      ('ChartNunito', 'nunito-latin-500-normal.ttf'),
      ('ChartSans', 'IslandGallerySans-500.ttf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(
          File('example/assets/fonts/$file')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)),
        );
      await loader.load();
    }
  });

  Future<void> pump(WidgetTester t, double top, {double ratio = 1}) async {
    t.view
      ..devicePixelRatio = ratio
      ..physicalSize = const Size(700, 900) * ratio;
    addTearDown(t.view.reset);
    final base = IslandTheme.create(fontFamily: 'ChartNunito');
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: IslandLocalizations.delegates,
        supportedLocales: IslandLocalizations.supportedLocales,
        theme: base.copyWith(
          textTheme: base.textTheme.apply(fontFamilyFallback: ['ChartSans']),
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(top: top),
              child: SizedBox(
                width: 600,
                child: IslandChart(
                  title: '周收成 Weekly',
                  showLabels: true,
                  data: IslandChartData.column(
                    categories: const ['苹果', '香梨', 'Fig'],
                    series: [
                      IslandChartSeries.values('采收', const [64, 85, 52]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  // The plot: its canvas, and where the layer it is painted into starts.
  (RenderCustomPaint, double) plot(WidgetTester t) {
    final canvas = t
        .renderObjectList<RenderCustomPaint>(
          find.descendant(
            of: find.byType(IslandChart),
            matching: find.byType(CustomPaint),
          ),
        )
        .where((c) => c.painter != null)
        .reduce((a, b) => a.size.longestSide >= b.size.longestSide ? a : b);
    var node = canvas as RenderObject;
    while (!node.isRepaintBoundary) {
      node = node.parent!;
    }
    var top = 0.0;
    for (Layer? layer = node.debugLayer; layer != null; layer = layer.parent) {
      if (layer is OffsetLayer && layer is! TransformLayer) {
        top += layer.offset.dy;
      }
    }
    return (canvas, top);
  }

  testWidgets('plot text has its baseline on a whole device pixel', (t) async {
    for (final (top, ratio) in [
      (0.0, 1.0),
      (0.3, 1.0),
      (0.7, 1.0),
      (0.3, 1.25),
    ]) {
      await pump(t, top, ratio: ratio);
      final (canvas, origin) = plot(t);
      final reason = 'top $top at ratio $ratio';
      double device(double value) => value * ratio;
      expect(
        device(origin),
        moreOrLessEquals(device(origin).roundToDouble(), epsilon: .001),
        reason: reason,
      );
      final recorder = _TextCanvas();
      canvas.painter!.paint(recorder, canvas.size);
      final baselines = recorder.baselines;
      expect(baselines.length, greaterThan(8), reason: reason);
      for (final baseline in baselines) {
        expect(
          device(origin + baseline),
          moreOrLessEquals(
            device(origin + baseline).roundToDouble(),
            epsilon: .001,
          ),
          reason: reason,
        );
      }
      // The category labels: 24px under an axis 44px above the bottom.
      final label = canvas.size.height - 44 + 24;
      expect(
        baselines.where(
          (b) => (b - (device(label).roundToDouble() / ratio)).abs() < .001,
        ),
        hasLength(3),
        reason: reason,
      );
    }
  });

  double baseline(WidgetTester t, Finder text) {
    final paragraph = t.renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)),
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

  testWidgets('the title, legend and summary sit in browser line boxes', (
    t,
  ) async {
    await pump(t, 0);
    final chart = t.getTopLeft(find.byType(IslandChart)).dy;
    // 17px, Nunito 17/6 and Noto Sans SC 20/5: a 26px line, baseline at 20,
    // under the 1.5px border (laid out as 1px) and 20px padding.
    final title = baseline(t, find.text('周收成 Weekly')) - chart;
    expect(title, title.roundToDouble());
    // 12px, Nunito 12/4 and Noto Sans SC 14/3: an 18px line, baseline at 14,
    // in the middle of a 32px pill.
    final legend = find.text('采收').first;
    final pill = t.getRect(
      find.ancestor(of: legend, matching: find.byType(AnimatedContainer)).first,
    );
    expect(pill.height, 32);
    expect(baseline(t, legend) - pill.top, moreOrLessEquals(21));
    final summary = baseline(t, find.text('查看数据（3）')) - chart;
    expect(summary, moreOrLessEquals(summary.roundToDouble()));
  });

  testWidgets('the data table has the rows of the reference table', (t) async {
    await pump(t, 0);
    await t.tap(find.text('查看数据（3）'));
    await t.pumpAndSettle();
    Finder cell(String text) =>
        find.descendant(of: find.byType(Table), matching: find.text(text));
    final table = t.getRect(find.byType(Table));
    // Rows of 8 + 18 + 8 and the 1px rule under each.
    expect(table.height, 35 * 4);
    // The first baseline is 8 + 14 down; a cell of digits is a 16px line with
    // its baseline at 12, in the middle of the 18px one.
    expect(baseline(t, cell('系列')) - table.top, moreOrLessEquals(22));
    expect(baseline(t, cell('苹果')) - table.top, moreOrLessEquals(57));
    expect(baseline(t, cell('64')) - table.top, moreOrLessEquals(56));
  });
}

/// Records the baseline of every text drawn on it; the painter disposes each
/// paragraph as soon as it is drawn.
class _TextCanvas implements Canvas {
  final baselines = <double>[];
  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      baselines.add(offset.dy + paragraph.alphabeticBaseline);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
