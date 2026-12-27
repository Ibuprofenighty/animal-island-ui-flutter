import 'dart:ui' as ui;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:animal_island_ui/src/internal/focus_outline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chart_test.dart' hide main;

/// The kept pictures a painter replays on one paint.
List<ui.Picture> _picturesOf(CustomPainter painter, Size size) {
  final canvas = TestRecordingCanvas();
  painter.paint(canvas, size);
  return [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #drawPicture)
        call.invocation.positionalArguments.first as ui.Picture,
  ];
}

void main() {
  testWidgets('a chart paints into a layer of its own', (t) async {
    await t.pumpWidget(
      chartHost(
        IslandChart(
          title: '本周到访人数',
          data: IslandChartData.column(series: [basicSeries]),
        ),
      ),
    );
    await t.pumpAndSettle();
    // The layer the title is painted into belongs to the chart, so a page
    // that scrolls or changes beside the chart does not paint it again.
    final chart = t.renderObject(find.byType(IslandChart));
    RenderObject? layer = t.renderObject(find.text('本周到访人数'));
    while (layer != null && !layer.isRepaintBoundary) {
      layer = layer.parent;
    }
    var inside = false;
    for (RenderObject? at = layer; at != null; at = at.parent) {
      inside |= at == chart;
    }
    expect(inside, isTrue);
  });

  test('a dashed outline is cut once for its inputs and replayed', () {
    IslandDashedBorderPainter painter() => const IslandDashedBorderPainter(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      color: Colors.black,
    );
    const size = Size(200, 80);
    final first = _picturesOf(painter(), size);
    // An equal painter, as a rebuild makes one.
    final again = _picturesOf(painter(), size);
    expect(first, hasLength(1));
    expect(again.single, same(first.single));
    final other = _picturesOf(painter(), const Size(200, 81));
    expect(other.single, isNot(same(first.single)));
  });

  test('an outline that is no longer kept stays drawable', () {
    IslandDashedBorderPainter painter() => const IslandDashedBorderPainter(
      shape: RoundedRectangleBorder(),
      color: Colors.black,
    );
    final first = _picturesOf(painter(), const Size(300, 10)).single;
    // More sizes than are kept: the first is let go.
    for (var i = 0; i < 200; i++) {
      _picturesOf(painter(), Size(300, 11.0 + i));
    }
    expect(
      _picturesOf(painter(), const Size(300, 10)).single,
      isNot(same(first)),
    );
    // A frame that drew it may not have reached the screen yet.
    expect(first.debugDisposed, isFalse);
  });

  testWidgets('a progress track keeps its dots between paints', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: IslandTheme.create(),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: IslandProgress(percent: 40, label: '进度', animated: false),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final canvases = t
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(IslandProgress),
            matching: find.byType(CustomPaint),
          ),
        )
        .where((w) => w.painter != null)
        .toList();
    expect(canvases, isNotEmpty);
    var kept = 0;
    for (final canvas in canvases) {
      final size = t.getSize(find.byWidget(canvas));
      final first = _picturesOf(canvas.painter!, size);
      final again = _picturesOf(canvas.painter!, size);
      expect(again, hasLength(first.length));
      for (var i = 0; i < first.length; i++) {
        if (identical(first[i], again[i])) kept++;
      }
    }
    // The dotted track.
    expect(kept, 1);
  });

  testWidgets('an outline at rest paints nothing; a shown one paints', (
    t,
  ) async {
    Widget box(Color color) => Center(
      child: SizedBox(
        width: 40,
        height: 20,
        child: DecoratedBox(
          decoration: FocusOutline(
            const RoundedRectangleBorder(),
            color,
            width: 2,
            offset: 2,
          ),
        ),
      ),
    );
    await t.pumpWidget(box(Colors.transparent));
    expect(find.byType(DecoratedBox), paintsNothing);
    await t.pumpWidget(box(Colors.black));
    expect(find.byType(DecoratedBox), paints..path(color: Colors.black));
  });
}
