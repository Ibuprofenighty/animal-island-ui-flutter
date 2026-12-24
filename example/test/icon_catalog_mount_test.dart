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

  testWidgets('Icon catalog mounts a row of glyphs when it nears the viewport '
      'and keeps it mounted afterwards', (t) async {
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
    // Reference tile 124px (measured, its transparent border included) and
    // `gap: 14`: a 138px row pitch.
    Rect box(String name) => t.getRect(
      find.ancestor(of: tile(name), matching: find.byType(DecoratedBox)).first,
    );
    final below = names.firstWhere((name) => box(name).top > box(first).top);
    expect(box(names[1]).height, 124);
    expect(box(below).top - box(first).top, 138);

    await t.ensureVisible(find.text(last));
    await t.pumpAndSettle();
    expect(glyphIn(last), findsOneWidget);
    // A row that was mounted is not torn down again while scrolling.
    expect(glyphIn(first), findsOneWidget);
    expect(t.getSize(tile(last)), before);
    expect(t.takeException(), isNull);
  });
}
