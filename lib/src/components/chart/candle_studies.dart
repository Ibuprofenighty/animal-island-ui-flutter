part of 'chart.dart';

/// [value] with up to four significant digits, compact in the units of the
/// locale from 万 or K (reference `formatChartVolume`). Rounding first lets
/// 99 999 read 10万.
String _volumeText(double value, {required bool zh}) {
  final rounded = double.parse(value.toStringAsPrecision(4));
  final unit = (zh ? _zhUnits : _enUnits).lastWhere(
    (unit) => rounded >= unit.$1,
    orElse: () => (1, ''),
  );
  final scaled = rounded / unit.$1;
  final decimals = scaled == 0
      ? 0
      : (3 - _floorLog10(scaled)).clamp(0, 20).toInt();
  final text = scaled.toStringAsFixed(decimals);
  return '${decimals == 0 ? text : text.replaceFirst(RegExp(r'\.?0+$'), '')}'
      '${unit.$2}';
}

/// The volume plot under the candle prices (reference `CandleStudies.tsx`).
class _VolumePlot {
  _VolumePlot(List<_Point> points, double top, this.bottom)
    : priceBottom =
          bottom - ((bottom - top) * 0.27).roundToDouble().clamp(46.0, 96.0),
      max = points
          .map((p) => p.volume)
          .nonNulls
          .fold(null, (max, v) => math.max(max ?? 0, v));
  final double priceBottom, bottom;

  /// Largest visible volume; null when no candle has one.
  final double? max;
  double get _top => priceBottom + 22;

  Iterable<_Shape> axes(
    double left,
    double right,
    bool showAxes,
    IslandLocalizations strings,
  ) sync* {
    yield _TextShape(
      this.max == null ? strings.chartNoVolume : strings.chartVolume,
      Offset(left, _top - 6),
      role: _TextRole.axis,
      anchor: _Anchor.start,
    );
    if (!showAxes) return;
    yield _segment(
      Offset(left, bottom),
      Offset(right, bottom),
      _Ink.grid,
      dash: const [3, 6],
    );
    final max = this.max;
    if (max == null) return;
    if (max > 0) {
      yield _TextShape(
        _volumeText(max, zh: strings.locale.languageCode == 'zh'),
        Offset(left - 10, _top + 4),
        role: _TextRole.axis,
        anchor: _Anchor.end,
        whole: true,
      );
    }
    if (left >= 42) {
      yield _TextShape(
        '0',
        Offset(left - 10, bottom + 4),
        role: _TextRole.axis,
        anchor: _Anchor.end,
      );
    }
  }

  /// The bar of [volume] at [x]; none traded is a line on the baseline. The
  /// bar is opaque: at the reference 0.7 the default colours fall under 3:1.
  _Shape bar(double volume, double x, double breadth, _Tone tone) {
    final left = x - breadth / 2;
    if (volume == 0) {
      return _PathShape(
        Path()
          ..moveTo(left, bottom)
          ..lineTo(left + breadth, bottom),
        stroke: tone,
        strokeWidth: 1,
      );
    }
    final height = volume / max! * (bottom - _top);
    return _PathShape(
      Path()..addRect(Rect.fromLTWH(left, bottom - height, breadth, height)),
      fill: tone,
    );
  }
}

/// One line per run of consecutive averages; a run of one is a dot.
Iterable<_Shape> _movingAverage(
  List<_Point> points,
  Offset Function(_Point point) at,
) sync* {
  final runs = <List<_Point>>[];
  for (final p in points) {
    if (p.average == null) continue;
    if (runs.isEmpty || p.dataIndex != runs.last.last.dataIndex + 1) {
      runs.add([]);
    }
    runs.last.add(p);
  }
  const tone = _Tone.ink(_Ink.movingAverage);
  for (final run in runs) {
    final coords = [for (final p in run) at(p)];
    yield run.length == 1
        ? _PathShape(
            Path()
              ..addOval(Rect.fromCircle(center: coords.single, radius: 2.5)),
            fill: tone,
          )
        : _PathShape(
            _linePath(coords, false),
            stroke: tone,
            strokeWidth: 2,
            roundJoin: true,
          );
  }
}
