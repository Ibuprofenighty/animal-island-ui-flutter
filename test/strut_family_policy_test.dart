import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A `StrutStyle` without a font family is measured with the engine's default
/// font, and the web renderers do not agree on that font: the same line then
/// sits a pixel apart under CanvasKit and under skwasm. Every strut in lib/
/// and example/lib therefore names its family, or is derived from a text
/// style with `StrutStyle.fromTextStyle`.
void main() {
  test('every StrutStyle names its font family', () {
    final offenders = <String>[];
    for (final root in ['lib', 'example/lib']) {
      final files = Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in files) {
        final source = file.readAsStringSync().replaceAll(
          RegExp(r'//[^\n]*'),
          '',
        );
        for (final match in RegExp(
          r'(?<![\w.])StrutStyle\s*\(',
        ).allMatches(source)) {
          var depth = 1, end = match.end;
          while (end < source.length && depth > 0) {
            final c = source[end++];
            if (c == '(') depth++;
            if (c == ')') depth--;
          }
          final call = source.substring(match.start, end);
          if (!call.contains('fontFamily:')) {
            final line = '\n'.allMatches(source.substring(0, match.start));
            offenders.add(
              '${file.path.replaceAll(r'\', '/')}:${line.length + 1}',
            );
          }
        }
      }
    }
    expect(offenders, isEmpty, reason: 'StrutStyle without fontFamily');
  });
}
