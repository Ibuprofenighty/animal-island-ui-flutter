import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Patterns and icon dividers are kept as images between frames. These tests
/// fix what a reader can see: the kept image always shows the current
/// content, colours and size.
void main() {
  final shot = GlobalKey();

  Widget host(Widget child, {double side = 200}) => MaterialApp(
    home: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: shot,
        child: SizedBox.square(dimension: side, child: child),
      ),
    ),
  );

  Future<Uint8List> pixels(WidgetTester t) async {
    // An image is taken once the content has been still for a frame.
    while (t.binding.hasScheduledFrame) {
      await t.pump();
    }
    final boundary =
        shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late Uint8List bytes;
    await t.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      bytes = data!.buffer.asUint8List();
      image.dispose();
    });
    return bytes;
  }

  /// Pixels of [child] mounted fresh, with nothing kept from an earlier frame.
  Future<Uint8List> fresh(
    WidgetTester t,
    Widget child, {
    double side = 200,
  }) async {
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(host(child, side: side));
    await t.pump();
    return pixels(t);
  }

  testWidgets('IslandBackground shows the new pattern after its type changes', (
    t,
  ) async {
    final grid = await fresh(
      t,
      const IslandBackground(type: IslandBackgroundType.grid),
    );
    final cream = await fresh(
      t,
      const IslandBackground(type: IslandBackgroundType.cream),
    );
    expect(cream, isNot(equals(grid)));

    // Still mounted from the cream frame: only the type changes.
    await t.pumpWidget(
      host(const IslandBackground(type: IslandBackgroundType.grid)),
    );
    await t.pump();
    expect(await pixels(t), equals(grid));
  });

  testWidgets('an enlarged scene stays inside its box, before and after it '
      'is kept as an image', (t) async {
    Widget scene() => const Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 100,
        height: 60,
        child: IslandBackground(
          type: IslandBackgroundType.sweetCorner,
          sceneScale: 2.4,
        ),
      ),
    );
    bool spills(Uint8List bytes) {
      for (var y = 0; y < 200; y++) {
        for (var x = 0; x < 200; x++) {
          if ((x >= 100 || y >= 60) && bytes[(y * 200 + x) * 4 + 3] != 0) {
            return true;
          }
        }
      }
      return false;
    }

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(host(scene()));
    // The artwork is read from the asset bundle.
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pump();
    final boundary =
        shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late Uint8List first;
    await t.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      first = data!.buffer.asUint8List();
      image.dispose();
    });
    // The artwork is there: something other than the flat ground is drawn.
    final ground = first.sublist(0, 4);
    var drawn = false;
    for (var i = 0; i < 100 * 4 && !drawn; i += 4) {
      for (var y = 0; y < 60 && !drawn; y++) {
        final at = y * 200 * 4 + i;
        drawn = first[at] != ground[0] || first[at + 1] != ground[1];
      }
    }
    expect(drawn, isTrue);
    expect(spills(first), isFalse);
    expect(spills(await pixels(t)), isFalse);
  });

  testWidgets('IslandBackground repaints its pattern at a new size', (t) async {
    const sprinkles = IslandBackground(type: IslandBackgroundType.sprinkles);
    final large = await fresh(t, sprinkles, side: 300);
    await fresh(t, sprinkles);

    await t.pumpWidget(host(sprinkles, side: 300));
    await t.pump();
    expect(await pixels(t), equals(large));
  });

  testWidgets('IslandBackground keeps painting its child above the pattern', (
    t,
  ) async {
    await t.pumpWidget(
      host(
        const IslandBackground(
          type: IslandBackgroundType.sprinkles,
          child: Center(child: Text('above')),
        ),
      ),
    );
    await t.pump();
    expect(find.text('above'), findsOneWidget);
    final plain = await fresh(
      t,
      const IslandBackground(type: IslandBackgroundType.sprinkles),
    );
    await t.pumpWidget(
      host(
        const IslandBackground(
          type: IslandBackgroundType.sprinkles,
          child: Center(child: Text('above')),
        ),
      ),
    );
    await t.pump();
    expect(await pixels(t), isNot(equals(plain)));
  });

  testWidgets('a patterned IslandCard shows the new pattern colours and keeps '
      'its child laid out as before', (t) async {
    Widget card(IslandColorway pattern) => IslandCard(
      pattern: pattern,
      child: const SizedBox(width: 120, height: 60, child: Text('card')),
    );
    final blue = await fresh(t, card(IslandColorway.blue));
    final green = await fresh(t, card(IslandColorway.green));
    expect(green, isNot(equals(blue)));
    final size = t.getSize(find.byType(IslandCard));

    await t.pumpWidget(host(card(IslandColorway.blue)));
    await t.pump();
    expect(await pixels(t), equals(blue));
    expect(t.getSize(find.byType(IslandCard)), size);
    expect(t.getSize(find.text('card')).isEmpty, isFalse);
  });

  group('an icon IslandDivider', () {
    const first = Color(0xff204060), second = Color(0xffc04020);

    Widget divider(Widget Function(Widget) wrap, ValueNotifier<Color> color) =>
        IslandDivider(
          iconBuilder: (_) => wrap(
            ValueListenableBuilder<Color>(
              valueListenable: color,
              builder: (_, value, _) =>
                  ColoredBox(color: value, child: const SizedBox.expand()),
            ),
          ),
        );

    for (final (name, wrap) in <(String, Widget Function(Widget))>[
      ('shows an icon that changes after the row was still', (child) => child),
      (
        'shows an icon that changes inside its own repaint boundary',
        (child) => RepaintBoundary(child: child),
      ),
    ]) {
      testWidgets(name, (t) async {
        final expected = await fresh(t, divider(wrap, ValueNotifier(second)));
        final color = ValueNotifier(first);
        final before = await fresh(t, divider(wrap, color));
        expect(before, isNot(equals(expected)));

        color.value = second;
        await t.pump();
        expect(await pixels(t), equals(expected));
      });
    }
  });
}
