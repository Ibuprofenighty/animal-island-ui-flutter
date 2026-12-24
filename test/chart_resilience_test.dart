import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chart_test.dart' hide main;

IslandChart _candles() => IslandChart(
  initialCandleFeatures: IslandChartCandleFeature.values.toSet(),
  data: IslandChartData.candle(
    series: [
      IslandChartCandleSeries(
        name: 'P',
        data: [
          for (var i = 0; i < 6; i++)
            IslandChartCandle(
              open: 10.0 + i,
              close: 11.0 + i,
              low: 9.0 + i,
              high: 12.0 + i,
              volume: 100,
            ),
        ],
      ),
    ],
  ),
);

Widget _arcs(List<double> values) => IslandChart(
  data: IslandChartData.arcbar(
    series: [
      for (final (i, value) in values.indexed)
        IslandChartSeries.values('s$i', [value]),
    ],
  ),
);

void main() {
  testWidgets('a reading chart that was never painted can lose a series', (
    t,
  ) async {
    await t.pumpWidget(chartHost(Offstage(child: _arcs([10, 20]))));
    await t.pump();
    await t.pumpWidget(chartHost(Offstage(child: _arcs([10]))));
    await t.pump();
    expect(t.takeException(), isNull);

    Widget page(List<double> values) => MaterialApp(
      home: Scaffold(
        body: ListView(children: [const SizedBox(height: 700), _arcs(values)]),
      ),
    );
    await t.pumpWidget(page([10, 20]));
    await t.pump();
    await t.pumpWidget(page([10]));
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('Escape from the toolbar ends the drawing and keeps the lock', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(chartHost(_candles(), locale: const Locale('en')));
    await t.pumpAndSettle();
    t.semantics.tap(find.semantics.byLabel(RegExp('^P, 6,')));
    await t.pumpAndSettle();
    expect(find.textContaining('Locked'), findsWidgets);
    final locked = find.textContaining('Locked').evaluate().length;

    await t.tap(find.text('Draw trend line'));
    await t.pumpAndSettle();
    // Focus leaves the drawing surface for another control of the chart.
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();

    expect(find.text('Cancel drawing'), findsNothing);
    expect(find.textContaining('Locked').evaluate().length, locked);
    handle.dispose();
  });

  for (final locale in ['en', 'zh'])
    testWidgets('the data summary wraps in a narrow chart at 200% text, '
        '$locale', (t) async {
      for (final width in [120.0, 160.0, 220.0]) {
        await t.pumpWidget(
          chartHost(
            SingleChildScrollView(
              child: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(2)),
                  child: _candles(),
                ),
              ),
            ),
            width: width,
            locale: Locale(locale),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'width $width');
      }
    });

  testWidgets('the data table opens and closes over 0.3s, at once with '
      'reduced motion', (t) async {
    Future<void> host({bool reduced = false}) => t.pumpWidget(
      chartHost(
        SingleChildScrollView(
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: _candles(),
            ),
          ),
        ),
        locale: const Locale('en'),
      ),
    );
    await host();
    await t.pumpAndSettle();
    final summary = find.textContaining('View data');
    final table = find.byType(Table);
    expect(table, findsNothing);

    await t.tap(summary);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    final clip = find.ancestor(
      of: table,
      matching: find.byType(SizeTransition),
    );
    final half = t.getSize(clip.first).height;
    await t.pump(const Duration(milliseconds: 200));
    final full = t.getSize(clip.first).height;
    expect(full, greaterThan(t.getSize(table).height));
    expect(half, inExclusiveRange(0, full));

    await t.tap(summary);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    // The table is still there while it closes.
    expect(table, findsOneWidget);
    expect(t.getSize(clip.first).height, inExclusiveRange(0, full));
    await t.pump(const Duration(milliseconds: 200));
    await t.pump();
    expect(table, findsNothing);

    await host(reduced: true);
    await t.tap(summary);
    await t.pump();
    expect(t.getSize(clip.first).height, full);
    await t.tap(summary);
    await t.pump();
    expect(table, findsNothing);
  });
}
