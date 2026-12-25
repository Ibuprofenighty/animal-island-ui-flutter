part of 'chart.dart';

/// How a shape comes in over the first drawing: [span] of the whole time,
/// starting [delay] in (reference `*-entry.module.less` and `entryStyle`).
sealed class _Entry {
  const _Entry() : delay = 0, span = 1;

  /// One of [count] shapes that follow one another.
  _Entry.staggered(int index, int count)
    : delay = 0.3 * index / math.max(1, count - 1),
      span = 0.7;
  final double delay, span;

  double at(double time) =>
      _ease.transform(((time - delay) / span).clamp(0.0, 1.0));
}

/// Scales about [origin] from [x] and [y] of the full size.
class _Grow extends _Entry {
  const _Grow(this.origin, {this.x = 1, this.y = 1});
  _Grow.staggered(
    this.origin,
    super.index,
    super.count, {
    this.x = 1,
    this.y = 1,
  }) : super.staggered();
  final Offset origin;
  final double x, y;
}

/// Takes the fill colour from the opaque light border tone.
class _Tint extends _Entry {
  _Tint.staggered(super.index, super.count) : super.staggered();
}

/// What uncovers the series and marks of a whole scene.
enum _Reveal {
  none,

  /// From the left edge (reference `entry-wipe`).
  wipe,

  /// Clockwise from twelve o'clock (reference `chart-sector-mask`).
  sweep,
}

/// The moving part of a gauge or arc mark. Positions are shares of the scale;
/// [shapesAt] draws the mark at any of them.
class _Indicator {
  const _Indicator({
    required this.start,
    required this.fraction,
    required this.shapesAt,
  });

  /// Where the first drawing sets out, and the reading.
  final double start, fraction;
  final List<_Shape> Function(double fraction) shapesAt;
}

/// Motion state read while painting.
abstract interface class _Motion {
  /// Elapsed share of the first drawing; 1 once it is over. A plot whose
  /// needle or arcs move to a new reading has no shape that reads it.
  double get entry;

  /// The mark's shapes with its needle and arc where they are now.
  List<_Shape> shapesOf(_Mark mark);
}

/// Owns the clock of one mounted plot: the first drawing when the plot is
/// first visible (reference `ChartCanvas`), then the needle and arc
/// transitions of new readings. Painting listens to the clock; nothing is
/// rebuilt per frame, and the clock runs only while something moves in sight.
class _PlotMotion extends StatefulWidget {
  const _PlotMotion({
    super.key,
    required this.ready,
    required this.entryDuration,
    required this.updateDuration,
    required this.marks,
    required this.builder,
  });

  /// There is data to draw.
  final bool ready;
  final Duration entryDuration, updateDuration;
  final List<_Mark> marks;
  final Widget Function(_Motion motion, Listenable clock) builder;

  @override
  State<_PlotMotion> createState() => _PlotMotionState();
}

class _PlotMotionState extends State<_PlotMotion>
    with SingleTickerProviderStateMixin, ViewportPresence
    implements _Motion {
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status.isCompleted) _settle();
    });

  /// The first drawing is running or still to come.
  bool _entering = true;

  /// Indicator positions by mark key: before and after the last new reading.
  var _from = <String, double>{};
  var _to = <String, double>{};

  Map<String, double> _targets() => {
    for (final mark in widget.marks) mark.key: ?mark.indicator?.fraction,
  };

  @override
  double get entry => _clock.value;

  double _position(String key, double start) {
    final to = _to[key]!;
    final from = _entering ? start : _from[key] ?? to;
    return from + (to - from) * _ease.transform(_clock.value);
  }

  @override
  List<_Shape> shapesOf(_Mark mark) => switch (mark.indicator) {
    final indicator? => indicator.shapesAt(
      _position(mark.key, indicator.start),
    ),
    null => mark.shapes,
  };

  @override
  void initState() {
    super.initState();
    // Before any update: a chart that is rebuilt before its first paint
    // still knows the readings it started with.
    _to = _targets();
    _enter();
  }

  @override
  void didUpdateWidget(_PlotMotion old) {
    super.didUpdateWidget(old);
    _retarget({
      for (final mark in old.marks)
        if (mark.indicator case final indicator?)
          mark.key: _position(mark.key, indicator.start),
    });
    if (_entering) {
      _enter();
    } else if (widget.updateDuration == Duration.zero && _clock.value < 1) {
      _settle();
    }
  }

  void _retarget(Map<String, double> shown) {
    final targets = _targets();
    if (mapEquals(targets, _to)) return;
    _to = targets;
    // A drawing still to come simply goes to the new reading.
    if (_entering && !_clock.isAnimating) return;
    // A reading that only joins or leaves has nothing to travel.
    if (!targets.entries.any((to) => (shown[to.key] ?? to.value) != to.value)) {
      return;
    }
    _entering = false;
    _from = shown;
    _clock
      ..duration = widget.updateDuration
      ..value = 0;
    _runWhenShown();
  }

  void _enter() {
    if (!widget.ready) {
      watchViewport(false);
    } else if (widget.entryDuration == Duration.zero) {
      _settle();
    } else {
      _clock.duration = widget.entryDuration;
      _runWhenShown();
    }
  }

  /// Holds the clock until the coming frame has been laid out and measured.
  void _runWhenShown() {
    watchViewport(true);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) viewportPresenceChanged();
    });
  }

  @override
  void viewportPresenceChanged() {
    if (inViewport) {
      if (!_clock.isAnimating) _clock.forward();
    } else if (!_entering || _clock.isAnimating) {
      _settle();
    }
  }

  void _settle() {
    _entering = false;
    _clock.value = 1;
    watchViewport(false);
  }

  void _finishEntry() {
    if (_entering && widget.ready) _settle();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onFocusChange: (focused) {
      if (focused) _finishEntry();
    },
    child: Listener(
      onPointerDown: (_) => _finishEntry(),
      child: widget.builder(this, _clock),
    ),
  );
}
