import 'dart:async';
import 'dart:convert';

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

const _fruit = [
  IslandOption(value: 'a', label: 'Apple'),
  IslandOption(value: 'b', label: 'Berry'),
  IslandOption(value: 'c', label: 'Cherry'),
];

Widget _app(Widget body) => MaterialApp(
  theme: IslandTheme.create(),
  locale: const Locale('zh'),
  localizationsDelegates: IslandLocalizations.delegates,
  supportedLocales: IslandLocalizations.supportedLocales,
  home: IslandDrawerHost(child: Scaffold(body: body)),
);

/// Runs a body with setState, so a test can change what is on screen.
class _Live extends StatefulWidget {
  const _Live(this.builder);
  final Widget Function(BuildContext, StateSetter) builder;
  @override
  State<_Live> createState() => _LiveState();
}

class _LiveState extends State<_Live> {
  @override
  Widget build(BuildContext context) => widget.builder(context, setState);
}

Widget _select({
  IslandSelectVariant variant = IslandSelectVariant.normal,
  bool showSearch = false,
  ValueChanged<String>? onSearch,
  ValueChanged<String?>? onChanged,
}) => IslandSelect<String>.uncontrolled(
  label: 'Choice',
  placeholder: 'Pick one',
  options: _fruit,
  variant: variant,
  showSearch: showSearch,
  onSearch: onSearch,
  onChanged: onChanged,
);

Widget _control(String kind) => switch (kind) {
  'Select' => _select(),
  'DatePicker' => IslandDatePicker.uncontrolled(
    label: 'Date',
    now: () => DateTime(2026, 10, 15),
  ),
  'TimePicker' => const IslandTimePicker.uncontrolled(label: 'Time'),
  _ => const IslandPagination.uncontrolled(total: 100, showSizeChanger: true),
};

Finder _named(String label) => find.byWidgetPredicate(
  (w) =>
      w is Semantics &&
      w.properties.button == true &&
      w.properties.label == label,
);

Finder _trigger(String kind) => switch (kind) {
  'Select' => find.byType(IslandSelect<String>),
  'DatePicker' => _named('Date'),
  'TimePicker' => _named('Time'),
  _ => _named('每页 10 条，10 条/页'),
};

/// Something that exists only inside the open panel.
Finder _inside(String kind) => switch (kind) {
  'Select' => find.text('Berry'),
  'DatePicker' => find.text('今天'),
  'TimePicker' => find.text('此刻'),
  _ => find.text('20 条/页'),
};

Finder _panel(String kind) => find
    .ancestor(
      of: _inside(kind),
      matching: find.byWidgetPredicate(
        (w) => w is Material && w.type == MaterialType.transparency,
      ),
    )
    .first;

/// The part of [finder] that no ancestor cuts off, in screen coordinates.
Rect _visible(WidgetTester t, Finder finder) {
  final box = t.renderObject<RenderBox>(finder);
  var rect = box.localToGlobal(Offset.zero) & box.size;
  RenderObject child = box;
  for (var up = box.parent; up != null; up = up.parent) {
    final clip = up.describeApproximatePaintClip(child);
    if (clip != null) {
      rect = rect.intersect(
        MatrixUtils.transformRect(up.getTransformTo(null), clip),
      );
    }
    child = up;
  }
  return rect;
}

void _expectWhole(WidgetTester t, String kind) {
  final whole = t.getRect(_panel(kind)), seen = _visible(t, _panel(kind));
  expect(seen, rectMoreOrLessEquals(whole, epsilon: .5), reason: kind);
}

bool _focusIn(Finder finder) {
  final element = finder.evaluate().singleOrNull;
  if (element == null) return false;
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return false;
  if (focused == element) return true;
  var found = false;
  focused.visitAncestorElements((up) => !(found = up == element));
  return found;
}

Future<void> _key(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

Future<void> _tab(WidgetTester t, {bool back = false}) async {
  if (back) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(LogicalKeyboardKey.tab);
  if (back) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.pumpAndSettle();
}

Future<void> _click(WidgetTester t, Finder finder) async {
  await t.tap(finder, kind: PointerDeviceKind.mouse);
  await t.pumpAndSettle();
}

void _screen(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

Widget _button(String text, [VoidCallback? onPressed]) =>
    IslandButton(onPressed: onPressed ?? () {}, child: Text(text));

Finder _buttonOf(String text) => find.widgetWithText(IslandButton, text);

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  /// A modal with [onClose] counting instead of closing, on its own route.
  Future<void> openModal(
    WidgetTester t,
    Widget child, {
    required VoidCallback onClose,
    List<Widget> actions = const [],
  }) async {
    await t.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      Navigator.of(t.element(find.byType(Scaffold))).push(
        IslandDialogRoute<void>(
          context: t.element(find.byType(Scaffold)),
          builder: (_) =>
              IslandModal(onClose: onClose, actions: actions, child: child),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  group('nested dialogs', () {
    testWidgets('a modal over a drawer owns Tab and Escape and gives focus '
        'back to the control that opened it', (t) async {
      var drawerClosed = 0;
      late StateSetter update;
      await t.pumpWidget(
        _app(
          _Live((context, setState) {
            update = setState;
            return IslandDrawer(
              open: true,
              onClose: () => drawerClosed++,
              child: Builder(
                builder: (inner) => Column(
                  children: [
                    _button(
                      'open modal',
                      () => showIslandModal<void>(
                        context: inner,
                        builder: (_) => Column(
                          children: [_button('first'), _button('last')],
                        ),
                        actions: (_) => const [],
                      ),
                    ),
                    _button('other'),
                  ],
                ),
              ),
            );
          }),
        ),
      );
      await t.pumpAndSettle();
      await _click(t, find.text('open modal'));
      update(() {});
      await t.pumpAndSettle();
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _tab(t, back: true);
      expect(_focusIn(_buttonOf('last')), isTrue);
      await _tab(t);
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(find.text('first'), findsNothing);
      expect(_focusIn(_buttonOf('open modal')), isTrue);
      expect(drawerClosed, 0, reason: 'the drawer below must stay open');
      await _key(t, LogicalKeyboardKey.escape);
      expect(drawerClosed, 1);
    });

    testWidgets('of two open drawers only the upper one handles Tab and '
        'Escape', (t) async {
      var inner = false, outerClosed = 0;
      await t.pumpWidget(
        _app(
          _Live(
            (context, setState) => Stack(
              children: [
                IslandDrawer(
                  open: true,
                  onClose: () => outerClosed++,
                  child: _button(
                    'open inner',
                    () => setState(() => inner = true),
                  ),
                ),
                IslandDrawer(
                  open: inner,
                  onClose: () => setState(() => inner = false),
                  child: Column(children: [_button('first'), _button('last')]),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await _click(t, find.text('open inner'));
      await _tab(t);
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _tab(t, back: true);
      expect(_focusIn(_buttonOf('last')), isTrue);
      await _tab(t);
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(inner, isFalse);
      expect(_focusIn(_buttonOf('open inner')), isTrue);
      expect(outerClosed, 0, reason: 'the lower drawer must stay open');
      await _key(t, LogicalKeyboardKey.escape);
      expect(outerClosed, 1);
    });

    testWidgets('a drawer inside a modal owns Tab and Escape until it closes', (
      t,
    ) async {
      var modalClosed = 0, open = true;
      await openModal(
        t,
        IslandDrawerHost(
          child: _Live(
            (context, setState) => Column(
              children: [
                _button('modal button', () => setState(() => open = true)),
                IslandDrawer(
                  open: open,
                  onClose: () => setState(() => open = false),
                  child: Column(children: [_button('first'), _button('last')]),
                ),
              ],
            ),
          ),
        ),
        onClose: () => modalClosed++,
      );
      await _tab(t);
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _tab(t, back: true);
      expect(_focusIn(_buttonOf('last')), isTrue);
      await _tab(t);
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(open, isFalse);
      expect(modalClosed, 0);
      await _click(t, find.text('modal button'));
      expect(open, isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(modalClosed, 0);
      expect(_focusIn(_buttonOf('modal button')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(modalClosed, 1);
    });

    testWidgets('of two stacked modals only the upper one handles Tab and '
        'Escape', (t) async {
      var outerClosed = 0;
      await openModal(
        t,
        Builder(
          builder: (context) => _button(
            'open upper',
            () => showIslandModal<void>(
              context: context,
              builder: (_) =>
                  Column(children: [_button('first'), _button('last')]),
              actions: (_) => const [],
            ),
          ),
        ),
        onClose: () => outerClosed++,
      );
      await _click(t, find.text('open upper'));
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _tab(t, back: true);
      expect(_focusIn(_buttonOf('last')), isTrue);
      await _tab(t);
      expect(_focusIn(_buttonOf('first')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(find.text('first'), findsNothing);
      expect(outerClosed, 0);
      expect(_focusIn(_buttonOf('open upper')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(outerClosed, 1);
    });

    testWidgets('an image preview over a modal owns the keyboard, returns '
        'focus and leaves the modal in charge', (t) async {
      var closed = 0;
      await openModal(
        t,
        IslandImage(
          image: MemoryImage(_pixel),
          alt: 'Album',
          width: 60,
          height: 60,
        ),
        onClose: () => closed++,
      );
      await _click(t, _named('Album'));
      await _tab(t);
      expect(_focusIn(_named('关闭预览')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(_named('关闭预览'), findsNothing);
      expect(closed, 0);
      expect(_focusIn(_named('Album')), isTrue);
      await _key(t, LogicalKeyboardKey.escape);
      expect(closed, 1);
    });

    testWidgets('an image preview over a drawer does not close the drawer on '
        'Escape', (t) async {
      var closed = 0;
      await t.pumpWidget(
        _app(
          IslandDrawer(
            open: true,
            onClose: () => closed++,
            child: IslandImage(
              image: MemoryImage(_pixel),
              alt: 'Album',
              width: 60,
              height: 60,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await _click(t, _named('Album'));
      expect(_named('关闭预览'), findsOneWidget);
      await _key(t, LogicalKeyboardKey.escape);
      expect(_named('关闭预览'), findsNothing);
      expect(_focusIn(_named('Album')), isTrue);
      expect(closed, 0, reason: 'the drawer below must stay open');
    });

    for (final kind in ['Select', 'DatePicker', 'TimePicker', 'Pagination']) {
      for (final surface in ['modal', 'drawer']) {
        testWidgets('Escape closes an open $kind panel in a $surface first and '
            'the $surface next', (t) async {
          var closed = 0;
          if (surface == 'modal') {
            await openModal(t, _control(kind), onClose: () => closed++);
          } else {
            await t.pumpWidget(
              _app(
                IslandDrawer(
                  open: true,
                  onClose: () => closed++,
                  child: _control(kind),
                ),
              ),
            );
            await t.pumpAndSettle();
          }
          await _click(t, _trigger(kind));
          expect(_inside(kind), findsOneWidget);
          await _key(t, LogicalKeyboardKey.escape);
          expect(_inside(kind), findsNothing);
          expect(closed, 0);
          await _key(t, LogicalKeyboardKey.escape);
          expect(closed, 1, reason: 'a closed $kind must not consume Escape');
        });
      }
    }

    testWidgets('Tab in a modal that starts with an Upload visits only visible '
        'controls, in both directions', (t) async {
      await openModal(
        t,
        Column(
          children: [
            IslandUpload.uncontrolled(
              label: 'Upload files',
              pickFiles: ({required accept, required multiple}) async =>
                  const [],
              request: (_) async => null,
            ),
            IslandCollapse.uncontrolled(
              question: const Text('More'),
              answer: _button('collapsed'),
            ),
            _button('last'),
            Visibility(
              visible: false,
              maintainState: true,
              child: _button('hidden'),
            ),
          ],
        ),
        onClose: () {},
      );
      await _tab(t);
      expect(_focusIn(_named('Upload files')), isTrue);
      await _tab(t, back: true);
      expect(_focusIn(_buttonOf('last')), isTrue);
      await _tab(t);
      expect(_focusIn(_named('Upload files')), isTrue);
      await _tab(t);
      expect(_focusIn(find.byType(IslandCollapse)), isTrue);
      expect(_focusIn(find.byType(IslandUpload)), isFalse);
      await _tab(t);
      expect(_focusIn(_buttonOf('last')), isTrue);
    });
  });

  group('drawer background', () {
    for (final lowerFirst in [true, false]) {
      testWidgets('two drawers share the receded page until the last one '
          'closes, ${lowerFirst ? 'lower' : 'upper'} first', (t) async {
        var first = false, second = false, presses = 0;
        late StateSetter update;
        final page = GlobalKey();
        await t.pumpWidget(
          _app(
            _Live((context, setState) {
              update = setState;
              return Stack(
                children: [
                  SizedBox.expand(key: page),
                  Center(child: _button('page', () => presses++)),
                  IslandDrawer(
                    open: first,
                    onClose: () {},
                    child: const Text('one'),
                  ),
                  IslandDrawer(
                    open: second,
                    onClose: () {},
                    child: const Text('two'),
                  ),
                ],
              );
            }),
          ),
        );
        await t.pumpAndSettle();
        final original = t.getRect(find.byKey(page));
        update(() => first = true);
        await t.pumpAndSettle();
        final receded = t.getRect(find.byKey(page));
        expect(receded.width, closeTo(original.width * .94, .01));
        update(() => second = true);
        await t.pumpAndSettle();
        update(() => lowerFirst ? first = false : second = false);
        await t.pumpAndSettle();
        expect(t.getRect(find.byKey(page)), receded);
        update(() => first = second = false);
        await t.pumpAndSettle();
        expect(t.getRect(find.byKey(page)), original);
        await _click(t, find.text('page'));
        expect(presses, 1);
      });
    }

    testWidgets('a drawer reopened before the page has come back still '
        'restores it at the end', (t) async {
      var open = false, presses = 0;
      late StateSetter update;
      final page = GlobalKey();
      await t.pumpWidget(
        _app(
          _Live((context, setState) {
            update = setState;
            return Stack(
              children: [
                SizedBox.expand(key: page),
                Center(child: _button('page', () => presses++)),
                IslandDrawer(
                  open: open,
                  onClose: () {},
                  child: const Text('one'),
                ),
              ],
            );
          }),
        ),
      );
      final original = t.getRect(find.byKey(page));
      update(() => open = true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      update(() => open = false);
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      update(() => open = true);
      await t.pumpAndSettle();
      expect(
        t.getRect(find.byKey(page)).width,
        closeTo(original.width * .94, .01),
      );
      update(() => open = false);
      await t.pumpAndSettle();
      expect(t.getRect(find.byKey(page)), original);
      await _click(t, find.text('page'));
      expect(presses, 1);
    });
  });

  testWidgets('turning preview off while it is open frees the page, and '
      'turning it on again does not reopen it', (t) async {
    var preview = true;
    late StateSetter update;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(
      _app(
        _Live((context, setState) {
          update = setState;
          return ListView(
            controller: scroll,
            children: [
              IslandImage(
                image: MemoryImage(_pixel),
                alt: 'Album',
                width: 60,
                height: 60,
                preview: preview,
              ),
              const SizedBox(height: 3000),
            ],
          );
        }),
      ),
    );
    Future<void> wheel() async {
      await t.sendEventToBinding(
        const PointerScrollEvent(
          position: Offset(400, 300),
          scrollDelta: Offset(0, 20),
        ),
      );
      await t.pumpAndSettle();
    }

    await _click(t, _named('Album'));
    expect(_named('关闭预览'), findsOneWidget);
    await wheel();
    expect(scroll.offset, 0);
    update(() => preview = false);
    await t.pumpAndSettle();
    expect(_named('关闭预览'), findsNothing);
    await wheel();
    expect(scroll.offset, 20);
    update(() => preview = true);
    await t.pumpAndSettle();
    expect(_named('关闭预览'), findsNothing);
    await _click(t, _named('Album'));
    expect(_named('关闭预览'), findsOneWidget);
  });

  group('floating panels', () {
    for (final kind in ['Select', 'DatePicker', 'TimePicker', 'Pagination']) {
      testWidgets('$kind panel is whole outside a small scrolling box and '
          'follows its trigger', (t) async {
        _screen(t, const Size(800, 1000));
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await t.pumpWidget(
          _app(
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 450, 40, 0),
              child: SizedBox(
                height: 80,
                child: SingleChildScrollView(
                  controller: scroll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 30),
                      _control(kind),
                      const SizedBox(height: 600),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await _click(t, _trigger(kind));
        _expectWhole(t, kind);
        final anchor = t.getRect(_trigger(kind));
        final before = t.getRect(_panel(kind));
        scroll.jumpTo(20);
        await t.pumpAndSettle();
        expect(t.getRect(_trigger(kind)).top, closeTo(anchor.top - 20, .01));
        expect(t.getRect(_panel(kind)).top, closeTo(before.top - 20, .01));
        _expectWhole(t, kind);
        await _click(t, _inside(kind));
      });

      testWidgets('$kind panel is whole outside the shape of a modal', (
        t,
      ) async {
        _screen(t, const Size(800, 1000));
        var closed = 0;
        await openModal(t, _control(kind), onClose: () => closed++);
        await _click(t, _trigger(kind));
        _expectWhole(t, kind);
        await _click(t, _inside(kind));
        expect(closed, 0);
        expect(find.byType(IslandModal), findsOneWidget);
      });

      testWidgets('$kind panel is whole outside the scrolling body of a '
          'drawer', (t) async {
        _screen(t, const Size(800, 1000));
        var closed = 0;
        await t.pumpWidget(
          _app(
            IslandDrawer(
              open: true,
              onClose: () => closed++,
              placement: IslandDrawerPlacement.top,
              height: 160,
              child: _control(kind),
            ),
          ),
        );
        await t.pumpAndSettle();
        await _click(t, _trigger(kind));
        _expectWhole(t, kind);
        await _click(t, _inside(kind));
        expect(closed, 0);
      });

      testWidgets('$kind panel follows its trigger when content above grows', (
        t,
      ) async {
        _screen(t, const Size(800, 1200));
        var above = 420.0;
        late StateSetter update;
        await t.pumpWidget(
          _app(
            _Live((context, setState) {
              update = setState;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: above),
                  _control(kind),
                ],
              );
            }),
          ),
        );
        await _click(t, _trigger(kind));
        final before = t.getRect(_panel(kind));
        update(() => above += 90);
        await t.pumpAndSettle();
        expect(t.getRect(_panel(kind)).top, closeTo(before.top + 90, .01));
      });

      testWidgets('$kind panel closes when its trigger scrolls out of its '
          'container', (t) async {
        _screen(t, const Size(800, 1000));
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await t.pumpWidget(
          _app(
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 450, 40, 0),
              child: SizedBox(
                height: 80,
                child: SingleChildScrollView(
                  controller: scroll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _control(kind),
                      const SizedBox(height: 600, width: double.infinity),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await _click(t, _trigger(kind));
        expect(_inside(kind), findsOneWidget);
        await t.sendEventToBinding(
          const PointerScrollEvent(
            position: Offset(700, 490),
            scrollDelta: Offset(0, 200),
          ),
        );
        await t.pumpAndSettle();
        expect(scroll.offset, 200);
        expect(_inside(kind), findsNothing);
      });

      testWidgets('$kind panel limits its height when neither side fits and '
          'is whole again when the window grows', (t) async {
        _screen(t, const Size(800, 1400));
        await t.pumpWidget(
          _app(
            Align(alignment: const Alignment(-1, -.1), child: _control(kind)),
          ),
        );
        await _click(t, _trigger(kind));
        final natural = t.getSize(_panel(kind)).height;
        t.view.physicalSize = Size(800, natural + 40);
        await t.pumpAndSettle();
        final short = t.getRect(_panel(kind));
        final anchor = t.getRect(_trigger(kind));
        final roomBelow = natural + 40 - anchor.bottom;
        expect(short.height, lessThan(natural));
        expect(short.overlaps(anchor), isFalse);
        expect(short.top > anchor.bottom, roomBelow > anchor.top);
        expect(short.top, greaterThanOrEqualTo(0));
        expect(short.bottom, lessThanOrEqualTo(natural + 40));
        t.view.physicalSize = const Size(800, 1400);
        await t.pumpAndSettle();
        expect(t.getSize(_panel(kind)).height, closeTo(natural, .01));
      });

      for (final scale in [1.0, 2.0])
        testWidgets(
          '$kind panel that does not quite fit on its usual side opens '
          'whole on the roomier side at text scale $scale',
          (t) async {
            t.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
            Future<Rect> open(double height, double top) async {
              t.view.physicalSize = Size(800, height);
              await t.pumpWidget(
                _app(
                  Stack(
                    key: UniqueKey(),
                    children: [
                      Positioned(left: 40, top: top, child: _control(kind)),
                    ],
                  ),
                ),
              );
              await t.pumpAndSettle();
              await _click(t, _trigger(kind));
              return t.getRect(_panel(kind));
            }

            _screen(t, const Size(800, 1400));
            final natural = await open(1400, 600);
            final anchor = t.getRect(_trigger(kind));
            final up = kind == 'Pagination';
            final gap = up
                ? anchor.top - natural.bottom
                : natural.top - anchor.bottom;
            // Three pixels short of the panel and its gap on the usual side.
            final room = natural.height + gap - 3;
            final cut = up
                ? await open(1400, room - (anchor.top - 600))
                : await open(anchor.bottom + room, 600);
            expect(cut.height, closeTo(natural.height, .01));
          },
        );
    }

    testWidgets('a centred Select panel turns above near the bottom and stays '
        'inside the right edge after its trigger moves', (t) async {
      _screen(t, const Size(600, 480));
      var at = const Offset(200, 100);
      late StateSetter update;
      await t.pumpWidget(
        _app(
          _Live((context, setState) {
            update = setState;
            return Stack(
              children: [Positioned(left: at.dx, top: at.dy, child: _select())],
            );
          }),
        ),
      );
      await _click(t, _trigger('Select'));
      var anchor = t.getRect(_trigger('Select'));
      var panel = t.getRect(_panel('Select'));
      expect(panel.top, closeTo(anchor.bottom + 6, .01));
      expect(panel.center.dx, closeTo(anchor.center.dx, .01));
      update(() => at = const Offset(460, 400));
      await t.pumpAndSettle();
      anchor = t.getRect(_trigger('Select'));
      panel = t.getRect(_panel('Select'));
      expect(panel.bottom, closeTo(anchor.top - 6, .01));
      expect(panel.right, lessThanOrEqualTo(600));
    });

    for (final (at, side, vertical) in [
      (const Offset(200, 200), 'right', 'centre'),
      (const Offset(450, 200), 'left', 'centre'),
      (const Offset(200, 420), 'right', 'above'),
      (const Offset(200, 10), 'right', 'below'),
    ]) {
      testWidgets('a game Select panel at $at opens $side, $vertical', (
        t,
      ) async {
        _screen(t, const Size(600, 480));
        await t.pumpWidget(
          _app(
            Stack(
              children: [
                Positioned(
                  left: at.dx,
                  top: at.dy,
                  child: _select(variant: IslandSelectVariant.game),
                ),
              ],
            ),
          ),
        );
        await _click(t, _trigger('Select'));
        final anchor = t.getRect(_trigger('Select'));
        final panel = t.getRect(_panel('Select'));
        if (side == 'right') {
          expect(panel.left, closeTo(anchor.right + 6, .01));
        } else {
          expect(panel.right, closeTo(anchor.left - 6, .01));
        }
        switch (vertical) {
          case 'centre':
            expect(panel.center.dy, closeTo(anchor.center.dy, .01));
          case 'above':
            expect(panel.bottom, closeTo(anchor.top - 6, .01));
          case _:
            expect(panel.top, closeTo(anchor.bottom + 6, .01));
        }
      });
    }

    testWidgets('a game Select panel falls back below when neither side fits', (
      t,
    ) async {
      _screen(t, const Size(600, 480));
      await t.pumpWidget(
        _app(
          Stack(
            children: [
              Positioned(
                left: 60,
                top: 100,
                child: _select(variant: IslandSelectVariant.game),
              ),
            ],
          ),
        ),
      );
      await _click(t, _trigger('Select'));
      t.view.physicalSize = const Size(260, 480);
      await t.pumpAndSettle();
      final anchor = t.getRect(_trigger('Select'));
      final panel = t.getRect(_panel('Select'));
      expect(panel.top, closeTo(anchor.bottom + 6, .01));
      expect(panel.left, greaterThanOrEqualTo(0));
      expect(panel.right, lessThanOrEqualTo(260));
    });

    testWidgets('the page size menu opens below near the top, and moves there '
        'when scrolling takes away the room above', (t) async {
      _screen(t, const Size(800, 600));
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await t.pumpWidget(
        _app(
          SingleChildScrollView(
            controller: scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 260),
                _control('Pagination'),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      );
      final trigger = _trigger('Pagination'), panel = _panel('Pagination');
      await _click(t, trigger);
      expect(t.getRect(panel).bottom, closeTo(t.getRect(trigger).top - 8, .01));
      final natural = t.getSize(panel).height;
      scroll.jumpTo(240);
      await t.pumpAndSettle();
      expect(t.getRect(panel).top, closeTo(t.getRect(trigger).bottom + 8, .01));
      expect(t.getSize(panel).height, natural);
      await _click(t, find.text('20 条/页'));
      expect(_named('每页 20 条，20 条/页'), findsOneWidget);
      expect(find.text('50 条/页'), findsNothing);
    });

    testWidgets('the page size menu chooses its side again when it gains '
        'options', (t) async {
      _screen(t, const Size(800, 420));
      var sizes = const [10, 20, 50];
      late StateSetter update;
      await t.pumpWidget(
        _app(
          _Live((context, setState) {
            update = setState;
            return Padding(
              padding: const EdgeInsets.only(top: 165),
              child: IslandPagination.uncontrolled(
                total: 100,
                showSizeChanger: true,
                pageSizeOptions: sizes,
              ),
            );
          }),
        ),
      );
      final trigger = _trigger('Pagination'), panel = _panel('Pagination');
      await _click(t, trigger);
      expect(t.getRect(panel).bottom, lessThan(t.getRect(trigger).top));
      update(() => sizes = const [10, 20, 30, 40, 50, 60, 70]);
      await t.pumpAndSettle();
      expect(t.getRect(panel).top, closeTo(t.getRect(trigger).bottom + 8, .01));
      expect(t.getRect(panel).bottom, lessThanOrEqualTo(420));
    });

    for (final showSearch in [false, true]) {
      testWidgets('Tab from the last control closes a '
          '${showSearch ? 'searchable ' : ''}Select', (t) async {
        final searches = <String>[];
        await t.pumpWidget(
          _app(
            Align(
              alignment: Alignment.topLeft,
              child: _select(showSearch: showSearch, onSearch: searches.add),
            ),
          ),
        );
        await _click(t, _trigger('Select'));
        if (showSearch) {
          await t.enterText(find.byType(TextField), 'e');
          await t.pumpAndSettle();
        }
        expect(_inside('Select'), findsOneWidget);
        await _tab(t);
        expect(_inside('Select'), findsNothing);
        expect(searches, showSearch ? ['e', ''] : isEmpty);
      });
    }

    for (final back in [false, true]) {
      testWidgets('leaving the page size menu with ${back ? 'Shift+' : ''}Tab '
          'closes it and a later Escape does not take focus back', (t) async {
        await t.pumpWidget(
          _app(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 200),
                _button('previous'),
                _control('Pagination'),
                _button('next'),
              ],
            ),
          ),
        );
        await _click(t, _trigger('Pagination'));
        expect(_inside('Pagination'), findsOneWidget);
        final outside = _buttonOf(back ? 'previous' : 'next');
        for (var i = 0; i < 20 && !_focusIn(outside); i++) {
          await _tab(t, back: back);
        }
        expect(_focusIn(outside), isTrue);
        await _key(t, LogicalKeyboardKey.escape);
        expect(_focusIn(outside), isTrue);
        expect(_inside('Pagination'), findsNothing);
      });
    }

    for (final kind in ['Select', 'Pagination']) {
      testWidgets('a slow mouse click on a $kind option is not lost', (
        t,
      ) async {
        await t.pumpWidget(
          _app(
            Padding(
              padding: const EdgeInsets.only(top: 200),
              child: _control(kind),
            ),
          ),
        );
        await _click(t, _trigger(kind));
        final mouse = await t.startGesture(
          t.getCenter(_inside(kind)),
          kind: PointerDeviceKind.mouse,
        );
        await t.pump(const Duration(milliseconds: 300));
        await mouse.up();
        await t.pumpAndSettle();
        expect(
          kind == 'Select' ? find.text('Berry') : _named('每页 20 条，20 条/页'),
          findsOneWidget,
        );
        expect(find.text(kind == 'Select' ? 'Cherry' : '50 条/页'), findsNothing);
      });
    }

    testWidgets('choosing a time in a drawer keeps the drawer and the chosen '
        'value', (t) async {
      _screen(t, const Size(800, 1000));
      var closed = 0;
      final changes = <IslandTimeValue?>[];
      await t.pumpWidget(
        _app(
          IslandDrawer(
            open: true,
            onClose: () => closed++,
            child: IslandTimePicker.uncontrolled(
              label: 'Time',
              initialValue: const IslandTimeValue(10, 0),
              minuteStep: 15,
              format: 'HH:mm',
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await _click(t, _trigger('TimePicker'));
      await _click(t, _named('45 分'));
      expect(_inside('TimePicker'), findsOneWidget);
      await _click(t, find.text('确定'));
      expect(changes, [const IslandTimeValue(10, 45)]);
      expect(_inside('TimePicker'), findsNothing);
      expect(_focusIn(_trigger('TimePicker')), isTrue);
      expect(closed, 0);
    });

    for (final kind in ['DatePicker', 'TimePicker']) {
      for (final layout in ['touching below', '40px below', 'beside']) {
        // The picker with the next field at a usual place in a form.
        Widget fields() {
          final next = [_button('next'), _button('after next')];
          return layout == 'beside'
              // Flexible: in a modal the row is narrower than its children.
              ? Row(
                  children: [
                    Flexible(child: _control(kind)),
                    ...next,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _control(kind),
                    if (layout == '40px below') const SizedBox(height: 40),
                    ...next,
                  ],
                );
        }

        Finder panelButton(String label) =>
            find.descendant(of: _panel(kind), matching: _named(label));
        final first = kind == 'DatePicker' ? '上一年' : '0 时';

        testWidgets('in a modal, Tab enters the $kind panel and comes back, '
            'and Escape closes only the panel (next field $layout)', (t) async {
          _screen(t, const Size(800, 1000));
          var closed = 0;
          await openModal(t, fields(), onClose: () => closed++);
          await _click(t, _trigger(kind));
          await _tab(t);
          expect(_inside(kind), findsOneWidget, reason: 'Tab closed the panel');
          expect(_focusIn(panelButton(first)), isTrue);
          await _tab(t, back: true);
          expect(_focusIn(_trigger(kind)), isTrue);
          await _tab(t);
          await _key(t, LogicalKeyboardKey.escape);
          expect(_inside(kind), findsNothing);
          expect(_focusIn(_trigger(kind)), isTrue);
          expect(closed, 0);
        });

        testWidgets('Tab from the last button of the $kind panel goes to the '
            'next field and closes the panel (next field $layout)', (t) async {
          _screen(t, const Size(800, 1000));
          await t.pumpWidget(_app(fields()));
          await _click(t, _trigger(kind));
          Focus.of(t.element(find.text('确定'))).requestFocus();
          await t.pump();
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump();
          expect(_focusIn(_buttonOf('next')), isTrue);
          // The leaving panel is still on screen but no longer a Tab stop.
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump();
          expect(_focusIn(_buttonOf('after next')), isTrue);
          await t.pumpAndSettle();
          expect(_inside(kind), findsNothing);
        });

        testWidgets('Shift+Tab from an open $kind that comes first in a modal '
            'goes to the footer (next field $layout)', (t) async {
          _screen(t, const Size(800, 1000));
          await openModal(
            t,
            fields(),
            onClose: () {},
            actions: [_button('save')],
          );
          await _click(t, _trigger(kind));
          await _tab(t, back: true);
          expect(_focusIn(_buttonOf('save')), isTrue);
          expect(_inside(kind), findsNothing);
          await _tab(t);
          expect(_focusIn(_trigger(kind)), isTrue);
        });
      }
    }

    testWidgets('a host-opened picker entering with its drawer is not asked to '
        'close and ends beside its trigger', (t) async {
      _screen(t, const Size(800, 1000));
      final requests = <bool>[];
      var open = false;
      late StateSetter update;
      await t.pumpWidget(
        _app(
          _Live((context, setState) {
            update = setState;
            return IslandDrawer(
              open: open,
              onClose: () {},
              child: IslandTimePicker.uncontrolled(
                label: 'Time',
                open: open,
                onOpenChanged: requests.add,
              ),
            );
          }),
        ),
      );
      update(() => open = true);
      await t.pumpAndSettle();
      expect(requests, isEmpty);
      final anchor = t.getRect(_trigger('TimePicker'));
      final panel = t.getRect(_panel('TimePicker'));
      expect(panel.top, closeTo(anchor.bottom + 6, .01));
      expect(panel.left, closeTo(anchor.left, .01));
    });
  });

  testWidgets('Enter in the page jumper jumps without submitting the form, and '
      'leaving the field or submitting still works', (t) async {
    final pages = <int>[];
    var submits = 0;
    await t.pumpWidget(
      _app(
        CallbackShortcuts(
          // The Flutter way to submit a form from any of its fields.
          bindings: {
            const SingleActivator(
              LogicalKeyboardKey.enter,
              control: true,
            ): () =>
                submits++,
          },
          child: Form(
            child: Column(
              children: [
                IslandPagination.uncontrolled(
                  total: 100,
                  showQuickJumper: true,
                  onChanged: (v) => pages.add(v.page),
                ),
                _button('save', () => submits++),
              ],
            ),
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), '3');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(pages, [3]);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '');
    expect(submits, 0);
    await t.enterText(find.byType(TextField), '5');
    await _tab(t);
    expect(pages, [3, 5]);
    await _click(t, find.text('save'));
    expect(submits, 1);
    expect(pages, [3, 5]);
  });
}
