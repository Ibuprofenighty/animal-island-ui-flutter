import 'dart:async';

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 400, child: child)),
);

IslandFormController controllerWith(Map<String, Object?> values) {
  final c = IslandFormController(initialValues: values);
  addTearDown(c.dispose);
  return c;
}

IslandFormTextField field(
  String name, {
  Key? key,
  String? initialValue,
  List<IslandFormValidator<String>> validators = const [],
  FocusNode? focusNode,
}) => IslandFormTextField(
  key: key,
  name: name,
  label: name,
  initialValue: initialValue,
  validators: validators,
  focusNode: focusNode,
);

String shown(WidgetTester t, [int index = 0]) =>
    t.widget<EditableText>(find.byType(EditableText).at(index)).controller.text;

/// The two ways a person or the app can submit a form.
Future<void> submitWith(
  WidgetTester t,
  String entry,
  IslandFormController c,
) async {
  if (entry == 'the Enter key') {
    await t.showKeyboard(find.byType(EditableText).first);
    await t.testTextInput.receiveAction(TextInputAction.done);
  } else {
    unawaited(c.submit());
  }
  await t.pump();
}

/// Reads the exception of the last frame. A tree that broke while building is
/// removed first, so that one failure cannot spill into the next test.
Future<Object?> buildError(WidgetTester t) async {
  final error = t.takeException() as Object?;
  if (error != null) {
    await t.pumpWidget(const SizedBox());
    t.takeException();
  }
  return error;
}

const entries = ['the Enter key', 'the controller'];

void main() {
  group('Button', () {
    testWidgets(
      'a focused button ignores taps, Enter and Space while busy and submits '
      'again afterwards',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final focus = FocusNode();
        addTearDown(focus.dispose);
        var presses = 0, submits = 0;
        Future<void> show(bool busy) => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              onFinish: (_) => submits++,
              children: [
                IslandButton(
                  busy: busy,
                  focusNode: focus,
                  onPressed: () {
                    presses++;
                    unawaited(c.submit());
                  },
                  child: const Text('Send'),
                ),
              ],
            ),
          ),
        );
        await show(false);
        focus.requestFocus();
        await t.pump();
        expect(focus.hasFocus, isTrue);
        await show(true);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.sendKeyEvent(LogicalKeyboardKey.space);
        await t.tap(find.text('Send'));
        await t.pump();
        expect(presses, 0);
        expect(submits, 0);
        await show(false);
        await t.tap(find.text('Send'));
        await t.pump();
        expect(presses, 1);
        expect(submits, 1);
      },
    );
  });

  group('Form values and reset', () {
    testWidgets(
      'changing the controller or the field name shows that field and not the '
      'previous text',
      (t) async {
        final first = controllerWith({}), second = controllerWith({});
        Future<void> show(IslandFormController c, String name) async {
          await t.pumpWidget(
            host(IslandForm(controller: c, children: [field(name)])),
          );
          await t.pump();
        }

        await show(first, 'name');
        await t.enterText(find.byType(EditableText), 'Tom');
        await show(second, 'name');
        expect(second.value<String>('name'), isNull);
        expect(shown(t), '');
        await t.enterText(find.byType(EditableText), 'Tim');
        await show(second, 'other');
        expect(shown(t), '');
        await show(first, 'name');
        expect(shown(t), 'Tom');
      },
    );

    testWidgets(
      'a field initial value applies once, yields to the form initial value '
      'and reports no change',
      (t) async {
        final c = controllerWith({'level': '0'});
        var changes = 0;
        Future<void> show(String initial) => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              onValuesChanged: (_, _) => changes++,
              children: [
                field('name', initialValue: initial),
                field('level', initialValue: '1'),
              ],
            ),
          ),
        );
        await show('Tom');
        expect(shown(t), 'Tom');
        expect(c.values, {'name': 'Tom', 'level': '0'});
        expect(c.isTouched('name'), isFalse);
        c.setValues({'name': 'Tim', 'level': '2'});
        await show('Jerry');
        expect(shown(t), 'Tim');
        c.reset();
        await t.pump();
        expect(c.values, {'name': 'Tom', 'level': '0'});
        expect(shown(t), 'Tom');
        expect(changes, 0);
      },
    );

    testWidgets(
      'a value set before the field mounts is shown, and reset returns to the '
      'field initial value',
      (t) async {
        final c = controllerWith({});
        c.setValues({'name': 'Tim'});
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [field('name', initialValue: 'Tom')],
            ),
          ),
        );
        expect(shown(t), 'Tim');
        c.reset();
        await t.pump();
        expect(shown(t), 'Tom');
      },
    );

    testWidgets(
      'setting values does not create initial values, and a partial reset '
      'keeps the value, touched state and errors of other fields',
      (t) async {
        final c = controllerWith({});
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field('name'),
                field('other', validators: [(_, _) => 'Wrong']),
              ],
            ),
          ),
        );
        c.setValues({'name': 'Tom'});
        c.setValues({'other': 'keep'}, userInitiated: true);
        await t.pump();
        expect(c.errors('other'), ['Wrong']);
        c.reset(names: ['name']);
        await t.pump();
        expect(c.value<String>('name'), isNull);
        expect(c.value<String>('other'), 'keep');
        expect(c.isTouched('other'), isTrue);
        expect(c.errors('other'), ['Wrong']);
        expect(find.text('Wrong'), findsOneWidget);
      },
    );

    testWidgets(
      'resetting a field without an initial value empties value and editor',
      (t) async {
        final c = controllerWith({});
        await t.pumpWidget(
          host(IslandForm(controller: c, children: [field('name')])),
        );
        await t.enterText(find.byType(EditableText), 'Tom');
        await t.pump();
        expect(c.value<String>('name'), 'Tom');
        c.reset();
        await t.pump();
        expect(c.value<String>('name'), isNull);
        expect(shown(t), '');
      },
    );

    testWidgets(
      'clearing one field from code empties its editor and leaves the focused '
      'field alone',
      (t) async {
        final c = controllerWith({});
        final note = FocusNode();
        addTearDown(note.dispose);
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field('name'),
                field('note', focusNode: note),
              ],
            ),
          ),
        );
        await t.enterText(find.byType(EditableText).first, 'Tom');
        await t.enterText(find.byType(EditableText).last, 'kept');
        await t.pump();
        c.setValues({'name': null});
        await t.pump();
        expect(c.value<String>('name'), isNull);
        expect(shown(t), '');
        expect(note.hasFocus, isTrue);
        expect(shown(t, 1), 'kept');
      },
    );

    testWidgets(
      'a partial reset of a text field and a checkbox keeps the other control',
      (t) async {
        final c = controllerWith({});
        final note = FocusNode();
        addTearDown(note.dispose);
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field('name'),
                IslandFormField<bool>(
                  name: 'agree',
                  builder: (_, b) => IslandCheckbox(
                    label: 'Agree',
                    value: b.value ?? false,
                    onChanged: b.onChanged,
                  ),
                ),
                field('note', focusNode: note),
              ],
            ),
          ),
        );
        bool checked() =>
            t.widget<IslandCheckbox>(find.byType(IslandCheckbox)).value;
        await t.enterText(find.byType(EditableText).first, 'Tom');
        await t.tap(find.text('Agree'));
        await t.enterText(find.byType(EditableText).last, 'kept');
        await t.pump();
        expect(checked(), isTrue);
        c.reset(names: ['name', 'agree']);
        await t.pump();
        expect(shown(t), '');
        expect(checked(), isFalse);
        expect(note.hasFocus, isTrue);
        expect(shown(t, 1), 'kept');
        expect(c.value<String>('note'), 'kept');
        await t.pumpAndSettle();
      },
    );

    testWidgets(
      'a full reset clears the error, touched and validating state of a field '
      'that never had a value',
      (t) async {
        final c = controllerWith({});
        final check = Completer<String?>();
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field('name', validators: [(_, _) => 'Enter a name']),
                field('other', validators: [(_, _) => check.future]),
              ],
            ),
          ),
        );
        await c.validate(names: ['name']);
        await t.pump();
        expect(find.text('Enter a name'), findsOneWidget);
        unawaited(c.validate(names: ['other']));
        expect(c.isValidating('other'), isTrue);
        c.reset();
        await t.pump();
        expect(c.isValidating('other'), isFalse);
        expect(c.isTouched('name'), isFalse);
        expect(c.errors('name'), isEmpty);
        expect(find.text('Enter a name'), findsNothing);
        check.complete(null);
        await t.pump();
      },
    );

    testWidgets(
      'a parent rebuild with equal form initial values keeps the edited text',
      (t) async {
        Future<void> show(String name) => t.pumpWidget(
          host(
            IslandForm(
              initialValues: {'name': name},
              children: [field('name')],
            ),
          ),
        );
        await show('Tom');
        await t.enterText(find.byType(EditableText), 'editing');
        await show('Tom');
        await t.pump();
        expect(shown(t), 'editing');
      },
    );

    testWidgets(
      'form initial values that change after mounting are shown and become the '
      'reset target',
      (t) async {
        late IslandFormController c;
        Future<void> show(String name) => t.pumpWidget(
          host(
            IslandForm(
              initialValues: {'name': name},
              children: [
                field('name'),
                Builder(
                  builder: (context) {
                    c = IslandForm.of(context);
                    return const SizedBox();
                  },
                ),
              ],
            ),
          ),
        );
        await show('Tom');
        await show('Tim');
        await t.pump();
        expect(shown(t), 'Tim');
        c.setValues({'name': 'editing'});
        c.reset();
        await t.pump();
        expect(shown(t), 'Tim');
      },
    );
  });

  group('Form validation', () {
    testWidgets(
      'a hidden field still blocks submission and a removed field does not',
      (t) async {
        final c = controllerWith({});
        final failed = <IslandFormValidation>[];
        var finished = 0;
        Future<void> show(String state) => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              onFinish: (_) => finished++,
              onFinishFailed: failed.add,
              children: [
                if (state != 'removed')
                  IslandFormField<String>(
                    name: 'address',
                    hidden: state == 'hidden',
                    validators: [
                      (v, _) => v == null ? 'Enter an address' : null,
                    ],
                    builder: (_, _) => const SizedBox(),
                  ),
              ],
            ),
          ),
        );
        await show('visible');
        await show('hidden');
        await c.submit();
        expect(finished, 0);
        expect(failed.single.errors, {
          'address': ['Enter an address'],
        });
        await show('removed');
        await c.submit();
        expect(finished, 1);
      },
    );

    testWidgets(
      'removing a field that sits before other fields keeps the form working',
      (t) async {
        final c = controllerWith({'a': 'A', 'b': 'B', 'c': 'C'});
        Future<void> show(List<String> names) => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [for (final name in names) field(name)],
            ),
          ),
        );
        await show(['a', 'b', 'c']);
        await show(['b', 'c']);
        expect(await buildError(t), isNull);
        expect(shown(t), 'B');
        expect(shown(t, 1), 'C');
      },
    );

    testWidgets(
      'a validator replaced during validation is not bypassed by the old result',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final check = Completer<String?>();
        var finished = 0;
        Future<void> show(IslandFormValidator<String> validator) =>
            t.pumpWidget(
              host(
                IslandForm(
                  controller: c,
                  onFinish: (_) => finished++,
                  children: [
                    field('name', validators: [validator]),
                  ],
                ),
              ),
            );
        await show((_, _) => check.future);
        final result = c.submit();
        await show((_, _) => 'Name not available');
        check.complete(null);
        // The replaced validator is checked once more before the result
        // counts, so its error shows without a second submission.
        expect((await result).errors, {
          'name': ['Name not available'],
        });
        await t.pump();
        expect(finished, 0);
        expect(c.isValidating('name'), isFalse);
        expect(c.errors('name'), ['Name not available']);
      },
    );

    testWidgets(
      'a callback replaced during validation does not interrupt it when the '
      'validators are the same objects',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final check = Completer<String?>();
        FutureOr<String?> validate(String? _, Map<String, Object?> _) =>
            check.future;
        var original = 0;
        final latest = <Map<String, Object?>>[];
        Future<void> show(ValueChanged<Map<String, Object?>> onFinish) =>
            t.pumpWidget(
              host(
                IslandForm(
                  controller: c,
                  onFinish: onFinish,
                  children: [
                    field('name', validators: [validate]),
                  ],
                ),
              ),
            );
        await show((_) => original++);
        unawaited(c.submit());
        await show(latest.add);
        check.complete(null);
        await t.pump();
        expect(original, 0);
        expect(latest, [
          {'name': 'Tom'},
        ]);
      },
    );

    testWidgets(
      'a parent rebuild during validation does not lose the submission when '
      'validators are written inline',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final check = Completer<String?>();
        final finished = <Map<String, Object?>>[];
        final failed = <IslandFormValidation>[];
        Future<void> show() => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              onFinish: finished.add,
              onFinishFailed: failed.add,
              children: [
                field('name', validators: [(_, _) => check.future]),
              ],
            ),
          ),
        );
        await show();
        unawaited(c.submit());
        await show();
        check.complete(null);
        await t.pump();
        await t.pump();
        expect(failed, isEmpty);
        expect(finished, [
          {'name': 'Tom'},
        ]);
      },
    );

    testWidgets(
      'an error stays visible when the parent rebuilds after a failed '
      'submission and validators are written inline',
      (t) async {
        final c = controllerWith({'name': ''});
        var failures = 0;
        await t.pumpWidget(
          host(
            StatefulBuilder(
              builder: (context, setState) => IslandForm(
                controller: c,
                onFinishFailed: (_) => setState(() => failures++),
                children: [
                  field(
                    'name',
                    validators: [
                      (v, _) => v == null || v.isEmpty ? 'Enter a name' : null,
                    ],
                  ),
                  Text('failures $failures'),
                ],
              ),
            ),
          ),
        );
        await c.submit();
        await t.pump();
        expect(find.text('failures 1'), findsOneWidget);
        expect(c.errors('name'), ['Enter a name']);
        expect(find.text('Enter a name'), findsOneWidget);
      },
    );

    testWidgets(
      'a new form that takes over the controller during validation gets no '
      'result from the old form',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final check = Completer<String?>();
        var original = 0, next = 0, failed = 0;
        await t.pumpWidget(
          host(
            IslandForm(
              key: const ValueKey('first'),
              controller: c,
              onFinish: (_) => original++,
              children: [
                field('name', validators: [(_, _) => check.future]),
              ],
            ),
          ),
        );
        unawaited(c.submit());
        expect(c.isValidating('name'), isTrue);
        await t.pumpWidget(
          host(
            IslandForm(
              key: const ValueKey('next'),
              controller: c,
              onFinish: (_) => next++,
              onFinishFailed: (_) => failed++,
              children: [
                field('name', validators: [(_, _) => 'Name does not match']),
              ],
            ),
          ),
        );
        expect(await buildError(t), isNull);
        check.complete(null);
        await t.pump();
        expect([original, next, failed], [0, 0, 0]);
        await c.submit();
        expect([original, next, failed], [0, 0, 1]);
      },
    );

    for (final entry in entries) {
      for (final change in ['added', 'made required']) {
        testWidgets(
          'a required field $change while $entry submission validates makes '
          'that result out of date',
          (t) async {
            final c = controllerWith({'name': 'Tom'});
            final check = Completer<String?>();
            FutureOr<String?> validate(String? _, Map<String, Object?> _) =>
                check.future;
            String? required(String? v, Map<String, Object?> _) =>
                v == null ? 'Enter an address' : null;
            var finished = 0;
            Future<void> show(bool after) => t.pumpWidget(
              host(
                IslandForm(
                  controller: c,
                  onFinish: (_) => finished++,
                  children: [
                    field('name', validators: [validate]),
                    if (after || change == 'made required')
                      field('address', validators: [if (after) required]),
                  ],
                ),
              ),
            );
            await show(false);
            await submitWith(t, entry, c);
            expect(c.isValidating('name'), isTrue);
            await show(true);
            check.complete(null);
            await t.pump();
            expect(finished, 0);
            expect(c.isValidating('name'), isFalse);
            expect(c.isValidating('address'), isFalse);
            await c.submit();
            expect(c.errors('address'), ['Enter an address']);
            expect(finished, 0);
          },
        );
      }

      testWidgets(
        'a value cleared while $entry submission validates is not submitted '
        'with the old result',
        (t) async {
          final c = controllerWith({'name': 'Tom'});
          final check = Completer<String?>();
          var finished = 0;
          await t.pumpWidget(
            host(
              IslandForm(
                controller: c,
                onFinish: (_) => finished++,
                children: [
                  field(
                    'name',
                    validators: [
                      (v, _) => v == null || v.isEmpty ? 'Enter a name' : null,
                      (v, _) => v == 'Tom' ? check.future : null,
                    ],
                  ),
                ],
              ),
            ),
          );
          await submitWith(t, entry, c);
          expect(c.isValidating('name'), isTrue);
          await t.enterText(find.byType(EditableText), '');
          check.complete(null);
          await t.pump();
          expect(finished, 0);
          expect(c.value<String>('name'), '');
          expect(c.isValidating('name'), isFalse);
          expect(c.errors('name'), ['Enter a name']);
        },
      );

      for (final action in ['unmounting', 'switching', 'switching back']) {
        testWidgets(
          '$action the form while $entry submission validates calls no submit '
          'callback',
          (t) async {
            final c = controllerWith({'name': 'Tom'});
            final other = controllerWith({'name': 'Ann'});
            final check = Completer<String?>();
            var calls = 0;
            Future<void> show(IslandFormController target) => t.pumpWidget(
              host(
                IslandForm(
                  controller: target,
                  onFinish: (_) => calls++,
                  onFinishFailed: (_) => calls++,
                  children: [
                    field('name', validators: [(_, _) => check.future]),
                  ],
                ),
              ),
            );
            await show(c);
            await submitWith(t, entry, c);
            expect(c.isValidating('name'), isTrue);
            if (action == 'unmounting') {
              await t.pumpWidget(const SizedBox());
            } else {
              await show(other);
              if (action == 'switching back') await show(c);
            }
            check.complete(null);
            await t.pump();
            expect(t.takeException(), isNull);
            expect(calls, 0);
          },
        );
      }
    }

    testWidgets(
      'a validator that throws reports an error on its own field and ends '
      'validation',
      (t) async {
        final c = controllerWith({});
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field('name'),
                field(
                  'address',
                  validators: [(_, _) => throw StateError('unavailable')],
                ),
              ],
            ),
          ),
        );
        final result = await c.validate();
        await t.pump();
        expect(result.outOfDate, isFalse);
        expect(result.errors.keys, ['address']);
        expect(c.errors('address'), hasLength(1));
        expect(c.isValidating('address'), isFalse);
      },
    );

    testWidgets(
      'a field removed and added again under the same name does not receive '
      'the old error',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final check = Completer<String?>();
        Future<void> show(List<Widget> children) =>
            t.pumpWidget(host(IslandForm(controller: c, children: children)));
        await show([
          field('name', validators: [(_, _) => check.future]),
        ]);
        final pending = c.validate();
        await show([]);
        expect(c.isValidating('name'), isFalse);
        await show([field('name')]);
        check.complete('Old error');
        expect((await pending).outOfDate, isTrue);
        await t.pump();
        expect(c.errors('name'), isEmpty);
        expect(find.text('Old error'), findsNothing);
      },
    );

    testWidgets(
      'a field replaced by a new one with the same name in one frame keeps the '
      'form working',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        Future<void> show(String key) => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [field('name', key: ValueKey(key))],
            ),
          ),
        );
        await show('one');
        await show('two');
        expect(await buildError(t), isNull);
        expect(shown(t), 'Tom');
      },
    );

    testWidgets(
      'an earlier validation of the same value that finishes first does not '
      'end the newer one',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final checks = [Completer<String?>(), Completer<String?>()];
        var call = 0;
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field('name', validators: [(_, _) => checks[call++].future]),
              ],
            ),
          ),
        );
        final stale = c.validate(), current = c.validate();
        checks[0].complete('Old error');
        expect((await stale).outOfDate, isTrue);
        expect(c.isValidating('name'), isTrue);
        expect(c.errors('name'), isEmpty);
        checks[1].complete(null);
        expect((await current).valid, isTrue);
        expect(c.isValidating('name'), isFalse);
      },
    );

    testWidgets(
      'an earlier validation that finishes late does not overwrite the error '
      'for the newer value',
      (t) async {
        final c = controllerWith({'name': 'Tom'});
        final check = Completer<String?>();
        await t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              children: [
                field(
                  'name',
                  validators: [
                    (v, _) => v == 'Tom' ? check.future : 'New error',
                  ],
                ),
              ],
            ),
          ),
        );
        final stale = c.validate();
        c.setValues({'name': 'Tim'});
        expect((await c.validate()).outOfDate, isFalse);
        check.complete(null);
        expect((await stale).outOfDate, isTrue);
        expect(c.errors('name'), ['New error']);
      },
    );

    for (final operation in ['reset', 'its value', 'an unregistered value']) {
      testWidgets(
        'an old validation error is ignored after changing $operation',
        (t) async {
          final c = controllerWith({'name': 'Tom'});
          final check = Completer<String?>();
          await t.pumpWidget(
            host(
              IslandForm(
                controller: c,
                children: [
                  field('name', validators: [(_, _) => check.future]),
                ],
              ),
            ),
          );
          final pending = c.validate();
          if (operation == 'reset') {
            c.reset();
          } else {
            c.setValues(
              operation == 'its value' ? {'name': 'Tim'} : {'extra': 'new'},
            );
          }
          check.complete('Old error');
          expect((await pending).outOfDate, isTrue);
          expect(c.errors('name'), isEmpty);
          expect(c.isValidating('name'), isFalse);
        },
      );
    }

    testWidgets('different fields can validate at the same time', (t) async {
      final c = controllerWith({'name': 'Tom'});
      final check = Completer<String?>();
      await t.pumpWidget(
        host(
          IslandForm(
            controller: c,
            children: [
              field('name', validators: [(_, _) => check.future]),
              field('other'),
            ],
          ),
        ),
      );
      final pending = c.validate(names: ['name']);
      expect((await c.validate(names: ['other'])).valid, isTrue);
      expect(c.isValidating('name'), isTrue);
      check.complete(null);
      expect((await pending).valid, isTrue);
    });

    testWidgets(
      'callbacks removed from the form are no longer called by the controller',
      (t) async {
        final c = controllerWith({});
        var calls = 0;
        String? required(String? v, Map<String, Object?> _) =>
            v == null ? 'Enter a name' : null;
        Future<void> show(bool callbacks) => t.pumpWidget(
          host(
            IslandForm(
              controller: c,
              onFinish: callbacks ? (_) => calls++ : null,
              onFinishFailed: callbacks ? (_) => calls++ : null,
              onValuesChanged: callbacks ? (_, _) => calls++ : null,
              children: [
                field('name', validators: [required]),
              ],
            ),
          ),
        );
        await show(true);
        await show(false);
        expect((await c.submit()).valid, isFalse);
        c.setValues({'name': 'Tom'}, userInitiated: true);
        expect((await c.submit()).valid, isTrue);
        expect(calls, 0);
      },
    );
  });
}
