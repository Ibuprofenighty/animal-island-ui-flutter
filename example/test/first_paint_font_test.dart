import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Code points of the font's Unicode BMP `cmap` subtable (format 4) plus its
/// full-repertoire subtable (format 12), when present.
Set<int> codePoints(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final tables = data.getUint16(4);
  var cmap = -1;
  for (var i = 0; i < tables; i++) {
    final record = 12 + i * 16;
    if (String.fromCharCodes(bytes.sublist(record, record + 4)) == 'cmap') {
      cmap = data.getUint32(record + 8);
    }
  }
  expect(cmap, isNonNegative, reason: 'font has no cmap table');
  final found = <int>{};
  final subtables = data.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final table = cmap + data.getUint32(cmap + 4 + i * 8 + 4);
    final format = data.getUint16(table);
    if (format == 4) {
      final segments = data.getUint16(table + 6) ~/ 2;
      final ends = table + 14, starts = ends + segments * 2 + 2;
      for (var s = 0; s < segments; s++) {
        final end = data.getUint16(ends + s * 2);
        final start = data.getUint16(starts + s * 2);
        if (start == 0xFFFF) continue;
        for (var c = start; c <= end; c++) {
          found.add(c);
        }
      }
    } else if (format == 12) {
      final groups = data.getUint32(table + 12);
      for (var g = 0; g < groups; g++) {
        final start = data.getUint32(table + 16 + g * 12);
        final end = data.getUint32(table + 20 + g * 12);
        for (var c = start; c <= end; c++) {
          found.add(c);
        }
      }
    }
  }
  return found;
}

void main() {
  // The first frame draws CJK text from a layer cut down to the Gallery's own
  // characters. New copy needs a rebuilt layer: python tool/subset_font.py
  test('the first-paint CJK font covers every CJK character in the Gallery '
      'and library sources', () {
    final used = <int>{};
    for (final folder in ['lib', '../lib']) {
      for (final file in Directory(folder).listSync(recursive: true)) {
        if (file is File && file.path.endsWith('.dart')) {
          used.addAll(file.readAsStringSync().runes.where((c) => c > 0x2E7F));
        }
      }
    }
    expect(used, isNotEmpty);
    for (final weight in [400, 500, 900]) {
      final font = File('assets/fonts/IslandGallerySans-$weight.ttf');
      final missing = used.difference(codePoints(font.readAsBytesSync()));
      expect(
        missing.map(String.fromCharCode).join(),
        isEmpty,
        reason: 'missing from ${font.path}; run python tool/subset_font.py',
      );
    }
  });
}
