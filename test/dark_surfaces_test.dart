import 'dart:ui' as ui;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The reference has no dark theme. These fix what a reader sees there: a
/// surface that is plain or receding does not turn into the brightest thing
/// on a dark page.
void main() {
  final shot = GlobalKey();

  Future<double> luminanceAt(WidgetTester t, Offset global) async {
    final boundary =
        shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final local = boundary.globalToLocal(global);
    late Color colour;
    await t.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final i = (local.dy.round() * image.width + local.dx.round()) * 4;
      colour = Color.fromARGB(
        255,
        bytes.getUint8(i),
        bytes.getUint8(i + 1),
        bytes.getUint8(i + 2),
      );
      image.dispose();
    });
    return colour.computeLuminance();
  }

  Widget app(Brightness brightness, Widget child) => RepaintBoundary(
    key: shot,
    child: MaterialApp(
      theme: IslandTheme.create(brightness: brightness),
      locale: const Locale('zh'),
      localizationsDelegates: IslandLocalizations.delegates,
      supportedLocales: IslandLocalizations.supportedLocales,
      home: child,
    ),
  );

  testWidgets('a disabled text field is dimmer than an enabled one in a dark '
      'theme, and greyer than one in a light theme', (t) async {
    Future<(double, double)> fills(Brightness brightness) async {
      await t.pumpWidget(
        app(
          brightness,
          const Scaffold(
            body: Column(
              children: [
                SizedBox(
                  width: 240,
                  child: IslandTextField(key: Key('on'), label: 'On'),
                ),
                SizedBox(
                  width: 240,
                  child: IslandTextField(
                    key: Key('off'),
                    label: 'Off',
                    enabled: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      // Near the right end of the pill, which is the bottom of the field,
      // clear of text.
      Offset spot(String key) =>
          t.getRect(find.byKey(Key(key))).bottomRight - const Offset(24, 20);
      return (
        await luminanceAt(t, spot('on')),
        await luminanceAt(t, spot('off')),
      );
    }

    final (darkOn, darkOff) = await fills(Brightness.dark);
    expect(darkOff, lessThan(darkOn));
    final (lightOn, lightOff) = await fills(Brightness.light);
    expect(lightOff, lessThan(lightOn));
    expect(darkOff, lessThan(lightOff));
  });

  testWidgets('the backplane behind a receding page follows the theme', (
    t,
  ) async {
    Future<double> backplane(Brightness brightness) async {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        app(
          brightness,
          IslandDrawerHost(
            child: Scaffold(
              body: IslandDrawer(
                open: true,
                onClose: () {},
                title: const Text('Drawer'),
                child: const Text('Body'),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      // The page has receded from the corner of the view.
      return luminanceAt(t, const Offset(2, 2));
    }

    // Seen through the drawer's mask: white stays pale, the dark tone stays
    // below the dark canvas.
    expect(await backplane(Brightness.light), greaterThan(.5));
    expect(await backplane(Brightness.dark), lessThan(.02));
  });
}
