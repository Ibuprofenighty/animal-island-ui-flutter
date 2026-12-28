import 'dart:ui' show Tristate;

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  locale: const Locale('zh'),
  localizationsDelegates: IslandLocalizations.delegates,
  supportedLocales: IslandLocalizations.supportedLocales,
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

/// The control with exactly this accessible name, whatever text it draws.
Finder named(String label) => find
    .bySemanticsLabel(RegExp('^${RegExp.escape(label)}(?:\\n|\u0024)'))
    .first;

Future<void> choose(WidgetTester t, String label) async {
  await t.tap(named(label));
  await t.pumpAndSettle();
}

Future<void> press(WidgetTester t, String text) async {
  await t.tap(find.text(text));
  await t.pumpAndSettle();
}

/// Moves keyboard focus onto the control that draws [text].
Future<void> focusOn(WidgetTester t, Finder text) async {
  final node = Focus.of(t.element(text));
  node.requestFocus();
  await t.pumpAndSettle();
  expect(node.hasPrimaryFocus, isTrue, reason: 'the control took focus');
}

bool enabled(WidgetTester t, Finder control) =>
    t.getSemantics(control).flagsCollection.isEnabled == Tristate.isTrue;

/// Whether the day cell named [label] draws the today ring.
bool ringed(WidgetTester t, String label) => t
    .widgetList<Container>(
      find.descendant(of: named(label), matching: find.byType(Container)),
    )
    .map((c) => c.decoration)
    .whereType<BoxDecoration>()
    .any((d) => d.border != null);

void main() {
  group('date picker with disabled dates', () {
    testWidgets('neither Today nor OK submits when every date is disabled', (
      t,
    ) async {
      final values = <DateTime?>[];
      await t.pumpWidget(
        host(
          IslandDatePicker.uncontrolled(
            disabledDate: (_) => true,
            onChanged: values.add,
          ),
        ),
      );
      await choose(t, '选择日期');
      await press(t, '今天');
      await press(t, '确定');
      expect(values, isEmpty);
    });

    testWidgets('Today is a disabled button when today is a disabled date', (
      t,
    ) async {
      var allDisabled = false;
      late StateSetter update;
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, set) {
              update = set;
              final disabled = allDisabled;
              return IslandDatePicker.uncontrolled(
                disabledDate: (_) => disabled,
              );
            },
          ),
        ),
      );
      await choose(t, '选择日期');
      expect(enabled(t, find.text('今天')), isTrue);
      update(() => allDisabled = true);
      await t.pumpAndSettle();
      expect(enabled(t, find.text('今天')), isFalse);
    });

    testWidgets('a pending date disabled before OK is not submitted', (
      t,
    ) async {
      final values = <DateTime?>[];
      Widget picker({bool Function(DateTime)? disabledDate}) => host(
        IslandDatePicker.uncontrolled(
          initialValue: DateTime(2026),
          onChanged: values.add,
          disabledDate: disabledDate,
        ),
      );
      await t.pumpWidget(picker());
      await choose(t, '选择日期');
      await choose(t, '2026年1月2日');
      expect(find.text('2026-01-02'), findsOneWidget);
      await t.pumpWidget(picker(disabledDate: (_) => true));
      await press(t, '确定');
      expect(values, isEmpty);
      expect(find.text('2026-01-01'), findsOneWidget);
    });
  });

  group('date picker keyboard', () {
    for (final (start, key, expected) in [
      (
        DateTime(2026, 1, 31),
        LogicalKeyboardKey.pageDown,
        DateTime(2026, 2, 28),
      ),
      (DateTime(2024, 3, 31), LogicalKeyboardKey.pageUp, DateTime(2024, 2, 29)),
    ]) {
      testWidgets('${key.keyLabel} from day ${start.day} stays inside month '
          '${expected.month}', (t) async {
        final values = <DateTime?>[];
        await t.pumpWidget(
          host(
            IslandDatePicker.uncontrolled(
              initialValue: start,
              onChanged: values.add,
            ),
          ),
        );
        await choose(t, '选择日期');
        await t.sendKeyEvent(key);
        await t.pumpAndSettle();
        expect(find.text('${expected.year}年${expected.month}月'), findsOne);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pumpAndSettle();
        await press(t, '确定');
        expect(values, [expected]);
      });
    }

    testWidgets('Enter on a day selects it and Enter on OK submits it', (
      t,
    ) async {
      final values = <DateTime?>[];
      await t.pumpWidget(
        host(
          IslandDatePicker.uncontrolled(
            initialValue: DateTime(2026),
            onChanged: values.add,
          ),
        ),
      );
      await choose(t, '选择日期');
      await focusOn(t, find.text('9'));
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(values, isEmpty);
      expect(find.text('2026-01-09'), findsOneWidget);
      await focusOn(t, find.text('确定'));
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(values, [DateTime(2026, 1, 9)]);
      expect(find.text('确定'), findsNothing);
    });
  });

  group('date picker left open past midnight', () {
    for (final (mode, expected) in [
      (IslandDatePickerMode.date, DateTime(2026, 2)),
      (IslandDatePickerMode.month, DateTime(2026, 2)),
    ]) {
      testWidgets('Today uses the date of the press (${mode.name} mode)', (
        t,
      ) async {
        var now = DateTime(2026, 1, 31, 23, 59, 57);
        final values = <DateTime?>[];
        await t.pumpWidget(
          host(
            IslandDatePicker.uncontrolled(
              mode: mode,
              now: () => now,
              onChanged: values.add,
            ),
          ),
        );
        await choose(t, '选择日期');
        now = DateTime(2026, 2, 1, 0, 0, 1);
        await press(t, '今天');
        await press(t, '确定');
        expect(values, [expected]);
      });
    }

    Future<void> passMidnight(
      WidgetTester t, {
      bool Function(DateTime)? disabledDate,
      required void Function() before,
    }) async {
      var now = DateTime(2026, 2, 1, 23, 59, 59);
      await t.pumpWidget(
        host(
          IslandDatePicker.uncontrolled(
            open: true,
            now: () => now,
            disabledDate: disabledDate,
          ),
        ),
      );
      // Not pumpAndSettle: the picker's clock advances with each pump.
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      before();
      now = DateTime(2026, 2, 2, 0, 0, 1);
      await t.pump(const Duration(seconds: 2));
      await t.pump();
    }

    testWidgets('the today ring moves to the new day by itself', (t) async {
      await passMidnight(
        t,
        before: () {
          expect(ringed(t, '2026年2月1日'), isTrue);
          expect(ringed(t, '2026年2月2日'), isFalse);
        },
      );
      expect(ringed(t, '2026年2月2日'), isTrue);
      expect(ringed(t, '2026年2月1日'), isFalse);
    });

    testWidgets('Today becomes available when the new day is allowed', (
      t,
    ) async {
      await passMidnight(
        t,
        disabledDate: (d) => d.day == 1,
        before: () => expect(enabled(t, find.text('今天')), isFalse),
      );
      expect(enabled(t, find.text('今天')), isTrue);
    });
  });

  group('month picker with disabled dates', () {
    for (final (entry, act) in <(String, Future<void> Function(WidgetTester))>[
      ('the month grid', (t) => choose(t, '2月')),
      (
        'the keyboard',
        (t) async {
          await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await t.pumpAndSettle();
        },
      ),
      ('Today', (t) => press(t, '今天')),
    ]) {
      testWidgets('a month whose first day is disabled can be chosen with '
          '$entry', (t) async {
        final values = <DateTime?>[];
        await t.pumpWidget(
          host(
            IslandDatePicker.uncontrolled(
              mode: IslandDatePickerMode.month,
              initialValue: DateTime(2026),
              now: () => DateTime(2026, 2, 8, 12),
              disabledDate: (d) => d.day == 1 || d.day == 8,
              onChanged: values.add,
            ),
          ),
        );
        await choose(t, '选择日期');
        await act(t);
        await press(t, '确定');
        expect(values, [DateTime(2026, 2)]);
      });
    }

    testWidgets('a month with no available day is a disabled button', (
      t,
    ) async {
      await t.pumpWidget(
        host(
          IslandDatePicker.uncontrolled(
            mode: IslandDatePickerMode.month,
            initialValue: DateTime(2024),
            disabledDate: (d) => d.month != 2,
          ),
        ),
      );
      await choose(t, '选择日期');
      expect(enabled(t, named('2月')), isTrue);
      expect(enabled(t, named('3月')), isFalse);
    });

    testWidgets('a pending month disabled before OK is not submitted', (
      t,
    ) async {
      final values = <DateTime?>[];
      Widget picker({required bool allDisabled}) => host(
        IslandDatePicker.uncontrolled(
          mode: IslandDatePickerMode.month,
          initialValue: DateTime(2024),
          disabledDate: (d) => allDisabled || d.month != 2,
          onChanged: values.add,
        ),
      );
      await t.pumpWidget(picker(allDisabled: false));
      await choose(t, '选择日期');
      await choose(t, '2月');
      expect(find.text('2024-02'), findsOneWidget);
      await t.pumpWidget(picker(allDisabled: true));
      await press(t, '确定');
      expect(values, isEmpty);
      expect(find.text('2024-01'), findsOneWidget);
    });
  });

  group('time picker keyboard', () {
    testWidgets('Enter on an hour only previews it; Enter on OK submits it', (
      t,
    ) async {
      final values = <IslandTimeValue?>[];
      await t.pumpWidget(
        host(IslandTimePicker.uncontrolled(onChanged: values.add)),
      );
      await t.tap(find.byType(IslandTimePicker));
      await t.pumpAndSettle();
      // The hour column comes first; hour 9 starts below its visible part.
      await focusOn(t, find.text('09', skipOffstage: false).first);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(values, isEmpty);
      expect(find.text('09:00:00'), findsOneWidget);
      await focusOn(t, find.text('确定'));
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(values, [const IslandTimeValue(9, 0)]);
      expect(find.text('确定'), findsNothing);
    });

    testWidgets('Enter while a cancelled panel is leaving submits nothing', (
      t,
    ) async {
      final values = <IslandTimeValue?>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await t.pumpWidget(
        host(
          IslandTimePicker.uncontrolled(
            initialValue: const IslandTimeValue(8, 0),
            focusNode: focus,
            onChanged: values.add,
          ),
        ),
      );
      await t.tap(find.text('08:00:00'));
      await t.pumpAndSettle();
      await choose(t, '9 时');
      expect(find.text('09:00:00'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('确定'), findsOneWidget, reason: 'still leaving');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(values, isEmpty);
      expect(find.text('08:00:00'), findsOneWidget);
      expect(focus.hasPrimaryFocus, isTrue);
    });
  });
}
