part of 'chart.dart';

/// The tool switches above a candle plot (reference `CandleToolbar.tsx`).
class _CandleToolbar extends StatelessWidget {
  const _CandleToolbar({
    required this.features,
    required this.colors,
    required this.onChanged,
    required this.drawing,
  });
  final Set<IslandChartCandleFeature> features;
  final ChartColors colors;
  final ValueChanged<Set<IslandChartCandleFeature>> onChanged;

  /// Trend line actions, while that tool is on.
  final Widget? drawing;

  /// Pill shape of every button here.
  static ButtonStyle _pill({
    WidgetStateProperty<BorderSide?>? side,
    Color? fill,
    Color? ink,
  }) => ButtonStyle(
    shape: const WidgetStatePropertyAll(StadiumBorder()),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    side: side,
    backgroundColor: fill == null ? null : WidgetStatePropertyAll(fill),
    foregroundColor: ink == null ? null : WidgetStatePropertyAll(ink),
  );

  @override
  Widget build(BuildContext context) {
    final strings = IslandLocalizations.of(context);
    final tokens = IslandTheme.of(context);
    final advanced = features.length == IslandChartCandleFeature.values.length;
    void setAll(bool on) =>
        onChanged({if (on) ...IslandChartCandleFeature.values});
    final rule = BorderSide(color: colors.border);
    Widget toggle(IslandChartCandleFeature feature) {
      final on = features.contains(feature);
      return MergeSemantics(
        child: Semantics(
          toggled: on,
          child: IslandButton(
            size: IslandSize.small,
            style: _pill(
              fill: on ? colors.toggleOnFill : null,
              ink: on ? colors.toggleOnInk : null,
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: on
                      ? colors.toggleOnBorder
                      : states.contains(WidgetState.pressed)
                      ? tokens.linkPressed
                      : states.contains(WidgetState.hovered)
                      ? tokens.linkHover
                      : colors.border,
                ),
              ),
            ),
            onPressed: () => onChanged(
              on ? features.difference({feature}) : {...features, feature},
            ),
            child: Text(switch (feature) {
              IslandChartCandleFeature.volume => strings.chartVolume,
              IslandChartCandleFeature.movingAverage =>
                strings.chartMovingAverage,
              IslandChartCandleFeature.drawing => strings.chartDrawing,
            }),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: strings.chartCandleTools,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: rule, bottom: rule),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: ExcludeSemantics(
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: () => setAll(!advanced),
                            child: CssLabel.text(
                              strings.chartAdvancedMode,
                              style: const TextStyle(
                                fontSize: 13,
                                height: kTextHeightNone,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IslandSwitch(
                      small: true,
                      showLabel: false,
                      label: strings.chartAdvancedMode,
                      value: advanced,
                      onChanged: setAll,
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: IslandChartCandleFeature.values
                      .map(toggle)
                      .toList(),
                ),
                ?drawing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Starts, leaves and undoes trend lines.
class _DrawingControls extends StatelessWidget {
  const _DrawingControls({
    required this.editing,
    required this.focusNode,
    required this.onToggle,
    required this.onUndo,
  });
  final bool editing;

  /// Focus of the start/cancel action, where drawing returns to.
  final FocusNode focusNode;
  final VoidCallback? onToggle, onUndo;

  @override
  Widget build(BuildContext context) {
    final strings = IslandLocalizations.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: strings.chartTrendLineTools,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          IslandButton(
            size: IslandSize.small,
            style: _CandleToolbar._pill(),
            focusNode: focusNode,
            icon: const IslandIcon(IslandGlyph.pencil, size: 15),
            onPressed: onToggle,
            child: Text(
              editing ? strings.chartCancelDrawing : strings.chartDrawTrendLine,
            ),
          ),
          IslandButton(
            variant: IslandButtonVariant.text,
            size: IslandSize.small,
            style: _CandleToolbar._pill(),
            icon: const IslandIcon(IslandGlyph.undo, size: 15),
            onPressed: onUndo,
            child: Text(strings.chartUndoTrendLine),
          ),
          if (editing)
            CssLabel.text(
              strings.chartDrawingHint,
              style: const TextStyle(fontSize: 12, height: kTextHeightNone),
            ),
        ],
      ),
    );
  }
}
