import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<int>> pixels(WidgetTester t) async {
  final boundary = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('page')),
  );
  late final List<int> bytes;
  await t.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    bytes = data!.buffer.asUint8List().toList();
  });
  return bytes;
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('PlacedNunito')
      ..addFont(
        File('example/assets/fonts/nunito-latin-500-normal.ttf')
            .readAsBytes()
            .then((b) => ByteData.sublistView(b)),
      );
    await loader.load();
  });

  // Layout moves an enabled control by a fraction of a pixel. Its label is
  // set on a whole pixel of where it is, so it must be painted again; an
  // always-on opacity layer around the control would keep the old picture.
  // A page built at the new position from scratch is the picture to end at.
  testWidgets('a moved label is painted as one laid out there from scratch', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(200, 120);
    addTearDown(t.view.reset);
    final top = ValueNotifier(10.0);
    addTearDown(top.dispose);
    // The same button instance is moved, so the button is not rebuilt.
    Widget page(Widget button) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IslandTheme.create(fontFamily: 'PlacedNunito'),
      home: RepaintBoundary(
        key: const ValueKey('page'),
        child: Material(
          // A scrolling column gives the button the same constraints
          // wherever it is, so moving it does not lay it out again.
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder(
                  valueListenable: top,
                  builder: (_, value, _) => SizedBox(height: value),
                ),
                button,
              ],
            ),
          ),
        ),
      ),
    );
    final button = IslandButton(onPressed: () {}, child: const Text('Save'));
    await t.pumpWidget(page(button));
    await t.pumpAndSettle();
    top.value = 10.6;
    await t.pumpAndSettle();
    final moved = await pixels(t);
    await t.pumpWidget(
      page(
        IslandButton(
          key: UniqueKey(),
          onPressed: () {},
          child: const Text('Save'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(moved, await pixels(t));
  });
}
