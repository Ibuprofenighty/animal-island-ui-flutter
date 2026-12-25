import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chart_test.dart' show chartCanvas, chartHost, plotSize, semanticTap;

void main() {
  const contentKey = ValueKey('tooltip-content');
  // Reference ChartTooltip.tsx sets an inline border-box `width` of
  // min(260, max(1, viewportWidth - 16)) with `.tooltip` padding 14px 16px.
  // Builder content wider than that widens the panel up to 400 (owner
  // decision; the reference scrolls it horizontally), both less 32 of padding
  // and never past viewport - 16.
  Future<BoxConstraints> builderConstraints(
    WidgetTester t, {
    required double width,
    double content = 400,
  }) async {
    final semantics = t.ensureSemantics();
    late BoxConstraints seen;
    await t.pumpWidget(
      chartHost(
        IslandChart(
          data: IslandChartData.ring(
            series: const IslandChartSeries(
              name: '区域',
              data: [
                IslandChartValue(30, name: '果园'),
                IslandChartValue(70, name: '海岸'),
              ],
            ),
          ),
          tooltip: IslandChartTooltip(
            builder: (context, tip) => LayoutBuilder(
              builder: (context, constraints) {
                seen = constraints;
                return SizedBox(key: contentKey, width: content, height: 20);
              },
            ),
          ),
        ),
        width: width,
      ),
    );
    await t.pumpAndSettle();
    await semanticTap(t, '区域，海岸，70');
    await t.pumpAndSettle();
    semantics.dispose();
    return seen;
  }

  /// The tooltip panel's left and right in plot coordinates.
  (double, double) panel(WidgetTester t) {
    final rect = t
        .getRect(
          find
              .ancestor(
                of: find.byKey(contentKey),
                matching: find.byType(DecoratedBox),
              )
              .first,
        )
        .shift(-t.getTopLeft(chartCanvas));
    return (rect.left, rect.right);
  }

  testWidgets('narrow builder content keeps the reference 260px panel', (
    t,
  ) async {
    final constraints = await builderConstraints(t, width: 683, content: 100);
    expect(constraints.minWidth, 260 - 32);
    expect(constraints.maxWidth, 400 - 32);
    expect(t.getSize(find.byKey(contentKey)).width, 260 - 32);
    expect(t.takeException(), isNull);
  });

  testWidgets('wide builder content widens the panel up to 400', (t) async {
    await builderConstraints(t, width: 683, content: 300);
    expect(t.getSize(find.byKey(contentKey)).width, 300);
    await builderConstraints(t, width: 683, content: 900);
    expect(t.getSize(find.byKey(contentKey)).width, 400 - 32);
    expect(t.takeException(), isNull);
  });

  testWidgets('the default tooltip content stays 260 wide', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      chartHost(
        IslandChart(
          data: IslandChartData.ring(
            series: const IslandChartSeries(
              name: '区域',
              data: [
                IslandChartValue(30, name: '果园'),
                IslandChartValue(70, name: '海岸'),
              ],
            ),
          ),
        ),
        width: 683,
      ),
    );
    await t.pumpAndSettle();
    await semanticTap(t, '区域，海岸，70');
    await t.pumpAndSettle();
    semantics.dispose();
    final panel = find.ancestor(
      of: find.text('海岸'),
      matching: find.byType(CustomSingleChildLayout),
    );
    final box = find.descendant(
      of: panel.first,
      matching: find.byType(DecoratedBox),
    );
    expect(t.getSize(box.first).width, 260);
  });

  testWidgets('a narrow viewport narrows the tooltip to viewport - 16', (
    t,
  ) async {
    final constraints = await builderConstraints(t, width: 240);
    final viewport = plotSize(t).width;
    expect(viewport, lessThan(260 + 16));
    expect(constraints.maxWidth, closeTo(viewport - 16 - 32, .01));
    expect(constraints.minWidth, constraints.maxWidth);
    final (left, right) = panel(t);
    expect(left, closeTo(8, .01));
    expect(right, closeTo(viewport - 8, .01));
    expect(t.takeException(), isNull);
  });

  testWidgets('a tooltip with room to the right starts 16px after its '
      'reading', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      chartHost(
        IslandChart(
          data: IslandChartData.line(
            series: [
              IslandChartSeries.values('到访', const [1, 2, 3, 4]),
            ],
          ),
          tooltip: IslandChartTooltip(
            builder: (context, tip) =>
                const SizedBox(key: contentKey, width: 100, height: 20),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await semanticTap(t, '到访，1，1');
    await t.pumpAndSettle();
    semantics.dispose();
    // Plot margins 62 and 24; the first of four categories.
    final x = 62 + (plotSize(t).width - 86) / 8;
    final (left, right) = panel(t);
    expect(left, closeTo(x + 16, .01));
    expect(right, closeTo(x + 16 + 260, .01));
  });

  testWidgets('a tooltip without room on either side keeps 8px to the plot '
      'edge', (t) async {
    await builderConstraints(t, width: 400, content: 100);
    final (left, right) = panel(t);
    expect(left, closeTo(8, .01));
    expect(right, closeTo(8 + 260, .01));
  });
}
