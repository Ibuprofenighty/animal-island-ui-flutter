import 'dart:math' as math;
import 'dart:ui';

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chart_test.dart';

// Narrow plots, from the reference 4.1.1 formulas in src/components/Chart
// (Cartesian.tsx, Polar.tsx, Specialty.tsx): margins drawn for 280px shrink
// with the plot, labels are cut or left out by the room they have. The test
// font draws every character 1em wide, the width the reference assumes.

const _height = 300.0;
const _top = 28.0, _bottom = 256.0;

/// The horizontal padding and the 1.5px border, 4/3 at the test pixel ratio.
const _chrome = 40 + 8 / 3;

/// Runs [body]; any error it reports fails, except the overflow of the
/// one-line rows below the plot (查看数据, 已锁定) in parents narrower than
/// their text.
Future<void> _plotErrors(
  WidgetTester t,
  Future<void> Function() body,
  String reason,
) async {
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!'${details.exception}'.startsWith('A RenderFlex overflowed')) {
      report?.call(details);
    }
  };
  try {
    await body();
  } finally {
    FlutterError.onError = report;
  }
  expect(t.takeException(), isNull, reason: reason);
}

/// Pumps [chart] with a plot of [width].
Future<void> _pump(WidgetTester t, IslandChart chart, double width) async {
  await _plotErrors(t, () async {
    await t.pumpWidget(
      chartHost(
        // The Material host style adds letter spacing; labels are measured
        // without it.
        DefaultTextStyle(style: const TextStyle(), child: chart),
        width: width + _chrome,
      ),
    );
    await t.pumpAndSettle();
  }, '$width');
  expect(plotSize(t).width, closeTo(width, .001));
  expect(plotSize(t).height, _height);
}

/// Measures each paragraph while it is painted; the painter disposes it.
class _TextCanvas extends Fake implements Canvas {
  final texts = <Rect>[];

  @override
  void drawParagraph(Paragraph paragraph, Offset offset) =>
      texts.add(offset & Size(paragraph.maxIntrinsicWidth, paragraph.height));

  @override
  void noSuchMethod(Invocation invocation) {}
}

/// Painted texts of font size [size] in plot coordinates.
List<Rect> _texts(WidgetTester t, double size) {
  final canvas = _TextCanvas();
  t.widget<CustomPaint>(chartCanvas).painter!.paint(canvas, plotSize(t));
  return [
    for (final text in canvas.texts)
      if (text.height == size) text,
  ];
}

/// Axis texts that end at [x]: value ticks and bar categories.
List<Rect> _endingAt(WidgetTester t, double x) => [
  for (final text in _texts(t, 11))
    if ((text.right - x).abs() < .01) text,
];

Offset _start(Path path) =>
    path.computeMetrics().first.getTangentForOffset(0)!.position;

Offset _end(Path path) {
  final metric = path.computeMetrics().last;
  return metric.getTangentForOffset(metric.length)!.position;
}

void _inside(Rect text, double width) {
  expect(text.left, greaterThanOrEqualTo(-.001), reason: '$width');
  expect(text.right, lessThanOrEqualTo(width + .001), reason: '$width');
}

IslandChart _column(List<double> values, {String Function(double)? format}) =>
    IslandChart(
      legend: false,
      valueFormatter: format,
      data: IslandChartData.column(
        categories: const ['一', '二', '三'],
        series: [IslandChartSeries.values('到访', values)],
      ),
    );

void main() {
  void narrow(String description, Future<void> Function(WidgetTester t) body) =>
      testWidgets(description, (t) async {
        final handle = t.ensureSemantics();
        await body(t);
        handle.dispose();
      });

  narrow('nothing is painted outside the plot', (t) async {
    // At 40px the 20px minimum radius puts the gauge scale outside.
    await _pump(
      t,
      IslandChart(
        legend: false,
        data: IslandChartData.gauge(
          series: [
            IslandChartSeries.values('转速', const [50]),
          ],
        ),
      ),
      40,
    );
    expect(_texts(t, 11).any((text) => text.right > 40), isTrue);
    final clips = find.ancestor(
      of: chartCanvas,
      matching: find.descendant(
        of: find.byType(IslandChart),
        matching: find.byType(ClipRect),
      ),
    );
    expect(clips, findsOneWidget);
    expect(t.getRect(clips), t.getRect(chartCanvas));
  });

  narrow('every kind lays out in a parent without room for a plot', (t) async {
    const points = [
      IslandChartPointSeries(
        name: '点',
        data: [IslandChartPoint(x: 1, y: 2), IslandChartPoint(x: 3, y: 4)],
      ),
    ];
    final values = [
      IslandChartSeries.values('到访', const [1, 2, 3]),
    ];
    for (final data in [
      for (final type in [
        IslandChartType.column,
        IslandChartType.bar,
        IslandChartType.line,
        IslandChartType.area,
        IslandChartType.mount,
        IslandChartType.mix,
        IslandChartType.pie,
        IslandChartType.ring,
        IslandChartType.rose,
        IslandChartType.funnel,
        IslandChartType.word,
      ])
        basicData(type),
      const IslandChartData.scatter(series: points),
      const IslandChartData.bubble(series: points),
      const IslandChartData.time(series: points),
      const IslandChartData.candle(
        series: [
          IslandChartCandleSeries(
            name: '集市',
            data: [IslandChartCandle(open: 4, close: 6, low: 3, high: 8)],
          ),
        ],
      ),
      IslandChartData.radar(series: values),
      IslandChartData.arcbar(series: values),
      IslandChartData.gauge(series: values),
      _mapData,
    ]) {
      for (final width in [0.0, 1.0]) {
        await _pump(
          t,
          IslandChart(data: data, legend: false, showLabels: true),
          width,
        );
      }
    }
  });

  narrow('a reading opens in a plot narrower than the tooltip margins', (
    t,
  ) async {
    await _pump(
      t,
      IslandChart(
        legend: false,
        data: IslandChartData.column(
          series: [
            IslandChartSeries.values('到访', const [1]),
          ],
        ),
        tooltip: IslandChartTooltip(builder: (context, tip) => Text(tip.name)),
      ),
      10,
    );
    await _plotErrors(t, () => semanticTap(t, '到访，1，1'), 'tooltip');
    expect(find.text('1'), findsOneWidget);
  });

  narrow('margins shrink with the plot below 280 and keep the category '
      'order', (t) async {
    for (final width in [280.0, 240.0, 60.0]) {
      final scale = width / 280;
      await _pump(
        t,
        IslandChart(
          legend: false,
          data: IslandChartData.line(
            categories: const ['甲', '乙', '丙'],
            series: [
              IslandChartSeries.values('到访', const [1, 2, 3]),
            ],
          ),
        ),
        width,
      );
      final left = 62 * scale, plotWidth = width - 86 * scale;
      for (final (i, name) in ['甲', '乙', '丙'].indexed) {
        expect(
          markRect(t, '到访，$name，${i + 1}').center.dx,
          closeTo(left + (i + .5) / 3 * plotWidth, .01),
          reason: '$width',
        );
      }
      await _pump(
        t,
        IslandChart(
          legend: false,
          data: IslandChartData.bar(
            series: [
              IslandChartSeries.values('到访', const [40]),
            ],
          ),
        ),
        width,
      );
      final bar = markRect(t, '到访，1，40');
      expect(bar.left, closeTo(90 * scale, .01), reason: '$width');
      expect(bar.right, closeTo(width - 24 * scale, .01), reason: '$width');
    }
  });

  narrow('value ticks are cut to the left margin and left out when not '
      'one character fits', (t) async {
    double x(double width) => 62 * width / 280 - 10;
    for (final width in [280.0, 200.0, 160.0, 145.0, 120.0, 100.0, 80.0]) {
      await _pump(t, _column(const [10, 20, 30]), width);
      for (final tick in _endingAt(t, x(width))) {
        _inside(tick, width);
      }
    }
    List<double> widths(double plot) => [
      for (final tick in _endingAt(t, x(plot))) tick.width,
    ];
    // Ticks 0, 10, 20, 30. Two characters fit at 145.
    await _pump(t, _column(const [10, 20, 30]), 145);
    expect(widths(145), [11, 22, 22, 22]);
    // One fits at 100: 0 stays, the rest have no room for a character and
    // the ellipsis.
    await _pump(t, _column(const [10, 20, 30]), 100);
    expect(widths(100), [11]);
    await _pump(t, _column(const [10, 20, 30]), 60);
    expect(widths(60), isEmpty);
    // Four fit in the full margin; five become three and the ellipsis.
    await _pump(
      t,
      _column(const [10, 20, 30], format: (v) => v == 0 ? '1234' : '12345'),
      280,
    );
    expect(widths(280), everyElement(44));
    expect(widths(280), hasLength(4));
    // Two characters of room leave one and the ellipsis.
    await _pump(t, _column(const [10, 20, 30], format: (_) => '123'), 145);
    expect(widths(145), [22, 22, 22, 22]);
  });

  narrow('categories under the plot keep eight characters', (t) async {
    for (final width in [640.0, 120.0]) {
      await _pump(
        t,
        IslandChart(
          legend: false,
          data: IslandChartData.column(
            categories: const ['周一早市的人数最多了'],
            series: [
              IslandChartSeries.values('到访', const [1]),
            ],
          ),
        ),
        width,
      );
      final categories = [
        for (final text in _texts(t, 11))
          if (text.top > _bottom) text.width,
      ];
      expect(categories, [closeTo(9 * 11, .01)], reason: '$width');
    }
  });

  narrow('bar categories are cut to the left margin and left out when not '
      'one character fits; its value ticks keep ten characters', (t) async {
    IslandChart bar() => IslandChart(
      legend: false,
      valueFormatter: (_) => '123456789012',
      data: IslandChartData.bar(
        categories: const ['周一早市人数最多', '周二早市人数最多', '周三早市人数最多'],
        series: [
          IslandChartSeries.values('到访', const [1, 2, 3]),
        ],
      ),
    );
    double x(double width) => 90 * math.min(1, width / 280) - 12;
    // floor((left - 12) / 11) - 1 characters and the ellipsis.
    for (final (width, characters) in [
      (640.0, 6),
      (280.0, 6),
      (240.0, 4),
      (200.0, 3),
      (150.0, 2),
      (120.0, 1),
    ]) {
      await _pump(t, bar(), width);
      final labels = _endingAt(t, x(width));
      expect(labels, hasLength(3), reason: '$width');
      for (final label in labels) {
        _inside(label, width);
        expect(
          label.width,
          closeTo((characters + 1) * 11, .01),
          reason: '$width',
        );
      }
    }
    await _pump(t, bar(), 640);
    expect(_texts(t, 11).where((text) => text.width == 11 * 11), isNotEmpty);
    await _pump(t, bar(), 60);
    expect(_endingAt(t, x(60)), isEmpty);
    expect(_texts(t, 11), hasLength(greaterThan(1)));
  });

  narrow('radar keeps a positive radius and its labels inside the plot, or '
      'leaves them out', (t) async {
    // (plot width, radius, label characters without the ellipsis).
    for (final (width, radius, characters) in [
      (640.0, 110.0, 7),
      (300.0, 78.0, 7),
      (260.0, 130 - 72 * 260 / 280, 7),
      (180.0, 26.0, 7),
      (140.0, 6.0, 7),
      (100.0, 1.0, 4),
      (40.0, 1.0, 0),
    ]) {
      await _pump(
        t,
        IslandChart(
          legend: false,
          data: IslandChartData.radar(
            categories: const [
              '东侧果园与花田旁边',
              '西侧海岸与礁石旁边',
              '北侧营地与松林旁边',
              '南侧花田与集市旁边',
            ],
            series: [
              IslandChartSeries.values('到访', const [1, 2, 3, 4]),
            ],
          ),
        ),
        width,
      );
      // The outermost ring is a square on its corner: its half width is the
      // radius.
      final ring = [
        for (final (path, _) in painted(t).stroked(1))
          path.getBounds().width / 2,
      ].reduce(math.max);
      expect(ring, closeTo(radius, .01), reason: '$width');
      final labels = _texts(t, 11);
      expect(labels, hasLength(characters == 0 ? 0 : 4), reason: '$width');
      for (final label in labels) {
        _inside(label, width);
        expect(
          label.width,
          closeTo((characters + 1) * 11, .01),
          reason: '$width',
        );
      }
    }
  });

  narrow('pie labels are cut to the room beside the pie, or left out', (
    t,
  ) async {
    for (final (width, characters) in [
      (640.0, 7),
      (400.0, 4),
      (280.0, 3),
      (200.0, 3),
      (160.0, 2),
      (140.0, 1),
      (120.0, 1),
      (100.0, 0),
    ]) {
      await _pump(
        t,
        IslandChart(
          legend: false,
          showLabels: true,
          data: IslandChartData.pie(
            series: const IslandChartSeries(
              name: '来源',
              data: [
                IslandChartValue(50, name: '广告渠道转化率较高'),
                IslandChartValue(50, name: '自然流量占比也更高'),
              ],
            ),
          ),
        ),
        width,
      );
      final labels = _texts(t, 12);
      expect(labels, hasLength(characters == 0 ? 0 : 2), reason: '$width');
      for (final label in labels) {
        _inside(label, width);
        expect(
          label.width,
          closeTo((characters + 1) * 12, .01),
          reason: '$width',
        );
      }
    }
  });

  narrow('map margins shrink with the plot and west stays west', (t) async {
    for (final width in [280.0, 120.0, 60.0, 48.0, 40.0]) {
      await _pump(t, IslandChart(legend: false, data: _mapData), width);
      final regions = [
        for (final (path, paint) in painted(t).paths)
          if (paint.style == PaintingStyle.fill) path.getBounds(),
      ];
      expect(regions, hasLength(2));
      final margin = 24 * width / 280;
      expect(regions[0].left, closeTo(margin, .01), reason: '$width');
      expect(regions[0].right, closeTo(width / 2, .01), reason: '$width');
      expect(regions[1].left, closeTo(width / 2, .01), reason: '$width');
      expect(regions[1].right, closeTo(width - margin, .01), reason: '$width');
    }
  });

  narrow('the gauge needle keeps its direction and the scale ticks need a '
      '34px radius', (t) async {
    for (final (width, length, ticks) in [
      (640.0, 78.0, 9),
      (120.0, 6.0, 9),
      (112.0, 6.0, 9),
      (111.0, 6.0, 0),
      (60.0, 6.0, 0),
    ]) {
      await _pump(
        t,
        IslandChart(
          legend: false,
          data: IslandChartData.gauge(
            series: [
              IslandChartSeries.values('转速', const [50]),
            ],
          ),
        ),
        width,
      );
      final needle = painted(t).stroked(4).single.$1;
      // 50 of 100 points straight up.
      final pivot = Offset(width / 2, _height / 2 + 20);
      expect((_start(needle) - pivot).distance, lessThan(.01));
      expect(
        (_end(needle) - pivot.translate(0, -length)).distance,
        lessThan(.01),
        reason: '$width',
      );
      expect(painted(t).stroked(2), hasLength(ticks), reason: '$width');
    }
  });

  narrow('marks of a narrow plot stay inside its axes', (t) async {
    await _pump(t, _column(const [10, 20, 30]), 60);
    for (final (i, name) in ['一', '二', '三'].indexed) {
      final mark = markRect(t, '到访，$name，${(i + 1) * 10}');
      expect(mark.left, greaterThanOrEqualTo(62 * 60 / 280));
      expect(mark.right, lessThanOrEqualTo(60 - 24 * 60 / 280));
      expect(mark.top, greaterThanOrEqualTo(_top - .01));
      expect(mark.bottom, closeTo(_bottom, .01));
    }
  });
}

final _mapData = IslandChartData.map(
  series: const IslandChartSeries(
    name: '人数',
    data: [
      IslandChartValue(4, name: '东部'),
      IslandChartValue(6, name: '西部'),
    ],
  ),
  regions: const [
    IslandChartRegion(
      name: '东部',
      polygons: [
        [Offset(0, 0), Offset(1, 0), Offset(1, 1)],
      ],
    ),
    IslandChartRegion(
      name: '西部',
      polygons: [
        [Offset(1, 0), Offset(2, 0), Offset(2, 1)],
      ],
    ),
  ],
);
