import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import '../../shared/story.dart';
import '../../shared/theme.dart';
import '../../shared/icon_labels.dart';
import '../../shared/palette.dart';

class IconStory extends StatelessWidget {
  const IconStory({super.key});
  @override
  Widget build(BuildContext context) => StoryPanel(
    title: 'Icon',
    tags: const ["naive-icons"],
    children: [
      const StoryLabel(
        '图标来自 naive-icons —— 手绘 naive folk art 风格的 SVG 图标库，原创图标；Flutter 包已内置固定版本资源。',
        spaceAfter: 0,
        links: {'naive-icons': 'https://github.com/guokaigdg/naive-icons'},
      ),
      const StoryCode(
        'dependencies:\n  animal_island_ui:\n    path: ../animal_island_ui',
        label: '安装',
      ),
      const StoryLabel(
        '文档与完整示例参考 https://github.com/guokaigdg/naive-icons',
        links: {
          'https://github.com/guokaigdg/naive-icons':
              'https://github.com/guokaigdg/naive-icons',
        },
      ),
      const StoryLabel('基础用法', spaceBefore: 0),
      Wrap(
        spacing: 20,
        runSpacing: 20,
        children: [
          for (final icon in [
            IslandGlyph.flower,
            IslandGlyph.mic,
            IslandGlyph.star,
            IslandGlyph.sun,
            IslandGlyph.umbrella,
            IslandGlyph.wifi,
            IslandGlyph.map,
            IslandGlyph.camera,
          ])
            IslandIcon(icon, size: 32),
        ],
      ),
      const StoryLabel('size 尺寸'),
      const Row(
        spacing: 20,
        children: [
          IslandIcon(IslandGlyph.heart, size: 16),
          IslandIcon(IslandGlyph.heart),
          IslandIcon(IslandGlyph.heart, size: 32),
          IslandIcon(IslandGlyph.heart, size: 48),
        ],
      ),
      const StoryLabel('color / strokeWidth 自定义'),
      const Row(
        spacing: 20,
        children: [
          IslandIcon(
            IslandGlyph.coffee,
            size: 32,
            color: GalleryPalette.iconDemoCoffee,
            strokeWidth: 3,
          ),
          IslandIcon(
            IslandGlyph.cherry,
            size: 32,
            color: GalleryPalette.iconDemoCherry,
            strokeWidth: 3,
          ),
          IslandIcon(
            IslandGlyph.bulb,
            size: 32,
            color: GalleryPalette.iconDemoBulb,
            strokeWidth: 3,
          ),
        ],
      ),
      const StoryLabel('全部图标', strutStyle: storyCaptionStrut),
      RepaintBoundary(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            border: Border.all(color: GalleryPalette.rule),
            borderRadius: BorderRadius.circular(12),
          ),
          child: LayoutBuilder(
            builder: (_, constraints) {
              final count = ((constraints.maxWidth + 14) / 134).floor().clamp(
                1,
                20,
              );
              final width = (constraints.maxWidth - (count - 1) * 14) / count;
              return _IconGrid(columns: count, tileWidth: width);
            },
          ),
        ),
      ),
      // Reference: the 使用示例 label, then the demo CodeBlock with its own tab
      // label; the label's 20px margin collapses into the block's 36px.
      const StoryLabel('使用示例', strutStyle: storyCaptionStrut, spaceAfter: 0),
      const StoryCode(
        "const IslandIcon(IslandGlyph.flower, size: 32, color: Color(0xffe05260), strokeWidth: 3)",
      ),
      const StoryApi(
        rows: [
          ('glyph', '固定图标标识', 'IslandGlyph', 'required'),
          ('size', '宽高相等', 'double', '24'),
          ('color', '必要描边继承；有填色内部颜色保留', 'Color?', 'IconTheme'),
          ('strokeWidth', '按设计比例缩放全部描边', 'double', '3.5'),
          ('semanticLabel', '有意义图标的名称；null 为装饰', 'String?', 'null'),
        ],
      ),
    ],
  );
}

final List<IslandGlyph> _sortedGlyphs = List<IslandGlyph>.unmodifiable(
  List<IslandGlyph>.of(IslandGlyph.values)
    ..sort((a, b) => '${a.name}Icon'.compareTo('${b.name}Icon')),
);

/// Lays the catalogue out as rows that each paint into their own layer, and
/// mounts a row's SVG glyphs the first time it comes near the ancestor scroll
/// viewport. A mounted row stays mounted, so scrolling neither rebuilds nor
/// relays out the grid, and `/icon` still opens without decoding every glyph.
/// Tile text and geometry are in place from the first frame.
class _IconGrid extends StatefulWidget {
  const _IconGrid({required this.columns, required this.tileWidth});
  final int columns;
  final double tileWidth;
  @override
  State<_IconGrid> createState() => _IconGridState();
}

class _IconGridState extends State<_IconGrid> {
  static const _bufferRows = 4;

  ScrollPosition? _position;
  bool _pendingMeasure = false;
  late List<ValueNotifier<bool>> _rows = _newRows();

  int get _rowCount => (_sortedGlyphs.length / widget.columns).ceil();

  List<ValueNotifier<bool>> _newRows() =>
      List.generate(_rowCount, (_) => ValueNotifier(false));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (_position != next) {
      _position?.removeListener(_mountVisibleRows);
      _position = next;
      _position?.addListener(_mountVisibleRows);
    }
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(_IconGrid old) {
    super.didUpdateWidget(old);
    if (old.columns != widget.columns) {
      // Rows hold different glyphs now; mounted glyphs stay mounted.
      final mounted = <int>{
        for (var row = 0; row < _rows.length; row++)
          if (_rows[row].value)
            for (var i = 0; i < old.columns; i++) row * old.columns + i,
      };
      for (final row in _rows) {
        row.dispose();
      }
      _rows = _newRows();
      for (final index in mounted) {
        if (index < _sortedGlyphs.length) {
          _rows[index ~/ widget.columns].value = true;
        }
      }
    }
    if (old.columns != widget.columns || old.tileWidth != widget.tileWidth) {
      _scheduleMeasure();
    }
  }

  void _scheduleMeasure() {
    if (_pendingMeasure) return;
    _pendingMeasure = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingMeasure = false;
      if (mounted) _mountVisibleRows();
    });
  }

  void _mountVisibleRows() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final viewport =
        Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    final inViewport = viewport != null && viewport.attached;
    final viewportHeight = inViewport
        ? viewport.size.height
        : MediaQuery.sizeOf(context).height;
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    final rows = _rows.length;
    if (rows == 0 || box.size.height <= 0) return;
    final rowPitch = (box.size.height + 14) / rows;
    final first = ((-top / rowPitch).floor() - _bufferRows).clamp(0, rows - 1);
    final last = (((viewportHeight - top) / rowPitch).ceil() + _bufferRows)
        .clamp(0, rows - 1);
    for (var row = first; row <= last; row++) {
      _rows[row].value = true;
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_mountVisibleRows);
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cols = widget.columns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        for (var row = 0; row < _rows.length; row++)
          RepaintBoundary(
            child: ValueListenableBuilder<bool>(
              valueListenable: _rows[row],
              builder: (_, mountGlyphs, _) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  for (
                    var i = row * cols;
                    i < math.min((row + 1) * cols, _sortedGlyphs.length);
                    i++
                  )
                    SizedBox(
                      width: widget.tileWidth,
                      child: _IconTile(
                        _sortedGlyphs[i],
                        mountGlyph: mountGlyphs,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _IconTile extends StatefulWidget {
  const _IconTile(this.glyph, {required this.mountGlyph});
  final IslandGlyph glyph;
  final bool mountGlyph;
  @override
  State<_IconTile> createState() => _IconTileState();
}

class _IconTileState extends State<_IconTile> {
  bool hover = false;
  bool interacted = false;

  @override
  Widget build(BuildContext context) {
    final name = widget.glyph.name;
    final title = name[0].toUpperCase() + name.substring(1);
    final decoration = BoxDecoration(
      color: hover ? GalleryPalette.iconTileHover : GalleryPalette.iconTile,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: hover ? GalleryPalette.iconTileHoverBorder : Colors.transparent,
      ),
    );
    final content = Column(
      spacing: 8,
      children: [
        // Tight constraints keep a glyph mount from relaying out the row.
        SizedBox.square(
          dimension: 45,
          child: widget.mountGlyph ? IslandIcon(widget.glyph, size: 45) : null,
        ),
        Text(
          '${title}Icon',
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          strutStyle: const StrutStyle(
            fontSize: 11,
            height: 13 / 11,
            forceStrutHeight: true,
          ),
          style: const TextStyle(
            fontSize: 11,
            fontFamily: IslandTheme.codeFontFamily,
            height: 13 / 11,
            letterSpacing: 0,
            color: GalleryPalette.iconTileName,
          ),
        ),
        Text(
          iconLabels[name] ?? title,
          strutStyle: _cjkPattern.hasMatch(iconLabels[name] ?? title)
              ? galleryNormalLine(13)
              : const StrutStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  forceStrutHeight: true,
                ),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: GalleryPalette.storyInk,
          ),
        ),
      ],
    );
    const tilePadding = EdgeInsets.symmetric(horizontal: 6, vertical: 14);
    Widget tile;
    if (!interacted) {
      tile = DecoratedBox(
        decoration: decoration,
        // The transparent 1px border takes room, as in the reference (124px
        // tiles, a 138px row pitch); a DecoratedBox does not add it.
        child: Padding(
          padding: tilePadding + const EdgeInsets.all(1),
          child: content,
        ),
      );
    } else {
      final duration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150);
      tile = TweenAnimationBuilder<Matrix4>(
        tween: Matrix4Tween(
          end: Matrix4.translationValues(0, hover ? -2 : 0, 0),
        ),
        duration: duration,
        curve: Curves.ease,
        builder: (_, matrix, child) => Transform(
          transform: matrix,
          // Resample only between device pixels; an unmoved tile paints
          // directly.
          filterQuality: _onDevicePixel(matrix.storage[13], context)
              ? null
              : FilterQuality.low,
          child: child,
        ),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.ease,
          padding: tilePadding,
          decoration: decoration,
          child: content,
        ),
      );
    }
    return MouseRegion(
      onEnter: (_) => setState(() {
        interacted = true;
        hover = true;
      }),
      onExit: (_) => setState(() => hover = false),
      child: tile,
    );
  }
}

bool _onDevicePixel(double offset, BuildContext context) {
  final device = offset * MediaQuery.devicePixelRatioOf(context);
  return device == device.roundToDouble();
}

final RegExp _cjkPattern = RegExp(r'[\u3400-\u9fff]');
