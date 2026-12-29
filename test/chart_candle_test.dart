import 'dart:ui' as ui;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:animal_island_ui/src/foundation/recipes/chart.dart';
import 'package:animal_island_ui/src/internal/css_line_box.dart';
import 'package:animal_island_ui/src/internal/focus_outline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chart_test.dart' hide main;
import 'foundation_test.dart' show contrast;

// Behaviour and geometry of the reference 4.1.1 candle tools
// (`Candle.test.tsx`, `CandleStudies.tsx`, `useCandleDrawing.tsx`). Expected
// positions come from the reference formulas for a 300px plot: prices end at
// 256 without a volume plot and at 194 with one, volumes run from 216 to 256.

const _volume = IslandChartCandleFeature.volume;
const _average = IslandChartCandleFeature.movingAverage;
const _drawing = IslandChartCandleFeature.drawing;
final _all = IslandChartCandleFeature.values.toSet();

const _rise = 0xffda7166, _fall = 0xff3b9d85, _ma = 0xff97703e;
const _top = 28.0, _axisBottom = 256.0, _priceBottom = 194.0;
const _volumeTop = 216.0;

IslandChartCandle _candle(double close, [double? volume]) => IslandChartCandle(
  open: close,
  close: close,
  low: close,
  high: close,
  volume: volume,
);

final _series = [
  IslandChartCandleSeries(
    name: '果价',
    data: [
      for (final (i, close) in [10.0, 15.0, 13.0, 8.0, 17.0, 19.0].indexed)
        _candle(close, 100.0 * (i + 1)),
    ],
  ),
];

IslandChart _chart({
  List<IslandChartCandleSeries>? series,
  List<String> categories = const [],
  Set<IslandChartCandleFeature>? features,
  Set<IslandChartCandleFeature> initial = const {},
  ValueChanged<Set<IslandChartCandleFeature>>? onChanged,
  ValueChanged<IslandChartDataEvent>? onDataActivate,
  bool showAxes = true,
  bool loading = false,
  double? min,
  double? max,
}) => IslandChart(
  candleFeatures: features,
  initialCandleFeatures: initial,
  onCandleFeaturesChanged: onChanged,
  onDataActivate: onDataActivate,
  showAxes: showAxes,
  loading: loading,
  data: IslandChartData.candle(
    series: series ?? _series,
    categories: categories,
    min: min,
    max: max,
  ),
);

Future<void> _show(
  WidgetTester t,
  Widget chart, {
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('zh'),
  double width = 683,
}) async {
  await t.pumpWidget(
    chartHost(
      // Without the host's letter spacing a test character is 1em wide.
      DefaultTextStyle(style: const TextStyle(), child: chart),
      brightness: brightness,
      locale: locale,
      width: width,
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String label) async {
  await t.tap(find.bySemanticsLabel(label));
  await t.pumpAndSettle();
}

Future<void> _keys(WidgetTester t, List<LogicalKeyboardKey> keys) async {
  for (final key in keys) {
    await t.sendKeyEvent(key);
    await t.pumpAndSettle();
  }
}

SemanticsData _data(WidgetTester t, String label) =>
    t.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();

bool _on(WidgetTester t, String label) =>
    _data(t, label).flagsCollection.isToggled == ui.Tristate.isTrue;

/// Volume bars: the opaque rise and fall fills that stand on the axis of a
/// chart [height] tall. Prices end above the volume plot, so no candle body
/// reaches it.
List<(Rect, int)> _bars(WidgetTester t, [double height = 300]) => [
  for (final (path, paint) in painted(t).paths)
    if (paint.style == PaintingStyle.fill &&
        (paint.color.toARGB32() == _rise || paint.color.toARGB32() == _fall) &&
        path.getBounds().height > 0 &&
        (path.getBounds().bottom - (height - 44)).abs() < .01)
      (path.getBounds(), paint.color.toARGB32()),
];

List<(Path, Paint)> _colored(WidgetTester t, int argb) => [
  for (final (path, paint) in painted(t).paths)
    if (paint.color.toARGB32() == argb) (path, paint),
];

/// Averages: strokes and dots right of the plot key at the top left.
List<(Path, Paint)> _averages(WidgetTester t) => [
  for (final shape in _colored(t, _ma))
    if (shape.$1.getBounds().top > _top) shape,
];

/// Painted axis texts (11px) in plot coordinates.
List<Rect> _axisTexts(WidgetTester t) {
  final canvas = _TextCanvas();
  t.widget<CustomPaint>(chartCanvas).painter!.paint(canvas, plotSize(t));
  return [
    for (final text in canvas.texts)
      if (text.height == 11) text,
  ];
}

class _TextCanvas extends Fake implements Canvas {
  final texts = <Rect>[];
  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      texts.add(offset & Size(paragraph.maxIntrinsicWidth, paragraph.height));
  @override
  void noSuchMethod(Invocation invocation) {}
}

/// Baseline of an 11px test-font text: the ascent is .75em.
double _baseline(Rect text) => text.top + 8.25;

/// Paths keep 32-bit positions.
Matcher _near(Offset at) => offsetMoreOrLessEquals(at, epsilon: .01);
Matcher _nearRect(Rect rect) => rectMoreOrLessEquals(rect, epsilon: .01);

final _line = find.bySemanticsLabel(RegExp('^趋势线，'));
final _surface = find.bySemanticsLabel(RegExp('^选择'));

/// Lines painted over the plot: the finished ones, or the pieces around the
/// cursor of the one being drawn.
class _Overlay {
  final lines = <(Offset, Offset, Paint)>[];
  final paths = <(Path, Paint)>[];
  final circles = <(Offset, double, Paint)>[];
  final clips = <Rect>[];
}

_Overlay _overlay(WidgetTester t) {
  final result = _Overlay();
  final canvases = find.byWidgetPredicate(
    (w) => w is CustomPaint && '${w.painter.runtimeType}' == '_DrawingPainter',
  );
  for (final element in canvases.evaluate()) {
    expect(
      element.renderObject,
      paints..everything((method, args) {
        switch (method) {
          case #clipRect:
            result.clips.add(args[0] as Rect);
          case #drawLine:
            result.lines.add((
              args[0] as Offset,
              args[1] as Offset,
              args[2] as Paint,
            ));
          case #drawPath when (args[1] as Paint).strokeWidth == 2:
            result.paths.add((args[0] as Path, args[1] as Paint));
          case #drawCircle:
            result.circles.add((
              args[0] as Offset,
              args[1] as double,
              args[2] as Paint,
            ));
        }
        return true;
      }),
    );
  }
  return result;
}

FocusOutline _outline(WidgetTester t) =>
    t
            .widget<DecoratedBox>(
              find.descendant(
                of: _surface,
                matching: find.byWidgetPredicate(
                  (w) => w is DecoratedBox && w.decoration is FocusOutline,
                ),
              ),
            )
            .decoration
        as FocusOutline;

void main() {
  void candle(String description, Future<void> Function(WidgetTester t) body) =>
      testWidgets(description, (t) async {
        final handle = t.ensureSemantics();
        await body(t);
        handle.dispose();
      });

  group('toolbar', () {
    candle('one tool, then the whole set on and off', (t) async {
      final requests = <Set<IslandChartCandleFeature>>[];
      await _show(t, _chart(onChanged: requests.add));
      expect(find.bySemanticsLabel('K 线工具'), findsOneWidget);
      const names = ['成交量', 'MA5 均线', '划线'];
      expect(_on(t, '高级模式'), isFalse);
      for (final name in names) {
        final data = _data(t, name);
        expect(data.flagsCollection.isToggled, ui.Tristate.isFalse);
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
      }
      expect(_bars(t), isEmpty);

      await _tap(t, '成交量');
      expect(requests.last, {_volume});
      expect(_on(t, '高级模式'), isFalse);
      expect(_on(t, '成交量'), isTrue);
      expect(_bars(t), hasLength(6));
      expect(_averages(t), isEmpty);
      expect(find.bySemanticsLabel('绘制趋势线'), findsNothing);

      await _tap(t, '高级模式');
      expect(requests.last, _all);
      expect(_on(t, '高级模式'), isTrue);
      for (final name in names) {
        expect(_on(t, name), isTrue, reason: name);
      }
      expect(_averages(t), isNotEmpty);
      expect(find.bySemanticsLabel('绘制趋势线'), findsOneWidget);

      await _tap(t, '成交量');
      expect(requests.last, {_average, _drawing});

      // The caption is part of the switch's label in the reference.
      await t.tap(find.text('高级模式'));
      await t.pumpAndSettle();
      expect(requests.last, _all);
      await t.tap(find.text('高级模式'));
      await t.pumpAndSettle();
      expect(requests.last, isEmpty);
      expect(_bars(t), isEmpty);
      expect(_averages(t), isEmpty);
      expect(find.bySemanticsLabel('绘制趋势线'), findsNothing);
      expect(requests, hasLength(5));
    });

    candle('sets given to and received from the caller are not shared', (
      t,
    ) async {
      final initial = {_average};
      await _show(
        t,
        _chart(initial: initial, onChanged: (next) => next.clear()),
      );
      initial.clear();
      await _tap(t, '成交量');
      expect(_on(t, '成交量'), isTrue);
      expect(_on(t, 'MA5 均线'), isTrue);
    });

    candle('controlled tools only report; other kinds have no toolbar', (
      t,
    ) async {
      final requests = <Set<IslandChartCandleFeature>>[];
      await _show(
        t,
        _chart(features: {}, initial: _all, onChanged: requests.add),
      );
      await _tap(t, '成交量');
      expect(requests, [
        {_volume},
      ]);
      expect(_on(t, '成交量'), isFalse);
      expect(_bars(t), isEmpty);
      // The request was not stored for a later uncontrolled chart.
      await _show(t, _chart());
      expect(_on(t, '成交量'), isTrue, reason: 'the initial set');
      expect(_on(t, 'MA5 均线'), isTrue);
      await _show(t, _chart(features: {_volume}, onChanged: requests.add));
      expect(_on(t, '成交量'), isTrue);
      expect(_bars(t), hasLength(6));

      await _show(
        t,
        IslandChart(
          candleFeatures: _all,
          data: IslandChartData.line(
            series: [
              IslandChartSeries.values('果价', const [10, 15]),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('K 线工具'), findsNothing);
      expect(find.bySemanticsLabel('绘制趋势线'), findsNothing);
      expect(find.bySemanticsLabel('果价，1，10'), findsOneWidget);
      expect(find.textContaining('MA5'), findsNothing);
    });

    candle('keyboard switches a tool, and an active tool is told by its '
        'border, 3:1 on the chart and on its own fill', (t) async {
      for (final brightness in Brightness.values) {
        await _show(t, _chart(features: {_volume}), brightness: brightness);
        ShapeDecoration button(String name) => t
            .widgetList<Container>(
              find.ancestor(
                of: find.text(name),
                matching: find.byType(Container),
              ),
            )
            .map((c) => c.decoration)
            .whereType<ShapeDecoration>()
            .first;
        final on = button('成交量'), off = button('MA5 均线');
        final side = (on.shape as OutlinedBorder).side;
        final colors = ChartColors.of(brightness);
        expect(side.color, colors.toggleOnBorder);
        expect(side.width, 1);
        expect(on.color, colors.toggleOnFill);
        expect(
          DefaultTextStyle.of(t.element(find.text('成交量'))).style.color,
          colors.toggleOnInk,
        );
        expect(contrast(side.color, on.color!), greaterThanOrEqualTo(3));
        expect(contrast(side.color, colors.surface), greaterThanOrEqualTo(3));
        expect(
          contrast(
            DefaultTextStyle.of(t.element(find.text('成交量'))).style.color!,
            on.color!,
          ),
          greaterThanOrEqualTo(4.5),
        );
        expect((off.shape as OutlinedBorder).side.color, colors.border);
        expect(
          contrast(colors.movingAverage, colors.surface),
          greaterThanOrEqualTo(3),
        );
      }
      await _show(t, _chart());
      Color border() =>
          (t
                      .widgetList<Container>(
                        find.ancestor(
                          of: find.text('成交量'),
                          matching: find.byType(Container),
                        ),
                      )
                      .map((c) => c.decoration)
                      .whereType<ShapeDecoration>()
                      .first
                      .shape
                  as OutlinedBorder)
              .side
              .color;
      final g = await mouse(t);
      await g.moveTo(t.getCenter(find.text('成交量')));
      await t.pumpAndSettle();
      expect(border(), IslandTokens.light.linkHover);
      await g.down(t.getCenter(find.text('成交量')));
      await t.pumpAndSettle();
      expect(border(), IslandTokens.light.linkPressed);
      await g.cancel();
      // The reference `--animal-primary-color-bg`; #d8f4e8 is only the unused
      // fallback in chart.module.less.
      expect(ChartColors.light.toggleOnFill.toARGB32(), 0xffe6f9f6);
      expect(ChartColors.light.movingAverage.toARGB32(), _ma);

      await _show(t, _chart());
      Focus.of(t.element(find.text('成交量'))).requestFocus();
      await t.pump();
      await _keys(t, [LogicalKeyboardKey.space]);
      expect(_on(t, '成交量'), isTrue);
    });

    candle('it wraps in a narrow chart', (t) async {
      await _show(t, _chart(initial: _all), width: 300);
      expect(t.takeException(), isNull);
      await _tap(t, '绘制趋势线');
      expect(t.takeException(), isNull);
    });
  });

  group('volume', () {
    List<IslandChartCandleSeries> volumes(double factor) => [
      IslandChartCandleSeries(
        name: '果价',
        data: [
          for (final (i, v) in <double?>[
            4,
            8,
            0,
            null,
            -1,
            double.infinity,
            double.nan,
          ].indexed)
            IslandChartCandle(
              open: i == 1 ? 22 : 20,
              close: 20.0 + i,
              low: 10,
              high: 30.0 + i,
              volume: v == null ? null : v * factor,
            ),
        ],
      ),
    ];

    candle('bars line up with their candles, do not change the prices, and '
        'zero differs from missing', (t) async {
      final events = <IslandChartDataEvent>[];
      await _show(
        t,
        _chart(
          series: volumes(1),
          initial: {_volume},
          onDataActivate: events.add,
        ),
      );
      final w = plotSize(t).width, slot = (w - 86) / 7;
      double x(int i) => 62 + (i + .5) * slot;
      final bars = _bars(t);
      expect(bars, hasLength(2));
      for (final (i, (rect, color)) in bars.indexed) {
        expect(rect.center.dx, closeTo(x(i), .01));
        expect(rect.width, closeTo(24, .01));
        expect(rect.bottom, closeTo(_axisBottom, .01));
        expect(color, i == 0 ? _rise : _fall);
      }
      expect(bars[1].$1.top, closeTo(_volumeTop, .01));
      expect(bars[0].$1.height, closeTo((_axisBottom - _volumeTop) / 2, .01));

      // Prices 0..40 end above the volumes.
      List<Rect> wicks() => [
        for (final (path, paint) in painted(t).stroked(2))
          if (paint.color.toARGB32() == _rise ||
              paint.color.toARGB32() == _fall)
            path.getBounds(),
      ];
      double y(double v) => _priceBottom - v / 40 * (_priceBottom - _top);
      final prices = wicks();
      expect(prices, hasLength(7));
      for (final (i, wick) in prices.indexed) {
        expect(wick.top, closeTo(y(30.0 + i), .01));
        expect(wick.bottom, closeTo(y(10), .01));
      }

      // None traded is a hairline on the baseline.
      final zero = [
        for (final (path, paint) in painted(t).stroked(1))
          if (paint.color.toARGB32() == _rise) path.getBounds(),
      ].single;
      expect(zero.center, _near(Offset(x(2), _axisBottom)));
      expect(zero.width, closeTo(24, .01));

      // A bar belongs to its candle.
      await t.tapAt(plotPoint(t, bars[1].$1.center));
      await t.pumpAndSettle();
      expect(events.single.dataIndex, 1);
      expect(hasTooltip('开 22 / 收 21 / 低 10 / 高 31 · 成交量 8'), isTrue);
      for (final (i, text) in ['4', '8', '0', '—', '—', '—', '—'].indexed) {
        expect(
          find.bySemanticsLabel(RegExp('^果价，${i + 1}，开 .* · 成交量 $text\$')),
          findsOneWidget,
        );
      }

      await _show(t, _chart(series: volumes(1000000), initial: {_volume}));
      expect(wicks(), prices);
      expect(
        find.bySemanticsLabel(RegExp('^果价，2，.* · 成交量 800万\$')),
        findsOneWidget,
      );
      await t.ensureVisible(find.textContaining('查看数据'));
      await t.tap(find.textContaining('查看数据'));
      await t.pumpAndSettle();
      final rows = t.widget<Table>(find.byType(Table)).children;
      String cell(int row, int column) =>
          ((rows[row].children[column] as Padding).child! as CssLabel).text!;
      expect(
        [for (var i = 0; i < 4; i++) cell(0, i)],
        ['系列', '项目', '数值', '成交量'],
      );
      expect(
        [for (var i = 1; i < 8; i++) cell(i, 3)],
        ['4000000', '8000000', '0', '—', '—', '—', '—'],
      );
      expect(cell(2, 2), isNot(contains('成交量')));
      expect(rows.first.children, hasLength(4));
    });

    candle('bars are opaque and 3:1 on the chart in both themes', (t) async {
      for (final brightness in Brightness.values) {
        await _show(t, _chart(features: {_volume}), brightness: brightness);
        final colors = ChartColors.of(brightness);
        final bars = [
          for (final (path, paint) in painted(t).paths)
            if (paint.style == PaintingStyle.fill &&
                path.getBounds().height > 0 &&
                (path.getBounds().bottom - _axisBottom).abs() < .01)
              paint.color,
        ];
        expect(bars, isNotEmpty);
        for (final color in bars) {
          expect(
            color.toARGB32(),
            anyOf(colors.candleRise.toARGB32(), colors.candleFall.toARGB32()),
          );
          expect(contrast(color, colors.surface), greaterThanOrEqualTo(3));
        }
      }
    });

    candle('the pane keeps 46 to 96 pixels and its captions', (t) async {
      Future<double> top(double height) async {
        await t.pumpWidget(const SizedBox());
        await _show(
          t,
          IslandChart(
            height: height,
            initialCandleFeatures: const {_volume},
            data: IslandChartData.candle(series: _series),
          ),
        );
        return height - 44 - _bars(t, height).last.$1.top;
      }

      expect(await top(180), closeTo(46 - 22, .01));
      expect(await top(300), closeTo(62 - 22, .01));
      expect(await top(600), closeTo(96 - 22, .01));
    });

    candle('captions: volume, its maximum and 0; the maximum is left out '
        'when it would start outside the plot', (t) async {
      Future<List<Rect>> texts(
        List<double?> volumes, {
        double width = 683,
        bool showAxes = true,
      }) async {
        await _show(
          t,
          _chart(
            showAxes: showAxes,
            features: {_volume},
            series: [
              IslandChartCandleSeries(
                name: '果价',
                data: [for (final v in volumes) _candle(10, v)],
              ),
            ],
          ),
          width: width,
        );
        return _axisTexts(t);
      }

      bool caption(Rect r, double left, int characters) =>
          (r.left - left).abs() < .01 &&
          (_baseline(r) - (_volumeTop - 6)).abs() < .01 &&
          r.width == 11.0 * characters;
      Iterable<Rect> tick(List<Rect> all, double right, double baseline) =>
          all.where(
            (r) =>
                (r.right - right).abs() < .01 &&
                (_baseline(r) - baseline).abs() < .01,
          );

      var all = await texts([8, 80]);
      expect(all.where((r) => caption(r, 62, 3)), hasLength(1));
      expect(tick(all, 52, _volumeTop + 4).single.width, 22);
      expect(tick(all, 52, _axisBottom + 4).single.width, 11);

      // 0.0001234 is nine characters, 99px: more than the 52 there are.
      all = await texts([0.0001234]);
      expect(tick(all, 52, _volumeTop + 4), isEmpty);
      expect(tick(all, 52, _axisBottom + 4), hasLength(1));

      // Nothing traded has no maximum; nothing supplied has no scale.
      all = await texts([0]);
      expect(tick(all, 52, _volumeTop + 4), isEmpty);
      expect(tick(all, 52, _axisBottom + 4), hasLength(1));
      all = await texts([null, -1]);
      expect(all.where((r) => caption(r, 62, 5)), hasLength(1));
      expect(tick(all, 52, _axisBottom + 4), isEmpty);

      all = await texts([8], showAxes: false);
      expect(all, hasLength(1));
      expect(caption(all.single, 62, 3), isTrue);
      expect(
        painted(t).paths.where((p) => p.$1.getBounds().top == _axisBottom),
        isEmpty,
      );

      // Plot 180 wide: left 62 × 180 / 280 is under 42.
      all = await texts([8], width: 180 + 40 + 8 / 3);
      const left = 62 * 180 / 280;
      expect(tick(all, left - 10, _axisBottom + 4), isEmpty);
      expect(tick(all, left - 10, _volumeTop + 4), hasLength(1));
    });

    candle('the baseline is dashed grid and the categories stay under it', (
      t,
    ) async {
      await _show(t, _chart(initial: {_volume}));
      final w = plotSize(t).width;
      final baseline = [
        for (final (path, _) in painted(t).stroked(1))
          if ((path.getBounds().top - _axisBottom).abs() < .01) path,
      ].single;
      expect(baseline.getBounds().left, 62);
      expect(baseline.getBounds().right, closeTo(w - 24, 6));
      expect(baseline.computeMetrics().first.length, 3);
      expect(
        _axisTexts(t)
            .where((r) => (_baseline(r) - (_axisBottom + 24)).abs() < .01),
        hasLength(6),
      );
      // The pointer still finds a candle over the volumes.
      final g = await mouse(t);
      await g.moveTo(plotPoint(t, const Offset(64, 250)));
      await t.pumpAndSettle();
      expect(hasTooltip('成交量 100'), isTrue);
    });

    candle('volumes read with four significant digits', (t) async {
      for (final (locale, cases) in [
        (
          'zh',
          {
            8.0: '8',
            600.0: '600',
            1234.56: '1235',
            12345.0: '1.235万',
            99999.0: '10万',
            1.5e8: '1.5亿',
            2.5e12: '2.5万亿',
            .0001234: '0.0001234',
          },
        ),
        (
          'en',
          {999.0: '999', 1234.0: '1.234K', 99999.0: '100K', 2.5e12: '2.5T'},
        ),
      ]) {
        for (final MapEntry(key: volume, value: text) in cases.entries) {
          await _show(
            t,
            _chart(
              features: {_volume},
              series: [
                IslandChartCandleSeries(name: '果价', data: [_candle(1, volume)]),
              ],
            ),
            locale: Locale(locale),
          );
          final word = locale == 'zh' ? '成交量' : 'Volume';
          expect(
            find.bySemanticsLabel(RegExp('^果价.* · $word $text\$')),
            findsOneWidget,
            reason: '$volume',
          );
        }
      }
    });
  });

  group('moving average', () {
    final gap = [
      IslandChartCandleSeries(
        name: '果价',
        data: [
          for (final v in <double?>[
            10,
            20,
            30,
            40,
            50,
            null,
            30,
            40,
            50,
            60,
            70,
          ])
            v == null ? null : _candle(v),
        ],
      ),
      IslandChartCandleSeries(
        name: '茶价',
        data: [_candle(12), _candle(18), _candle(12), _candle(18), _candle(12)],
      ),
    ];

    candle('five consecutive closes of one series, starting again after a '
        'gap; single averages are dots', (t) async {
      await _show(t, _chart(series: gap, initial: {_average}));
      final w = plotSize(t).width, slot = (w - 86) / 11;
      final breadth = (slot / 2 * .6).clamp(0, 24);
      // Closes 0..80.
      Offset at(int i, int series, double v) => Offset(
        62 + (i + .5) * slot + (series - .5) * breadth,
        _axisBottom - v / 80 * (_axisBottom - _top),
      );
      final dots = _averages(t);
      expect(dots, hasLength(3));
      for (final ((path, paint), expected) in [
        (dots[0], at(4, 0, 30)),
        (dots[1], at(10, 0, 50)),
        (dots[2], at(4, 1, 14.4)),
      ]) {
        expect(paint.style, PaintingStyle.fill);
        expect(path.getBounds().width, 5);
        expect(path.getBounds().center, _near(expected));
      }
      final wicks = [
        for (final (path, paint) in painted(t).stroked(2))
          if (paint.color.toARGB32() == _rise) path.getBounds().center.dx,
      ];
      expect(wicks[4], closeTo(at(4, 0, 0).dx, .01));
      expect(wicks.last, closeTo(at(4, 1, 0).dx, .01));
      expect(find.bySemanticsLabel(RegExp('^果价，5，.* · MA5 30\$')), findsOne);
      expect(find.bySemanticsLabel(RegExp('^果价，4，.* · MA5 —\$')), findsOne);
      expect(find.bySemanticsLabel(RegExp('^果价，7，.* · MA5 —\$')), findsOne);
    });

    candle('five candles of two series are no average', (t) async {
      await _show(
        t,
        _chart(
          initial: {_average},
          series: [
            IslandChartCandleSeries(name: '甲', data: [_candle(10)]),
            IslandChartCandleSeries(
              name: '乙',
              data: [null, for (var i = 0; i < 4; i++) _candle(10)],
            ),
          ],
        ),
      );
      expect(_averages(t), isEmpty);
      expect(find.bySemanticsLabel(RegExp('MA5 10\$')), findsNothing);
    });

    candle('a run is one line over the candles and under the active reading, '
        'with its key at the top left', (t) async {
      await _show(t, _chart(initial: {_average, _volume}));
      final w = plotSize(t).width, slot = (w - 86) / 6;
      final (line, paint) = _averages(t).single;
      expect(paint.strokeWidth, 2);
      expect(paint.strokeJoin, StrokeJoin.round);
      expect(paint.strokeCap, StrokeCap.butt);
      double y(double v) => _priceBottom - v / 20 * (_priceBottom - _top);
      final metric = line.computeMetrics().single;
      expect(
        metric.getTangentForOffset(0)!.position,
        _near(Offset(62 + 4.5 * slot, y(12.6))),
      );
      expect(
        metric.getTangentForOffset(metric.length)!.position,
        _near(Offset(62 + 5.5 * slot, y(14.4))),
      );
      final order = [for (final (path, _) in painted(t).paths) path];
      expect(order.last, line, reason: 'after every candle');

      final key = _colored(t, _ma).first.$1.getBounds();
      expect(key, const Rect.fromLTRB(62, 14, 78, 14));
      expect(
        _axisTexts(t)
            .where((r) => r.left == 84 && (_baseline(r) - 18).abs() < .01),
        hasLength(1),
      );

      await t.ensureVisible(find.textContaining('查看数据'));
      await t.tap(find.textContaining('查看数据'));
      await t.pumpAndSettle();
      final rows = t.widget<Table>(find.byType(Table)).children;
      String cell(int row, int column) =>
          ((rows[row].children[column] as Padding).child! as CssLabel).text!;
      expect([cell(0, 3), cell(0, 4)], ['成交量', 'MA5']);
      expect([cell(4, 4), cell(5, 4), cell(6, 4)], ['—', '12.6', '14.4']);
    });

    candle('lines of other kinds stay under their points', (t) async {
      await _show(
        t,
        IslandChart(
          data: IslandChartData.line(
            series: [
              IslandChartSeries.values('果价', const [10, 15]),
            ],
          ),
        ),
      );
      expect(painted(t).paths.last.$2.strokeWidth, isNot(3));
    });
  });

  group('trend lines', () {
    List<IslandChartCandleSeries> part(int from, int to, {String? name}) => [
      IslandChartCandleSeries(
        name: name ?? '果价',
        data: _series.single.data.sublist(from, to),
      ),
    ];

    const enter = LogicalKeyboardKey.enter, escape = LogicalKeyboardKey.escape;
    const left = LogicalKeyboardKey.arrowLeft;
    const right = LogicalKeyboardKey.arrowRight;
    const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;

    candle('keyboard: cancel, finish and undo; the ends follow the price axis '
        'when the volumes go', (t) async {
      final events = <IslandChartDataEvent>[];
      await _show(t, _chart(initial: _all, onDataActivate: events.add));
      final w = plotSize(t).width, slot = (w - 86) / 6;
      double x(int i) => 62 + (i + .5) * slot;
      // Prices 0..20: the cursor starts at the fourth candle and at 10.
      double y(double v, double bottom) => bottom - v / 20 * (bottom - _top);

      expect(find.bySemanticsLabel('趋势线工具'), findsOneWidget);
      expect(_data(t, '撤销趋势线').flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(find.textContaining('依次点击'), findsNothing);
      await _tap(t, '绘制趋势线');
      expect(
        find.bySemanticsLabel('选择起点，4，价格 10。方向键移动，回车确认，Esc 取消'),
        findsOneWidget,
      );
      expect(
        _data(t, t.getSemantics(_surface).label).flagsCollection.isFocused,
        ui.Tristate.isTrue,
      );
      expect(find.text('依次点击起点和终点，或用方向键移动、回车确认。'), findsOneWidget);
      expect(find.bySemanticsLabel('取消划线'), findsOneWidget);
      // Readings are out of reach.
      expect(find.bySemanticsLabel(RegExp('^果价，')), findsNothing);

      await _keys(t, [enter]);
      expect(find.bySemanticsLabel(RegExp('^选择终点')), findsOneWidget);
      await _keys(t, [escape]);
      expect(_surface, findsNothing);
      expect(_line, findsNothing);
      expect(
        _data(t, '绘制趋势线').flagsCollection.isFocused,
        ui.Tristate.isTrue,
        reason: 'focus returns to the action',
      );

      // Straight back in from the keyboard; a point twice is no line.
      await _keys(t, [enter, enter, enter]);
      expect(find.bySemanticsLabel(RegExp('^选择终点')), findsOneWidget);
      await _keys(t, [right, up, enter]);
      expect(_surface, findsNothing);
      expect(find.bySemanticsLabel('趋势线，4 10 至 5 10.2'), findsOneWidget);
      var (from, to, paint) = _overlay(t).lines.single;
      expect(from, _near(Offset(x(3), y(10, _priceBottom))));
      expect(to, _near(Offset(x(4), y(10.2, _priceBottom))));
      expect(paint.color, isSameColorAs(ChartColors.light.ink));
      expect(paint.strokeWidth, 2);
      expect(paint.strokeCap, StrokeCap.round);
      expect(
        t.getSemantics(_line).getSemanticsData().flagsCollection.isImage,
        isTrue,
      );

      await _tap(t, '成交量');
      (from, to, paint) = _overlay(t).lines.single;
      expect(from, _near(Offset(x(3), y(10, _axisBottom))));
      expect(to, _near(Offset(x(4), y(10.2, _axisBottom))));

      await _tap(t, '撤销趋势线');
      expect(_line, findsNothing);
      expect(_overlay(t).lines, isEmpty);
      expect(events, isEmpty);
    });

    candle('after the last undo by pointer, and after a press on empty plot, '
        'no action holds a focus that the next key would outline', (t) async {
      bool focused(String label) =>
          _data(t, label).flagsCollection.isFocused == ui.Tristate.isTrue;
      Future<void> draw() async {
        await _tap(t, '绘制趋势线');
        final surface = t.getRect(_surface);
        for (final at in [.2, .8]) {
          await t.tapAt(surface.centerLeft + Offset(surface.width * at, 0));
          await t.pumpAndSettle();
        }
        expect(_line, findsOneWidget);
      }

      await _show(t, _chart(initial: {_drawing}));
      await draw();
      await _tap(t, '撤销趋势线');
      expect(_line, findsNothing);
      await _keys(t, [escape]);
      expect(focused('绘制趋势线'), isFalse);

      await draw();
      expect(focused('绘制趋势线'), isTrue);
      await t.tapAt(plotPoint(t, const Offset(2, 2)));
      await _keys(t, [escape]);
      expect(focused('绘制趋势线'), isFalse);

      // From the keyboard focus stays in the tools.
      await _tap(t, '绘制趋势线');
      await _keys(t, [enter, right, enter]);
      Focus.of(t.element(find.text('撤销趋势线'))).requestFocus();
      await t.pump();
      await _keys(t, [enter, enter]);
      expect(_line, findsNothing);
      expect(focused('绘制趋势线'), isTrue);
    });

    candle('keyboard moves stay inside the axis, repeat while held, and the '
        'focus outline shows for keys only', (t) async {
      await _show(t, _chart(initial: {_drawing}));
      await _tap(t, '绘制趋势线');
      expect(_outline(t).color, Colors.transparent);
      await _keys(t, [down]);
      expect(find.bySemanticsLabel(RegExp('^选择起点，4，价格 9.8。')), findsOne);
      expect(_outline(t).color, ChartColors.light.focus);
      expect(_outline(t).offset, -2);

      await t.sendKeyDownEvent(left);
      for (var i = 0; i < 9; i++) {
        await t.sendKeyRepeatEvent(left);
      }
      await t.sendKeyUpEvent(left);
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('^选择起点，1，')), findsOneWidget);
      // One step back is one candle: the cursor did not run past the end.
      await _keys(t, [right]);
      expect(find.bySemanticsLabel(RegExp('^选择起点，2，')), findsOneWidget);
      await _keys(t, List.filled(60, down));
      expect(find.bySemanticsLabel(RegExp('^选择起点，2，价格 0。')), findsOne);
      await _keys(t, List.filled(9, right));
      await _keys(t, List.filled(110, up));
      expect(find.bySemanticsLabel(RegExp('^选择起点，6，价格 20。')), findsOne);
    });

    candle('two presses place the ends, then candles react again', (t) async {
      final events = <IslandChartDataEvent>[];
      await _show(
        t,
        _chart(initial: {_drawing, _volume}, onDataActivate: events.add),
      );
      await _tap(t, '绘制趋势线');
      final w = plotSize(t).width, slot = (w - 86) / 6;
      const half = (_top + _priceBottom) / 2;
      Offset point(int i, double y) => Offset(62 + (i + .2) * slot, y);

      expect(
        t.getRect(_surface).shift(-t.getTopLeft(chartCanvas)),
        _nearRect(Rect.fromLTRB(62, _top, w - 24, _priceBottom)),
      );
      final g = await mouse(t);
      await g.moveTo(plotPoint(t, point(1, half)));
      await t.pumpAndSettle();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.precise,
      );
      expect(hasTooltip('点击锁定读数'), isFalse);
      var overlay = _overlay(t);
      final cursor = Offset(62 + 1.5 * slot, half);
      expect(overlay.paths, isEmpty);
      expect(overlay.circles, hasLength(2), reason: 'fill and ring');
      for (final (at, radius, _) in overlay.circles) {
        expect(at, _near(cursor));
        expect(radius, 4);
      }
      expect(
        overlay.circles.first.$3.color,
        isSameColorAs(ChartColors.light.surface),
      );

      await t.tapAt(plotPoint(t, point(1, half)));
      await t.pump();
      await g.moveTo(plotPoint(t, point(4, _top + 20)));
      await t.pump();
      overlay = _overlay(t);
      expect(overlay.paths, hasLength(1));
      expect(
        overlay.paths.single.$1.computeMetrics().first.length,
        closeTo(4, .01),
        reason: 'dashed while drawing',
      );
      expect([for (final c in overlay.circles) c.$2], [3.5, 3.5, 4, 4]);
      expect(overlay.lines, isEmpty);
      expect(overlay.clips.toSet(), hasLength(1));
      expect(
        overlay.clips.first,
        _nearRect(Rect.fromLTRB(62, _top, w - 24, _priceBottom)),
      );

      // A touch places the point where it lands, without hovering first.
      await t.tapAt(plotPoint(t, point(5, _top + 40)));
      await t.pumpAndSettle();
      final (from, to, _) = _overlay(t).lines.single;
      expect(from, _near(cursor));
      expect(to, _near(Offset(62 + 5.5 * slot, _top + 40)));
      expect(events, isEmpty);

      await t.tapAt(plotPoint(t, _bars(t).first.$1.center));
      await t.pumpAndSettle();
      expect(events.single.dataIndex, 0);
    });

    candle('while drawing, a press outside the prices does nothing and a '
        'locked reading waits', (t) async {
      final events = <IslandChartDataEvent>[];
      await _show(
        t,
        _chart(initial: {_drawing, _volume}, onDataActivate: events.add),
      );
      final bar = _bars(t).last.$1.center;
      await t.tapAt(plotPoint(t, bar));
      await t.pumpAndSettle();
      expect(find.text('已锁定：6'), findsOneWidget);
      expect(hasTooltip('成交量 600'), isTrue);
      await _tap(t, '绘制趋势线');
      expect(find.text('已锁定：6'), findsNothing);
      expect(hasTooltip('成交量 600'), isFalse);
      await t.tapAt(plotPoint(t, bar));
      await t.pumpAndSettle();
      expect(events, hasLength(1));
      expect(_surface, findsOneWidget);
      await _tap(t, '取消划线');
      expect(_surface, findsNothing);
      expect(find.text('已锁定：6'), findsOneWidget);
    });

    candle('a drag places the point where it ends', (t) async {
      await _show(t, _chart(initial: {_drawing}));
      await _tap(t, '绘制趋势线');
      final slot = (plotSize(t).width - 86) / 6;
      final g = await t.startGesture(
        plotPoint(t, Offset(62 + 2.5 * slot, 100)),
      );
      await g.moveBy(const Offset(0, 10));
      await g.up();
      await t.pumpAndSettle();
      final (at, radius, _) = _overlay(t).circles.first;
      expect(radius, 3.5);
      expect(at, _near(Offset(62 + 2.5 * slot, 110)));
    });

    candle('a start that the data takes away is chosen again', (t) async {
      Widget chart(List<String> names) => _chart(
        series: part(0, names.length),
        categories: names,
        initial: {_drawing},
      );
      await _show(t, chart(['A', 'B', 'C']));
      await _tap(t, '绘制趋势线');
      await _keys(t, [enter]);
      expect(find.bySemanticsLabel(RegExp('^选择终点，B')), findsOneWidget);
      await _show(t, chart(['D', 'E', 'F']));
      expect(find.bySemanticsLabel(RegExp('^选择起点，E')), findsOneWidget);
      await _keys(t, [enter]);
      expect(find.bySemanticsLabel(RegExp('^选择终点，E')), findsOneWidget);
      await _keys(t, [right, enter]);
      expect(find.bySemanticsLabel(RegExp('^趋势线，E .* 至 F ')), findsOne);
    });

    candle('Escape that leaves drawing stays in the chart', (t) async {
      var outside = 0;
      await _show(
        t,
        Focus(
          canRequestFocus: false,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent) outside++;
            return KeyEventResult.ignored;
          },
          child: _chart(initial: {_drawing}),
        ),
      );
      await _tap(t, '绘制趋势线');
      await _keys(t, [escape]);
      expect(_surface, findsNothing);
      expect(outside, 0, reason: 'a dialog around the chart stays open');
    });

    candle('the drawing repaints for its own changes only', (t) async {
      RenderObject layer(int index) => t
          .renderObjectList(
            find.byWidgetPredicate(
              (w) =>
                  w is CustomPaint &&
                  '${w.painter.runtimeType}' == '_DrawingPainter',
            ),
          )
          .elementAt(index);
      Future<bool> repaints(int index, Future<void> Function() change) async {
        await change();
        await t.pump(null, EnginePhase.layout);
        final dirty = layer(index).debugNeedsPaint;
        // The frame above stopped before painting.
        t.binding.scheduleFrame();
        await t.pumpAndSettle();
        return dirty;
      }

      await _show(t, _chart(initial: {_drawing}));
      await _tap(t, '绘制趋势线');
      await _keys(t, [enter, right, enter]);
      final g = await mouse(t);
      expect(
        await repaints(0, () => g.moveTo(plotPoint(t, const Offset(90, 200)))),
        isFalse,
        reason: 'a hovered candle',
      );
      await _tap(t, '绘制趋势线');
      // The second line starts where its cursor is.
      expect(await repaints(1, () => t.sendKeyEvent(enter)), isTrue);
      expect(await repaints(1, () => t.sendKeyEvent(right)), isTrue);
      expect(await repaints(0, () => t.sendKeyEvent(right)), isFalse);
      await _keys(t, [enter]);
      expect(
        await repaints(0, () => t.tap(find.bySemanticsLabel('撤销趋势线'))),
        isTrue,
      );
      expect(
        await repaints(0, () async {
          await t.pumpWidget(
            chartHost(
              DefaultTextStyle(
                style: const TextStyle(),
                child: _chart(initial: {_drawing}),
              ),
              brightness: Brightness.dark,
            ),
          );
          // The app fades between themes; this frame is its last.
          await t.pump(const Duration(seconds: 1), EnginePhase.layout);
        }),
        isTrue,
      );
    });

    candle('a reading left open by assistive technology does not cover the '
        'drawing', (t) async {
      await _show(t, _chart(initial: {_volume, _drawing}));
      for (var i = 0; i < 2; i++) {
        t.semantics.tap(find.semantics.byLabel(RegExp('^果价，6，')));
        await t.pumpAndSettle();
      }
      expect(hasTooltip('成交量 600'), isTrue, reason: 'unlocked, still read');
      await _tap(t, '绘制趋势线');
      expect(hasTooltip('成交量 600'), isFalse);
    });

    candle('keys pressed past an edge do not add up', (t) async {
      await _show(t, _chart(initial: {_drawing}));
      await _tap(t, '绘制趋势线');
      await _keys(t, [for (var i = 0; i < 9; i++) right]);
      expect(find.bySemanticsLabel(RegExp('^选择起点，6，')), findsOneWidget);
      await _keys(t, [left]);
      expect(find.bySemanticsLabel(RegExp('^选择起点，5，')), findsOneWidget);
    });

    candle('the focus node of the action goes with the chart', (t) async {
      await _show(t, _chart(initial: {_drawing}));
      final node = Focus.of(t.element(find.text('绘制趋势线')));
      await t.pumpWidget(const SizedBox());
      expect(() => node.addListener(() {}), throwsFlutterError);
    });

    candle('Escape elsewhere in the chart leaves drawing too', (t) async {
      await _show(t, _chart(initial: {_drawing}));
      await _tap(t, '绘制趋势线');
      Focus.of(t.element(find.text('成交量'))).requestFocus();
      await t.pumpAndSettle();
      await _keys(t, [escape]);
      expect(_surface, findsNothing);
      expect(_data(t, '绘制趋势线').flagsCollection.isFocused, ui.Tristate.isTrue);
    });

    candle('undo removes the latest line even while the data hides it', (
      t,
    ) async {
      Widget chart(int count) => _chart(
        series: part(0, count),
        categories: ['A', 'B', 'C'].sublist(0, count),
        initial: {_drawing},
      );
      await _show(t, chart(3));
      await _tap(t, '绘制趋势线');
      await _keys(t, [left, enter, right, enter]);
      await _tap(t, '绘制趋势线');
      expect(
        _data(t, '撤销趋势线').flagsCollection.isEnabled,
        ui.Tristate.isFalse,
        reason: 'not while drawing',
      );
      await _keys(t, [enter, right, enter]);
      final first = find.bySemanticsLabel(RegExp('^趋势线，A .* 至 B '));
      final second = find.bySemanticsLabel(RegExp('^趋势线，B .* 至 C '));
      expect(first, findsOneWidget);
      expect(second, findsOneWidget);
      await _show(t, chart(2));
      expect(first, findsOneWidget);
      expect(second, findsNothing);
      await _tap(t, '撤销趋势线');
      await _show(t, chart(3));
      expect(first, findsOneWidget);
      expect(second, findsNothing);
    });

    candle('lines follow their candle by name; an ambiguous name hides them', (
      t,
    ) async {
      Widget chart(List<String> names) => _chart(
        series: part(0, names.length),
        categories: names,
        initial: {_drawing},
      );
      await _show(t, chart(['A', 'B', 'C']));
      await _tap(t, '绘制趋势线');
      await _keys(t, [enter, right, enter]);
      final slot = (plotSize(t).width - 86) / 3;
      await _show(t, chart(['B', 'C', 'D']));
      var (from, to, _) = _overlay(t).lines.single;
      expect(from.dx, closeTo(62 + .5 * slot, .01));
      expect(to.dx, closeTo(62 + 1.5 * slot, .01));
      await _show(t, chart(['B', 'D', 'E']));
      expect(_line, findsNothing, reason: 'C is gone');
      await _show(t, chart(['B', 'A', 'C', 'B']));
      expect(_line, findsNothing, reason: 'which B is unknown');
      await _show(t, chart(['A', 'D', 'C', 'B']));
      expect(_line, findsOneWidget);
      // An unmoved candle needs no unique name.
      await _show(t, chart(['B', 'B', 'C']));
      expect(_line, findsOneWidget);
    });

    candle('names: a candle own name without a category, then its number', (
      t,
    ) async {
      await _show(
        t,
        _chart(
          initial: {_drawing},
          categories: ['A'],
          series: [
            IslandChartCandleSeries(name: '甲', data: [_candle(1), null]),
            IslandChartCandleSeries(
              name: '乙',
              data: [
                _candle(1),
                const IslandChartCandle(
                  open: 1,
                  close: 1,
                  low: 1,
                  high: 1,
                  name: '周二',
                ),
                _candle(1),
              ],
            ),
          ],
        ),
      );
      await _tap(t, '绘制趋势线');
      expect(find.bySemanticsLabel(RegExp('^选择起点，周二，')), findsOneWidget);
      await _keys(t, [right]);
      expect(find.bySemanticsLabel(RegExp('^选择起点，3，')), findsOneWidget);
      await _keys(t, [left, left]);
      expect(find.bySemanticsLabel(RegExp('^选择起点，A，')), findsOneWidget);
    });

    candle('lines outlive the tool and new data, not other series', (t) async {
      Widget chart(String name, {bool on = true}) => _chart(
        series: part(0, 6, name: name),
        features: {if (on) _drawing},
      );
      await _show(t, chart('果价'));
      await _tap(t, '绘制趋势线');
      await _keys(t, [enter, right, enter]);
      await _show(t, chart('果价', on: false));
      expect(_line, findsNothing);
      await _show(t, chart('果价'));
      expect(_line, findsOneWidget);
      await _tap(t, '绘制趋势线');
      expect(_surface, findsOneWidget);
      await _show(t, chart('茶价'));
      expect(_surface, findsNothing);
      expect(_line, findsNothing);
      await _show(t, chart('果价'));
      expect(_line, findsNothing);
    });

    candle('without a plot there is nothing to draw on', (t) async {
      bool enabled() =>
          _data(t, '绘制趋势线').flagsCollection.isEnabled == ui.Tristate.isTrue;
      await _show(t, _chart(initial: {_drawing}));
      expect(enabled(), isTrue);
      await _tap(t, '绘制趋势线');
      await _show(t, _chart(loading: true));
      expect(_surface, findsNothing);
      expect(enabled(), isFalse);
      await _show(t, _chart());
      expect(_surface, findsNothing, reason: 'drawing does not resume');
      expect(enabled(), isTrue);
      await _show(t, _chart(series: const []));
      expect(enabled(), isFalse);
    });

    candle('a line past an explicit axis is clipped and still named in the '
        'plot', (t) async {
      await _show(t, _chart(initial: {_drawing}));
      await _tap(t, '绘制趋势线');
      await _keys(t, [enter, right, up, enter]);
      // 10 and 10.2 are far above an axis ending at 1.
      await _show(t, _chart(min: 0, max: 1));
      expect(_line, findsOneWidget);
      final rect = t.getRect(_line).shift(-t.getTopLeft(chartCanvas));
      expect(rect.top, closeTo(_top - 1, .01));
      expect(rect.bottom, closeTo(_top + 1, .01));
      expect(_overlay(t).lines.single.$1.dy, lessThan(0));
      expect(_overlay(t).clips.single.top, _top);
    });

    candle('moving the cursor lays out nothing else, and nothing keeps '
        'ticking', (t) async {
      final formatted = <double>[];
      await _show(
        t,
        IslandChart(
          initialCandleFeatures: _all,
          valueFormatter: (v) {
            formatted.add(v);
            return '$v';
          },
          data: IslandChartData.candle(series: _series),
        ),
      );
      await _tap(t, '绘制趋势线');
      formatted.clear();
      final g = await mouse(t);
      await g.moveTo(plotPoint(t, const Offset(100, 100)));
      await t.pump();
      expect(formatted, hasLength(1), reason: 'the price under the cursor');
      await t.pumpAndSettle();
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    });
  });

  candle('the tools speak English', (t) async {
    await _show(t, _chart(initial: _all), locale: const Locale('en'));
    for (final label in [
      'Candlestick tools',
      'Advanced mode',
      'Volume',
      'MA5 average',
      'Drawing',
      'Trend line tools',
      'Undo trend line',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    await _tap(t, 'Draw trend line');
    expect(find.bySemanticsLabel('Cancel drawing'), findsOneWidget);
    expect(find.textContaining('press Enter.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Choose the start, 4, price 10. Arrow keys move, Enter confirms, '
        'Esc cancels',
      ),
      findsOneWidget,
    );
    await _keys(t, [LogicalKeyboardKey.enter]);
    expect(find.bySemanticsLabel(RegExp('^Choose the end')), findsOneWidget);
    await _keys(t, [LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.enter]);
    expect(find.bySemanticsLabel('Trend line, 4 10 to 4 10.2'), findsOneWidget);
    // Chinese is five characters wide when no volume was supplied.
    await _show(
      t,
      _chart(
        features: {_volume},
        series: [
          IslandChartCandleSeries(name: 'a', data: [_candle(1)]),
        ],
      ),
      locale: const Locale('en'),
    );
    expect(
      _axisTexts(t).where((r) => r.width == 11.0 * 'No volume'.length),
      hasLength(1),
    );
  });
}
