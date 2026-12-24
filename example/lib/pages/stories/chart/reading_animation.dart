import 'package:flutter/material.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import 'example.dart';
import 'spec.dart';
import 'widgets.dart';

/// Reference `ReadingAnimationDemo`: a gauge or progress arc whose reading
/// and update duration the visitor switches.
class ReadingAnimationDemo extends StatefulWidget {
  const ReadingAnimationDemo({super.key, required this.type});
  final IslandChartType type;
  @override
  State<ReadingAnimationDemo> createState() => _ReadingAnimationDemoState();
}

class _ReadingAnimationDemoState extends State<ReadingAnimationDemo> {
  int step = 0;
  String duration = 'default';

  @override
  Widget build(BuildContext context) {
    final gauge = widget.type == IslandChartType.gauge;
    final levels = gauge ? const [25.0, 85.0] : const [25.0, 85.0, 0.0];
    final next = (step + 1) % levels.length;
    final tool = gauge ? '指针动画' : '圆弧动画';
    final off = duration == 'off';
    // Reference `animation: false` switches the drawing off as well.
    final update = switch (duration) {
      'slow' => const Duration(milliseconds: 900),
      'off' => Duration.zero,
      _ => null,
    };
    return ChartGalleryItem(
      replayable: !off,
      example: ChartExample(
        widget.type.name,
        gauge ? '蓄水池水位' : '果园采收进度',
        gauge ? '指针从零刻度转到当前水位，切换按钮可更新读数。' : '圆弧从零增长到当前进度，切换按钮可更新或归零。',
        ChartSpec(
          widget.type,
          height: 260,
          legend: false,
          series: [
            IslandChartSeries.values(gauge ? '水位' : '采收进度', [levels[step]]),
          ],
          format: ChartFormat.percent,
          entryDuration: off ? Duration.zero : null,
          gaugeNeedleDuration: gauge ? update : null,
          arcProgressDuration: gauge ? null : update,
        ),
      ),
      controls: ChartActionRow(
        children: [
          IslandButton(
            size: IslandSize.small,
            onPressed: () => setState(() => step = next),
            child: Text('切换至 ${plainNumber(levels[next])}%'),
          ),
          IslandSelect<String>(
            label: '$tool时长',
            // The reference trigger grows with its text from 140px, to 157px
            // at its inherited 12px. The library trigger text is 14px: 172.
            width: off ? null : 172,
            options: [
              const IslandOption(value: 'default', label: '读数更新 · 350 ms'),
              const IslandOption(value: 'slow', label: '读数更新 · 900 ms'),
              IslandOption(value: 'off', label: '关闭$tool'),
            ],
            value: duration,
            onChanged: (value) => setState(() => duration = value ?? duration),
          ),
        ],
      ),
    );
  }
}
