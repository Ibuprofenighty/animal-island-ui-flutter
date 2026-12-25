import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Single-line hint keeps its field height with narrow opaque adornments',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 210,
                child: IslandTextField(
                  label: 'Phone',
                  showLabel: false,
                  hint: 'Please enter your phone number',
                  prefix: Icon(Icons.phone, size: 20),
                  suffix: Icon(Icons.keyboard_return, size: 20),
                ),
              ),
            ),
          ),
        ),
      );
      expect(t.getSize(find.byType(TextField)).height, 40);
      await t.enterText(
        find.byType(TextField),
        'A long single-line phone value',
      );
      await t.pump();
      expect(t.getSize(find.byType(TextField)).height, 40);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('A hint after a prefix starts where the reference puts it', (
    t,
  ) async {
    // Reference: 18px wrapper padding, a 20px icon, its 6px margin and the
    // input's 2px UA padding: 46px, measured 336 + 28 in a wrapper at 318.
    for (final m3 in [true, false]) {
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: m3),
          home: const Scaffold(
            body: SizedBox(
              width: 360,
              child: IslandTextField(
                label: 'Phone',
                showLabel: false,
                hint: 'Please enter your phone number',
                prefix: SizedBox.square(dimension: 20),
              ),
            ),
          ),
        ),
      );
      final field = t.getTopLeft(find.byType(TextField)).dx;
      expect(
        t.getTopLeft(find.text('Please enter your phone number')).dx - field,
        46,
        reason: 'Material 3: $m3',
      );
    }
  });
  testWidgets('Multiline hint retains explicitly requested lines', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 160,
            child: IslandTextField(
              label: 'Notes',
              showLabel: false,
              maxLines: 3,
              hint: 'First line of notes\nSecond line\nThird line',
            ),
          ),
        ),
      ),
    );
    expect(t.getSize(find.byType(TextField)).height, greaterThan(60));
    expect(t.takeException(), isNull);
  });
}
