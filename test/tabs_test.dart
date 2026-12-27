import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

void main() {
  setUpAll(() async {
    for (final (family, files) in [
      (
        'TabsNunito',
        ['nunito-latin-500-normal.ttf', 'nunito-latin-700-normal.ttf'],
      ),
      ('TabsSans', ['IslandGallerySans-500.ttf', 'IslandGallerySans-900.ttf']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(
          File('example/assets/fonts/$file')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)),
        );
      }
      await loader.load();
    }
  });
  for (final externalWins in [false, true]) {
    testWidgets(
      'Tab reorder reconciles view blur and preserves explicit external focus external=$externalWins',
      (t) async {
        var reverse = false;
        late StateSetter update;
        final requests = <String>[];
        final external = FocusNode();
        try {
          await t.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    StatefulBuilder(
                      builder: (_, set) {
                        update = set;
                        const items = [
                          IslandTab(
                            value: 'a',
                            label: Text('Alpha'),
                            child: Text('Alpha panel'),
                          ),
                          IslandTab(
                            value: 'b',
                            label: Text('Beta'),
                            child: Text('Beta panel'),
                          ),
                        ];
                        return IslandTabs(
                          items: reverse ? items.reversed.toList() : items,
                          value: 'a',
                          onChanged: requests.add,
                        );
                      },
                    ),
                    TextButton(
                      focusNode: external,
                      onPressed: () {},
                      child: const Text('External'),
                    ),
                  ],
                ),
              ),
            ),
          );
          await t.tap(find.text('Alpha'));
          requests.clear();
          await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await t.pumpAndSettle();
          expect(requests, ['b']);
          update(() => reverse = true);
          await t.pump();
          if (externalWins) {
            external.requestFocus();
          } else {
            FocusManager.instance.rootScope.requestScopeFocus();
          }
          await t.pumpAndSettle();
          if (externalWins) {
            expect(external.hasPrimaryFocus, isTrue);
            expect(requests, ['b']);
          } else {
            await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
            await t.pumpAndSettle();
            expect(requests, ['b', 'a']);
          }
          await t.pumpWidget(const SizedBox());
        } finally {
          external.dispose();
        }
      },
    );
  }

  testWidgets('the state dot sits in a CSS normal line box', (t) async {
    // Reference `.tabIcon`: 10px in Nunito with a Noto Sans SC fallback glyph
    // is a 16px line (12 + 4) with its baseline 12px down, centred on the
    // label; the selected dot is scaled 1.2 about the box centre.
    final base = IslandTheme.create(fontFamily: 'TabsNunito');
    await t.pumpWidget(
      MaterialApp(
        theme: base.copyWith(
          textTheme: base.textTheme.apply(fontFamilyFallback: ['TabsSans']),
        ),
        home: Scaffold(
          body: Center(
            child: IslandTabs.uncontrolled(
              items: const [
                IslandTab(
                  value: 'a',
                  label: SizedBox(
                    key: ValueKey('label'),
                    width: 28,
                    height: 21,
                  ),
                  child: Text('A'),
                ),
                IslandTab(
                  value: 'b',
                  label: SizedBox(width: 28, height: 21),
                  child: Text('B'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final centre = t.getCenter(find.byKey(const ValueKey('label'))).dy;
    for (final (glyph, scale) in [('○', 1.0), ('●', 1.2)]) {
      final dot = t.renderObject<RenderParagraph>(
        find.descendant(of: find.text(glyph), matching: find.byType(RichText)),
      );
      final baseline = dot.getDryBaseline(
        dot.constraints,
        TextBaseline.alphabetic,
      )!;
      expect(
        dot.localToGlobal(Offset(0, baseline)).dy - centre,
        closeTo(4 * scale, .01),
        reason: glyph,
      );
    }
  });

  testWidgets('tab label subtree survives focus decoration changes', (
    tester,
  ) async {
    var mounts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IslandTabs.uncontrolled(
            items: [
              IslandTab(
                value: 'a',
                label: _MountProbe(() => mounts++),
                child: const Text('Panel'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(mounts, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(mounts, 1);
  });

  testWidgets(
    'stable values preserve focus/content across reorder and rejected host changes',
    (tester) async {
      var reverse = false;
      var current = 'a';
      final requests = <String>[];
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, set) {
                update = set;
                final items = [
                  const IslandTab(
                    value: 'a',
                    label: Text('Alpha', style: TextStyle(color: Colors.red)),
                    child: TextField(),
                  ),
                  const IslandTab(
                    value: 'b',
                    label: Text('Beta'),
                    child: Text('Beta panel'),
                  ),
                ];
                return IslandTabs(
                  items: reverse ? items.reversed.toList() : items,
                  value: current,
                  onChanged: requests.add,
                );
              },
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'private draft');
      final state = tester.state(find.byType(TextField));
      await tester.tap(find.text('Alpha'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(requests.last, 'b');
      expect(find.text('private draft'), findsOneWidget);
      update(() => reverse = true);
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(TextField)), same(state));
      expect(tester.widget<Text>(find.text('Alpha')).style!.color, Colors.red);
      // Focus follows Beta's value to index zero; ArrowRight now proposes Alpha.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(requests.last, 'a');
      update(() => current = 'b');
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Beta panel'), findsOneWidget);
    },
  );

  testWidgets(
    'uncontrolled active removal selects first remaining, empty collection stays safe',
    (tester) async {
      var values = ['a', 'b'];
      late StateSetter update;
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, set) {
                update = set;
                return IslandTabs.uncontrolled(
                  items: [
                    for (final value in values)
                      IslandTab(
                        value: value,
                        label: Text(value),
                        child: Text('panel $value'),
                      ),
                  ],
                  initialValue: 'b',
                  onChanged: (_) => calls++,
                );
              },
            ),
          ),
        ),
      );
      expect(find.text('panel b'), findsOneWidget);
      update(() => values = ['a']);
      await tester.pumpAndSettle();
      expect(find.text('panel a'), findsOneWidget);
      expect(calls, 0);
      update(() => values = []);
      await tester.pumpAndSettle();
      expect(find.text('panel a'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Tabs use the reference active fill, animate the dot scale and rise the panel once on mount',
    (tester) async {
      String value = 'a';
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, set) {
                update = set;
                return IslandTabs(
                  value: value,
                  onChanged: (_) {},
                  items: const [
                    IslandTab(
                      value: 'a',
                      label: Text('Alpha'),
                      child: Text('Alpha panel'),
                    ),
                    IslandTab(
                      value: 'b',
                      label: Text('Beta'),
                      child: Text('Beta panel'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      double panelTop() => tester.getTopLeft(find.text('Alpha panel')).dy;
      final first = panelTop();
      await tester.pumpAndSettle();
      final settled = panelTop();
      expect(first - settled, closeTo(4, .01));
      // Opaque throughout: no Opacity/FadeTransition wraps required content.
      expect(
        find.ancestor(
          of: find.text('Alpha panel'),
          matching: find.descendant(
            of: find.byType(IslandTabs<String>),
            matching: find.byWidgetPredicate(
              (w) => w is Opacity || w is FadeTransition,
            ),
          ),
        ),
        findsNothing,
      );
      bool hasFill(String label, Color color) => tester
          .widgetList<DecoratedBox>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(DecoratedBox),
            ),
          )
          .any((box) => (box.decoration as BoxDecoration).color == color);
      expect(hasFill('Alpha', const Color(0xff0cc0b5)), isTrue);
      double dotScale(String glyph) => tester
          .widget<AnimatedScale>(
            find.ancestor(
              of: find.text(glyph),
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale;
      expect(dotScale('●'), 1.2);
      update(() => value = 'b');
      await tester.pump();
      expect(hasFill('Beta', const Color(0xff0cc0b5)), isTrue);
      final base = tester.getSize(find.text('●')).width;
      double painted() => tester.getRect(find.text('●')).width;
      expect(painted(), closeTo(base, .01));
      await tester.pump(const Duration(milliseconds: 100));
      expect(painted(), inExclusiveRange(base, base * 1.2));
      await tester.pumpAndSettle();
      expect(painted(), closeTo(base * 1.2, .01));
      // Switching does not replay the mount entrance.
      expect(tester.getTopLeft(find.text('Beta panel')).dy, settled);
    },
  );
  testWidgets(
    'selected Tab fill follows the IslandTokens.leafSelected theme role',
    (tester) async {
      expect(IslandTokens.light.leafSelected, const Color(0xff0cc0b5));
      const custom = Color(0xff2e7d6b);
      for (final (tokens, expected) in [
        (IslandTokens.light, const Color(0xff0cc0b5)),
        (IslandTokens.dark, IslandTokens.dark.leafSelected),
        (IslandTokens.light.copyWith(leafSelected: custom), custom),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: IslandTheme.create(
              brightness: identical(tokens, IslandTokens.dark)
                  ? Brightness.dark
                  : Brightness.light,
              tokens: tokens,
            ),
            home: Scaffold(
              body: IslandTabs<String>(
                value: 'a',
                onChanged: (_) {},
                items: const [
                  IslandTab(value: 'a', label: Text('Alpha'), child: Text('A')),
                  IslandTab(value: 'b', label: Text('Beta'), child: Text('B')),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final fills = tester
            .widgetList<DecoratedBox>(
              find.ancestor(
                of: find.text('Alpha'),
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .map((d) => d.color);
        expect(fills, contains(expected));
      }
    },
  );
  testWidgets(
    'the panel is a Tab stop after the active tab, as the reference',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IslandTabs<String>(
              value: 'a',
              onChanged: (_) {},
              items: const [
                IslandTab(
                  value: 'a',
                  label: Text('Alpha'),
                  child: Text('Panel A'),
                ),
                IslandTab(
                  value: 'b',
                  label: Text('Beta'),
                  child: Text('Panel B'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final tab = FocusManager.instance.primaryFocus;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final panel = FocusManager.instance.primaryFocus!;
      expect(panel, isNot(tab));
      var holdsPanel = false;
      panel.context!.visitChildElements((child) {
        holdsPanel = find
            .descendant(
              of: find.byElementPredicate((e) => e == child),
              matching: find.text('Panel A'),
              matchRoot: true,
            )
            .evaluate()
            .isNotEmpty;
      });
      expect(holdsPanel, isTrue);
    },
  );

  testWidgets('a tab that loses selection drops its shadow at once', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: IslandTheme.create(),
        home: Scaffold(
          body: IslandTabs.uncontrolled(
            items: const [
              IslandTab(value: 'a', label: Text('Alpha'), child: Text('A')),
              IslandTab(value: 'b', label: Text('Beta'), child: Text('B')),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    // Whether any box around the label paints a shadow now, mid-animation
    // included.
    bool shadow(String label) => t
        .renderObjectList<RenderDecoratedBox>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(DecoratedBox),
          ),
        )
        .any((box) {
          final decoration = box.decoration;
          return decoration is BoxDecoration &&
              (decoration.boxShadow ?? const []).isNotEmpty;
        });
    expect(shadow('Alpha'), isTrue);
    await t.tap(find.text('Beta'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    expect(shadow('Alpha'), isFalse);
    expect(shadow('Beta'), isTrue);
    await t.pumpAndSettle();
  });
}

class _MountProbe extends StatefulWidget {
  const _MountProbe(this.onMount);
  final VoidCallback onMount;
  @override
  State<_MountProbe> createState() => _MountProbeState();
}

class _MountProbeState extends State<_MountProbe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const Text('Label');
}
