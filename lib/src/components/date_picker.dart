import 'dart:async';

import '../foundation/localizations.dart';
import '../foundation/recipes/picker.dart';
import '../foundation/theme.dart';
import '../internal/focus_outline.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../foundation/size.dart';
import '../foundation/field_status.dart';
import '../foundation/time_value.dart';
import '../internal/action_surface.dart';
import '../internal/anchored_panel.dart';
import '../internal/picker_trigger.dart';
import '../internal/picker_panel.dart';

enum IslandDatePickerMode { date, month }

enum _CalendarView { date, month, year }

/// Calendar dates are normalized to local midnight. Values are committed only
/// by confirmation or clear; open is independently controlled when non-null.
class IslandDatePicker extends StatefulWidget {
  const IslandDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.mode = IslandDatePickerMode.date,
    this.placeholder,
    this.label,
    this.disabled = false,
    this.allowClear = false,
    this.size = IslandSize.middle,
    this.status = IslandFieldStatus.normal,
    this.format,
    this.disabledDate,
    this.open,
    this.onOpenChanged,
    this.showToday = true,
    this.focusNode,
    this.now,
  }) : _range = false,
       controlled = true,
       initialValue = null,
       _rangeValue = null,
       _initialRange = null,
       _onRangeChanged = null;
  const IslandDatePicker.uncontrolled({
    super.key,
    this.initialValue,
    this.onChanged,
    this.mode = IslandDatePickerMode.date,
    this.placeholder,
    this.label,
    this.disabled = false,
    this.allowClear = false,
    this.size = IslandSize.middle,
    this.status = IslandFieldStatus.normal,
    this.format,
    this.disabledDate,
    this.open,
    this.onOpenChanged,
    this.showToday = true,
    this.focusNode,
    this.now,
  }) : _range = false,
       controlled = false,
       value = null,
       _rangeValue = null,
       _initialRange = null,
       _onRangeChanged = null;
  const IslandDatePicker.range({
    super.key,
    required DateTimeRange? value,
    required ValueChanged<DateTimeRange?>? onChanged,
    this.placeholder,
    this.label,
    this.disabled = false,
    this.allowClear = false,
    this.size = IslandSize.middle,
    this.status = IslandFieldStatus.normal,
    this.format,
    this.disabledDate,
    this.open,
    this.onOpenChanged,
    this.showToday = true,
    this.focusNode,
    this.now,
  }) : _range = true,
       controlled = true,
       value = null,
       initialValue = null,
       onChanged = null,
       mode = IslandDatePickerMode.date,
       _rangeValue = value,
       _initialRange = null,
       _onRangeChanged = onChanged;
  const IslandDatePicker.rangeUncontrolled({
    super.key,
    DateTimeRange? initialValue,
    ValueChanged<DateTimeRange?>? onChanged,
    this.placeholder,
    this.label,
    this.disabled = false,
    this.allowClear = false,
    this.size = IslandSize.middle,
    this.status = IslandFieldStatus.normal,
    this.format,
    this.disabledDate,
    this.open,
    this.onOpenChanged,
    this.showToday = true,
    this.focusNode,
    this.now,
  }) : _range = true,
       controlled = false,
       value = null,
       initialValue = null,
       onChanged = null,
       mode = IslandDatePickerMode.date,
       _rangeValue = null,
       _initialRange = initialValue,
       _onRangeChanged = onChanged;
  final DateTime? value, initialValue;
  final ValueChanged<DateTime?>? onChanged;
  final DateTimeRange? _rangeValue, _initialRange;
  final ValueChanged<DateTimeRange?>? _onRangeChanged;
  final bool _range, controlled, disabled, allowClear, showToday;
  final IslandDatePickerMode mode;

  /// Placeholder and accessible name; null uses
  /// [IslandLocalizations.datePlaceholder] and [IslandLocalizations.dateLabel].
  final String? placeholder, label;

  /// Trigger text pattern in core date tokens (`YYYY`, `MM`, `DD`, `M`, `D`,
  /// `ddd`, `HH`, `mm`, …, English names); `[text]` renders literally. Null
  /// uses `YYYY-MM` in [IslandDatePickerMode.month] and `YYYY-MM-DD`
  /// otherwise; an explicit pattern, `YYYY-MM-DD` included, applies in every
  /// mode (reference default only when `format` is omitted).
  final String? format;
  final IslandSize size;
  final IslandFieldStatus status;
  final bool Function(DateTime)? disabledDate;
  final bool? open;
  final ValueChanged<bool>? onOpenChanged;
  final FocusNode? focusNode;
  final DateTime Function()? now;
  @override
  State<IslandDatePicker> createState() => _IslandDatePickerState();
}

class _IslandDatePickerState extends State<IslandDatePicker> {
  IslandLocalizations get strings => IslandLocalizations.of(context);
  String get placeholder => widget.placeholder ?? strings.datePlaceholder;
  late DateTime? inner = widget.initialValue;
  late DateTimeRange? innerRange = widget._initialRange;
  DateTime? pending, start, end, hover;
  late DateTime view, focused;
  _CalendarView mode = _CalendarView.date;
  bool innerOpen = false;
  final ownedFocus = FocusNode();
  FocusNode get focus => widget.focusNode ?? ownedFocus;
  DateTime? get current => widget.controlled ? widget.value : inner;
  DateTimeRange? get range =>
      widget.controlled ? widget._rangeValue : innerRange;
  bool get open => !widget.disabled && (widget.open ?? innerOpen);
  DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime get today => day((widget.now ?? DateTime.now)());
  bool same(DateTime? a, DateTime? b) =>
      a != null && b != null && DateUtils.isSameDay(a, b);
  bool blocked(DateTime d) => widget.disabledDate?.call(day(d)) ?? false;

  /// Whether [d] cannot be chosen: its day, or for a month picker every day
  /// of its month, so a month with a disabled first day stays available.
  bool unavailable(DateTime d) {
    if (widget._range || widget.mode != IslandDatePickerMode.month)
      return blocked(d);
    if (widget.disabledDate == null) return false;
    for (var i = DateUtils.getDaysInMonth(d.year, d.month); i > 0; i--)
      if (!blocked(DateTime(d.year, d.month, i))) return false;
    return true;
  }

  Timer? midnight;

  /// Keeps the today marker and the Today action current while the panel is
  /// open across midnight.
  void watchMidnight() {
    midnight?.cancel();
    midnight = null;
    if (!open) return;
    final now = (widget.now ?? DateTime.now)();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        if (!mounted) return;
        setState(() {});
        watchMidnight();
      },
    );
  }

  String format(DateTime d) {
    final template =
        widget.format ??
        (widget.mode == IslandDatePickerMode.month ? 'YYYY-MM' : 'YYYY-MM-DD');
    return formatDateTokens(day(d), template);
  }

  @override
  void initState() {
    super.initState();
    prepare();
    watchMidnight();
  }

  void prepare() {
    focused = day((widget._range ? range?.start : current) ?? today);
    view = DateTime(focused.year, focused.month);
    mode = widget.mode == IslandDatePickerMode.month
        ? _CalendarView.month
        : _CalendarView.date;
    pending = start = end = hover = null;
  }

  @override
  void didUpdateWidget(IslandDatePicker old) {
    super.didUpdateWidget(old);
    final wasOpen = !old.disabled && (old.open ?? innerOpen);
    if (open &&
        (!wasOpen || old.mode != widget.mode || old._range != widget._range))
      prepare();
    if (open != wasOpen) watchMidnight();
  }

  void request(bool next, {bool restore = false}) {
    if (widget.disabled || open == next) return;
    if (widget.open == null)
      setState(() {
        innerOpen = next;
        if (next) prepare();
        watchMidnight();
      });
    widget.onOpenChanged?.call(next);
    if (mounted && restore) focus.requestFocus();
  }

  void commit({bool clear = false}) {
    if (widget.disabled) return;
    if (widget._range) {
      if (!clear &&
          (start == null || end == null || blocked(start!) || blocked(end!)))
        return;
      final next = clear ? null : DateTimeRange(start: start!, end: end!);
      if (!widget.controlled) setState(() => innerRange = next);
      widget._onRangeChanged?.call(next);
    } else {
      if (!clear && (pending == null || unavailable(pending!))) return;
      final next = clear
          ? null
          : widget.mode == IslandDatePickerMode.month
          ? DateTime(pending!.year, pending!.month)
          : day(pending!);
      if (!widget.controlled) setState(() => inner = next);
      widget.onChanged?.call(next);
    }
  }

  void confirm() {
    commit();
    if (mounted) request(false, restore: true);
  }

  void select(DateTime d) {
    d = day(d);
    if (unavailable(d)) return;
    setState(() {
      focused = d;
      if (!widget._range) {
        pending = d;
      } else if (start == null || d.isBefore(start!)) {
        start = d;
      } else {
        end = d;
      }
    });
    focus.requestFocus();
  }

  void chooseMonth(int month) {
    final d = DateTime(view.year, month);
    if (widget.mode == IslandDatePickerMode.month) {
      select(d);
      return;
    }
    setState(() {
      view = focused = d;
      mode = _CalendarView.date;
    });
    focus.requestFocus();
  }

  void shift(int years, int months) => setState(() {
    view = DateTime(view.year + years, view.month + months);
  });
  void keyboardSelect() {
    switch (mode) {
      case _CalendarView.date:
        select(focused);
      case _CalendarView.month:
        chooseMonth(view.month);
      case _CalendarView.year:
        setState(() => mode = _CalendarView.month);
    }
  }

  KeyEventResult key(KeyEvent e) {
    if (e is! KeyDownEvent || widget.disabled) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape && open) {
      request(false, restore: true);
      return KeyEventResult.handled;
    }
    if (!focus.hasPrimaryFocus) return KeyEventResult.ignored;
    final delta = {
      LogicalKeyboardKey.arrowLeft: -1,
      LogicalKeyboardKey.arrowRight: 1,
      LogicalKeyboardKey.arrowUp: -7,
      LogicalKeyboardKey.arrowDown: 7,
    }[k];
    if (!open && delta != null) {
      request(true);
      return KeyEventResult.handled;
    }
    if (!open) return KeyEventResult.ignored;
    if (delta != null) {
      setState(() {
        focused = switch (mode) {
          _CalendarView.date => DateTime(
            focused.year,
            focused.month,
            focused.day + delta,
          ),
          _CalendarView.month => DateTime(view.year, view.month + delta),
          _CalendarView.year => DateTime(view.year + delta, view.month),
        };
        view = DateTime(focused.year, focused.month);
      });
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.pageUp || k == LogicalKeyboardKey.pageDown) {
      final n = k == LogicalKeyboardKey.pageUp ? -1 : 1;
      shift(
        mode == _CalendarView.date
            ? 0
            : n * (mode == _CalendarView.year ? 10 : 1),
        mode == _CalendarView.date ? n : 0,
      );
      focused = DateTime(
        view.year,
        view.month,
        focused.day.clamp(1, DateUtils.getDaysInMonth(view.year, view.month)),
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    midnight?.cancel();
    ownedFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = (open ? pending : null) ?? current;
    final first = open && start != null ? start : range?.start;
    final last = open && start != null ? end : range?.end;
    return PickerFocusBoundary(
      onKeyEvent: (_, event) => key(event),
      onFocusExit: () => request(false),
      child: AnchoredPanel(
        open: open,
        transitionDuration: const Duration(milliseconds: 200),
        onDismiss: () => request(false),
        width: widget._range ? 600 : 280,
        estimatedHeight: 360,
        anchor: PickerTrigger(
          text: shown == null ? placeholder : format(shown),
          valueContent: widget._range
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Reference `.value { flex: 1 }`: both endpoints share
                    // the free width equally. In a field too narrow for
                    // them the reference overflows its parent; here a date
                    // shrinks to fit, so that its day stays readable.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          first == null ? placeholder : format(first),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: PickerColors.rangeDivider,
                    ),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          last == null ? placeholder : format(last),
                          maxLines: 1,
                          softWrap: false,
                          style: last == null
                              ? TextStyle(
                                  color: widget.disabled
                                      ? PickerColors.disabledText
                                      : IslandTokens.light.muted,
                                  fontWeight: FontWeight.w400,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                )
              : null,
          label: widget.label ?? strings.dateLabel,
          hasValue: widget._range ? first != null : shown != null,
          open: open,
          disabled: widget.disabled,
          size: widget.size,
          status: widget.status,
          icon: const CustomPaint(size: Size(14, 14), painter: _CalendarIcon()),
          focusNode: focus,
          onActivate: () => request(!open),
          onKeyboardActivate: () => open ? keyboardSelect() : request(true),
          clearLabel: strings.clearDate,
          onClear: widget.allowClear
              ? (() {
                  commit(clear: true);
                  if (mounted) focus.requestFocus();
                })
              : null,
        ),
        panel: SingleChildScrollView(
          child: Semantics(
            label: widget._range ? strings.dateRangeLabel : strings.dateLabel,
            child: PickerPanel(
              borderWidth: 1.5,
              // Reference: the footer belongs to the day view (and to the
              // month view of a month picker); the month and year views
              // reached from the header have none.
              footer:
                  !widget._range &&
                      mode != _CalendarView.date &&
                      !(widget.mode == IslandDatePickerMode.month &&
                          mode == _CalendarView.month)
                  ? null
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (widget.showToday && !widget._range) ...[
                          PickerFooterAction(
                            strings.today,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            fontSize: 13,
                            onPressed: unavailable(today)
                                ? null
                                : () {
                                    final d = today;
                                    setState(() {
                                      view = DateTime(d.year, d.month);
                                      focused = d;
                                      mode =
                                          widget.mode ==
                                              IslandDatePickerMode.month
                                          ? _CalendarView.month
                                          : _CalendarView.date;
                                      if (!unavailable(d)) pending = d;
                                    });
                                    focus.requestFocus();
                                  },
                          ),
                          const SizedBox(width: 8),
                        ],
                        PickerFooterAction(
                          strings.ok,
                          primary: true,
                          primaryHoverColor: PickerColors.confirmHover,
                          onPressed: confirm,
                        ),
                      ],
                    ),
              child: widget._range
                  ? LayoutBuilder(
                      builder: (context, c) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: 568,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: calendar(view, index: 0)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: calendar(
                                  DateTime(view.year, view.month + 1),
                                  index: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: 249, child: calendar(view)),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget calendar(DateTime date, {int? index}) {
    final range = widget._range;
    final decade = (view.year ~/ 10) * 10;
    Widget nav(bool forward, bool year) => ActionSurface(
      label: year
          ? (forward ? strings.nextYear : strings.previousYear)
          : (forward ? strings.nextMonth : strings.previousMonth),
      onActivate: () {
        shift(
          year ? (forward ? 1 : -1) * (mode == _CalendarView.year ? 10 : 1) : 0,
          year
              ? 0
              : forward
              ? 1
              : -1,
        );
        focus.requestFocus();
      },
      builder: (_, states) => Container(
        foregroundDecoration: FocusOutline(
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          states.contains(WidgetState.focused)
              ? IslandTokens.light.focus
              : Colors.transparent,
          width: 2,
          offset: -2,
        ),
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: states.contains(WidgetState.hovered)
              ? PickerColors.navHoverFill
              : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: CustomPaint(
          size: Size.square(year ? 16 : 12),
          painter: _CalendarChevron(forward),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!range || index == 0) ...[
                    nav(false, true),
                    if (mode == _CalendarView.date) ...[
                      const SizedBox(width: 2),
                      nav(false, false),
                    ],
                  ],
                ],
              ),
              // The title gives way to the arrows when large text leaves
              // it too little room.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: range || mode == _CalendarView.year
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            range
                                ? strings.monthTitleShort(date.year, date.month)
                                : strings.decadeTitle(decade),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: PickerColors.text,
                            ),
                          ),
                        )
                      : ActionSurface(
                          onActivate: () =>
                              setState(() => mode = _CalendarView.year),
                          builder: (_, states) => Container(
                            foregroundDecoration: FocusOutline(
                              const RoundedRectangleBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(8),
                                ),
                              ),
                              states.contains(WidgetState.focused)
                                  ? IslandTokens.light.focus
                                  : Colors.transparent,
                              width: 2,
                              offset: -2,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: states.contains(WidgetState.hovered)
                                  ? PickerColors.headingHoverFill
                                  : null,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              mode == _CalendarView.date
                                  ? strings.monthTitleShort(
                                      date.year,
                                      date.month,
                                    )
                                  : strings.yearTitle(date.year),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: states.contains(WidgetState.hovered)
                                    ? IslandTokens.light.link
                                    : PickerColors.text,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!range || index == 1) ...[
                    if (mode == _CalendarView.date) ...[
                      nav(true, false),
                      const SizedBox(width: 2),
                    ],
                    nav(true, true),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (mode == _CalendarView.date || range)
          dayGrid(date)
        else
          Column(
            children: [
              for (var row = 0; row < 4; row++)
                Padding(
                  padding: EdgeInsets.only(bottom: row == 3 ? 0 : 4),
                  child: Row(
                    children: [
                      for (var col = 0; col < 3; col++) ...[
                        if (col > 0) const SizedBox(width: 4),
                        Expanded(child: periodCell(row * 3 + col, decade)),
                      ],
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget periodCell(int index, int decade) {
    final year = mode == _CalendarView.year;
    final number = year ? decade + index - 1 : index + 1;
    final selected = year
        ? current?.year == number
        : (pending ?? current)?.year == view.year &&
              (pending ?? current)?.month == number;
    return cell(
      label: year ? strings.yearTitle(number) : strings.monthLabel(number),
      // Reference MONTHS: the cell reads 一月…十二月 and is named `N月`.
      text: year ? '${number}' : strings.monthName(number),
      selected: selected,
      round: false,
      onPressed:
          !year &&
              widget.mode == IslandDatePickerMode.month &&
              unavailable(DateTime(view.year, number))
          ? null
          : () {
              if (year) {
                setState(() {
                  view = focused = DateTime(number, view.month);
                  mode = _CalendarView.month;
                });
                focus.requestFocus();
              } else
                chooseMonth(number);
            },
    );
  }

  Widget dayGrid(DateTime date) {
    final first = DateTime(date.year, date.month);
    final base = DateTime(date.year, date.month, 1 - first.weekday % 7);
    final r = range;
    DateTime? a = start ?? r?.start,
        b = end ?? (start == null ? r?.end : hover ?? start);
    if (a != null && b != null && b.isBefore(a)) {
      final swap = a;
      a = b;
      b = swap;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              for (final name in strings.weekdaysMin)
                Expanded(
                  child: SizedBox(
                    height: 24,
                    child: Center(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: IslandTokens.light.muted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var row = 0; row < 6; row++)
          Padding(
            padding: EdgeInsets.only(bottom: row == 5 ? 0 : 2),
            child: Row(
              children: [
                for (var col = 0; col < 7; col++) ...[
                  if (col > 0) const SizedBox(width: 2),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final d = DateTime(
                          base.year,
                          base.month,
                          base.day + row * 7 + col,
                        );
                        final selected = widget._range
                            ? a != null &&
                                  b != null &&
                                  !d.isBefore(a) &&
                                  !d.isAfter(b)
                            : same(d, pending ?? current);
                        return Center(
                          child: MouseRegion(
                            onEnter: (_) {
                              if (widget._range && start != null && end == null)
                                setState(() => hover = d);
                            },
                            onExit: (_) {
                              if (hover != null) setState(() => hover = null);
                            },
                            child: cell(
                              label: strings.fullDate(d.year, d.month, d.day),
                              text: '${d.day}',
                              selected: selected,
                              edge: widget._range && (same(d, a) || same(d, b)),
                              isToday: same(d, today),
                              outside: d.month != date.month,
                              onPressed: blocked(d) ? null : () => select(d),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget cell({
    required String label,
    required String text,
    required bool selected,
    required VoidCallback? onPressed,
    bool round = true,
    bool edge = false,
    bool isToday = false,
    bool outside = false,
  }) => ActionSurface(
    label: label,
    selected: selected,
    onActivate: onPressed,
    builder: (_, states) {
      final hover = states.contains(WidgetState.hovered);
      final disabled = onPressed == null;
      final range = widget._range && round;
      final color = disabled
          ? PickerColors.dayDisabled
          : selected
          ? (range ? IslandTokens.light.onSun : IslandTokens.light.onLeaf)
          : hover && range
          ? PickerColors.text
          : hover || isToday
          ? IslandTokens.light.link
          : outside
          ? IslandTokens.light.muted
          : PickerColors.text;
      return Container(
        width: round ? 32 : null,
        foregroundDecoration: FocusOutline(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(round ? 16 : 12),
          ),
          states.contains(WidgetState.focused)
              ? IslandTokens.light.focus
              : Colors.transparent,
          width: 2,
          offset: 0,
        ),
        height: round ? 32 : 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(round ? 16 : 12),
          color: disabled
              ? null
              : selected
              ? (range
                    ? (hover
                          ? PickerColors.rangeSelectedHover
                          : PickerColors.rangeSelected)
                    : (hover
                          ? PickerColors.daySelectedHover
                          : PickerColors.daySelected))
              : hover
              ? (range ? PickerColors.rangeHover : PickerColors.dayHover)
              : null,
          // Reference `.dayCellRangeStart/End` 1px white contour: decorative;
          // the contiguous amber run already locates its endpoints.
          border: edge && !disabled
              ? Border.all(color: PickerColors.rangeEndpointRing)
              : isToday
              ? Border.all(color: IslandTokens.light.link, width: 1.5)
              : null,
        ),
        child: ExcludeSemantics(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: color,
              fontWeight: selected || isToday
                  ? FontWeight.w700
                  : outside
                  ? FontWeight.w400
                  : FontWeight.w500,
            ),
          ),
        ),
      );
    },
  );
}

class _CalendarChevron extends CustomPainter {
  const _CalendarChevron(this.forward);
  final bool forward;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 12, size.height / 12);
    final path = Path()
      ..moveTo(forward ? 4.5 : 7.5, 2.5)
      ..lineTo(forward ? 8 : 4, 6)
      ..lineTo(forward ? 4.5 : 7.5, 9.5);
    canvas.drawPath(
      path,
      Paint()
        ..color = IslandTokens.light.muted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CalendarChevron old) => forward != old.forward;
}

class _CalendarIcon extends CustomPainter {
  const _CalendarIcon();
  @override
  void paint(Canvas canvas, Size size) {
    // Reference 14-unit SVG: rect 1.5,2.5 11x10 rx2; header y5.5; ticks
    // x4.7/x9.3 from y1 to y3.4 (round caps); stroke 1.4.
    canvas.scale(size.width / 14, size.height / 14);
    final paint = Paint()
      ..color = IslandTokens.light.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1.5, 2.5, 11, 10),
        const Radius.circular(2),
      ),
      paint,
    );
    canvas.drawLine(const Offset(1.5, 5.5), const Offset(12.5, 5.5), paint);
    paint.strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(4.7, 1)
        ..lineTo(4.7, 3.4)
        ..moveTo(9.3, 1)
        ..lineTo(9.3, 3.4),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CalendarIcon old) => false;
}
