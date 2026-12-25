import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:island_gallery/pages/home.dart';
import 'package:island_gallery/shared/theme.dart';
import 'package:island_gallery/shared/version.g.dart';

import 'support/gallery_fonts.dart';

// Reference `iconFloat ${5.5 + i % 3}s ease-in-out ${-i * 1.2}s infinite`:
// translateY 0 -> -8px -> 0.
void main() {
  setUpAll(loadGalleryFonts);
  testWidgets('the version badge is 21.2px tall', (t) async {
    // Reference `heroVersion`: 12px text at the h1 `line-height: 1.1` with
    // `padding: 4px 10px`, measured 21.19px.
    t.view.physicalSize = const Size(1440, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: galleryTheme(),
        home: Scaffold(
          body: GalleryHome(onNavigate: (_) {}, wallpaperSeed: 42),
        ),
      ),
    );
    final badge = find
        .ancestor(
          of: find.text('v$galleryVersion'),
          matching: find.byType(DecoratedBox),
        )
        .first;
    expect(t.getSize(badge).height, closeTo(21.2, .05));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the hero block sits on the reference lines', (t) async {
    // Reference at 1440x1000 (getBoundingClientRect, 4.1.1): h1 371.11 to
    // 503.11 with baselines at 427.11 and 493.11, the badge centred at
    // 474.91, p 515.11 to 572.89 (two 28.89px lines), button at 600.89.
    t.view.physicalSize = const Size(1440, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: galleryTheme(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(1440, 1000),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: GalleryHome(onNavigate: (_) {}, wallpaperSeed: 42),
          ),
        ),
      ),
    );
    await t.pump();
    final title = t.renderObject<RenderParagraph>(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().startsWith('Animal\n'),
      ),
    );
    final top = title.localToGlobal(Offset.zero).dy;
    expect(top, closeTo(371.11, .01));
    expect(title.size.height, 132);
    expect(
      top + title.getDryBaseline(title.constraints, TextBaseline.alphabetic)!,
      closeTo(427.11, .05),
    );
    final badge = find
        .ancestor(
          of: find.text('v$galleryVersion'),
          matching: find.byType(DecoratedBox),
        )
        .first;
    expect(t.getCenter(badge).dy, closeTo(474.91, .1));
    final subtitle = t.getRect(find.byType(IslandTypewriter));
    expect(subtitle.top, closeTo(515.11, .01));
    expect(subtitle.height, closeTo(57.78, .01));
    expect(
      t.getTopLeft(find.byType(IslandButton).first).dy,
      closeTo(600.89, .01),
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Home background icons float on their own cycle without a '
      'jump', (t) async {
    t.view.physicalSize = const Size(1440, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: IslandTheme.create(),
        home: Scaffold(
          body: GalleryHome(onNavigate: (_) {}, wallpaperSeed: 42),
        ),
      ),
    );
    final icons = find.byWidgetPredicate(
      (w) => w is Opacity && w.opacity == .68,
    );
    expect(icons, findsAtLeastNWidgets(3));
    List<Offset> places() => [
      for (var i = 0; i < 3; i++) t.getTopLeft(icons.at(i)),
    ];
    // Each icon is rotated, so its float is a distance along its own axis.
    final start = places();
    double moved(int i) => (places()[i] - start[i]).distance;

    // Icon 0 starts its 5.5s cycle at rest and is 8px away half-way through.
    await t.pump(const Duration(milliseconds: 2750));
    expect(moved(0), moreOrLessEquals(8, epsilon: .01));
    // Three quarters through, the eased return is half done: 4px.
    await t.pump(const Duration(milliseconds: 1375));
    expect(moved(0), moreOrLessEquals(4, epsilon: .05));
    await t.pump(const Duration(milliseconds: 1375));
    expect(moved(0), moreOrLessEquals(0, epsilon: .01));
    // Icons 1 and 2 run 6.5s and 7.5s cycles, 1.2s and 2.4s ahead: icon 1
    // peaks at 3.25 - 1.2 + 6.5 = 8.55s, icon 2 at 3.75 - 2.4 + 7.5 = 8.85s.
    final lift1 = 8 * Curves.easeInOut.transform(1.2 / 6.5 * 2);
    final lift2 = 8 * Curves.easeInOut.transform(2.4 / 7.5 * 2);
    await t.pump(const Duration(milliseconds: 3050));
    expect(moved(1), moreOrLessEquals(8 - lift1, epsilon: .01));
    await t.pump(const Duration(milliseconds: 300));
    expect(moved(2), moreOrLessEquals(8 - lift2, epsilon: .01));
    await t.pump(const Duration(seconds: 20));
    // No frame-to-frame jump around the former 30s wrap.
    var last = places();
    for (var i = 0; i < 400; i++) {
      await t.pump(const Duration(milliseconds: 16));
      final now = places();
      for (var k = 0; k < 3; k++) {
        expect((now[k] - last[k]).distance, lessThan(.2), reason: 'icon $k');
      }
      last = now;
    }
    await t.pumpWidget(const SizedBox());
  });
}
