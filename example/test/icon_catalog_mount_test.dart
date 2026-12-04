import 'support/gallery_fonts.dart';

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:island_gallery/pages/gallery.dart';
import 'package:island_gallery/pages/stories/icon_story.dart';
import 'package:island_gallery/shared/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGalleryFonts);
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('Icon catalog mounts glyphs for the rows near the viewport and '
      'follows scrolling to the last tile', (t) async {
    t.view.physicalSize = const Size(1440, 1000);
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: IslandLocalizations.delegates,
        supportedLocales: IslandLocalizations.supportedLocales,
        theme: galleryTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: GalleryPage(
          key: const ValueKey('icon'),
          path: '/icon',
          onNavigate: (_) {},
        ),
      ),
    );
    await t.pumpAndSettle();
    final story = find.byType(IconStory);
    Finder tile(String name) => find
        .ancestor(
          of: find.descendant(of: story, matching: find.text(name)),
          matching: find.byType(Column),
        )
        .first;
    Finder glyphIn(String name) =>
        find.descendant(of: tile(name), matching: find.byType(IslandIcon));
    final names = t
        .widgetList<Text>(
          find.descendant(
            of: story,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Text &&
                  w.data != 'Icon' &&
                  (w.data?.endsWith('Icon') ?? false),
            ),
          ),
        )
        .map((w) => w.data!)
        .toList();
    // Every tile keeps its name and place whether or not its glyph is mounted.
    expect(names.length, IslandGlyph.values.length);
    final first = names.first, last = names.last;
    expect(glyphIn(first), findsOneWidget);
    expect(glyphIn(last), findsNothing);
    final before = t.getSize(tile(last));

    await t.ensureVisible(find.text(last));
    await t.pumpAndSettle();
    expect(glyphIn(last), findsOneWidget);
    expect(glyphIn(first), findsNothing);
    expect(t.getSize(tile(last)), before);
    expect(t.takeException(), isNull);
  });
}
