import 'package:flutter/material.dart';
import 'package:animal_island_ui/animal_island_ui.dart';

import '../../shared/story.dart';
import '../../shared/palette.dart';
import '../../shared/theme.dart';

/// Chrome's control font on Windows: Arial, here the metric-compatible Arimo.
const GalleryFontMetrics _controlMetrics = (ascent: .905, descent: .212);

/// The line of an empty native text field, also under a CJK placeholder.
final _controlLine = galleryNormalLine(
  13.333333,
  font: _controlMetrics,
  fallback: null,
);

class CursorStory extends StatelessWidget {
  const CursorStory({super.key});
  Widget box(Widget child) => StoryDemoBox(
    dashed: true,
    padding: const EdgeInsets.all(25),
    child: DefaultTextStyle.merge(
      style: const TextStyle(fontSize: 16, height: kTextHeightNone),
      child: child,
    ),
  );
  Widget nativeButton(String label, double width, {required bool enabled}) =>
      SizedBox(
        width: width,
        height: 25,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const RoundedRectangleBorder(),
            // Chrome UA buttons paint a 1px border; disabled ones use the
            // pale UA composites measured on the demo box.
            side: BorderSide(
              color: enabled
                  ? GalleryPalette.nativeControlBorder
                  : GalleryPalette.nativeDisabledBorder,
            ),
            backgroundColor: GalleryPalette.nativeControlFill,
            disabledBackgroundColor: GalleryPalette.nativeDisabledFill,
            foregroundColor: GalleryPalette.nativeButtonText,
            disabledForegroundColor: GalleryPalette.nativeDisabledText,
            // Bundled metric-compatible Arimo stands in for the UA Arial.
            // It must be the primary family: an unbundled 'Arial' resolves to
            // the host default face before any fallback (test-font boxes in
            // the harness, no Arial on Web), so Latin never reached Arimo.
            textStyle: const TextStyle(
              fontFamily: 'IslandGalleryControls',
              fontFamilyFallback: galleryCjkFallback,
              fontSize: 13.333333,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
          ),
          onPressed: enabled ? () {} : null,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            strutStyle: galleryNormalLine(13.333333, font: _controlMetrics),
          ),
        ),
      );
  Widget intro(BuildContext context) {
    // UA monospace `<code>`: 13/16 of the inherited 14px label size.
    final code = TextStyle(
      fontSize: 14 * 13 / 16,
      fontFamily: IslandTheme.codeFontFamily,
      // The paragraph's weight, named: see StoryLabel's code spans.
      fontWeight: FontWeight.w500,
      fontFamilyFallback: DefaultTextStyle.of(context).style.fontFamilyFallback,
    );
    TextSpan c(String text) => TextSpan(text: text, style: code);
    // Reference <p style={labelStyle}> with inline <code> spans.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Cursor 将鼠标光标替换为自定义图标，提供 '),
            c('arrow'),
            const TextSpan(text: '（手指箭头）与 '),
            c('raindrop'),
            const TextSpan(text: '（蓝色雨滴）两种风格。默认 '),
            c('forceAll=true'),
            const TextSpan(text: ' 全覆盖所有后代；'),
            c('forceAll=false'),
            const TextSpan(text: ' 保留子控件的 pointer / text / not-allowed 语义。'),
          ],
        ),
        strutStyle: galleryNormalLine(14),
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: kTextHeightNone,
          color: IslandTokens.light.muted,
        ),
      ),
    );
  }

  // Reference section root is a `demo-raindrop-zone`: the panel shows the
  // raindrop cursor; each preview IslandCursor keeps its own cursor. The zone
  // only changes `cursor:`, so the page's selection style continues inside
  // it; only the raindrop preview box resets selection, as `.animal-cursor`.
  @override
  Widget build(BuildContext context) {
    final page = DefaultSelectionStyle.of(context);
    return IslandCursor(
      variant: IslandCursorVariant.raindrop,
      child: DefaultSelectionStyle.merge(
        selectionColor: page.selectionColor,
        child: panel(context),
      ),
    );
  }

  Widget panel(BuildContext context) => StoryPanel(
    title: 'Cursor',
    tags: const ["光标"],
    children: [
      intro(context),
      const StoryLabel('type="default"（默认）：手指箭头'),
      // Reference flex box: the anonymous text item sits at the start.
      IslandCursor(child: box(const StoryText('鼠标移入此区域将显示自定义光标'))),
      const StoryLabel('type="raindrop"：蓝色雨滴'),
      IslandCursor(
        variant: IslandCursorVariant.raindrop,
        child: box(const StoryText('鼠标移入此区域将显示雨滴光标')),
      ),
      const StoryLabel('forceAll=false：保留原生光标语义'),
      IslandCursor(
        forceAll: false,
        child: box(
          Column(
            spacing: 12,
            children: [
              const StoryText('鼠标移入此区域，交互元素恢复语义光标'),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                children: [
                  SizedBox(
                    width: 97.9375,
                    height: 25,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: GalleryPalette.nativeLink,
                      ),
                      onPressed: () {},
                      child: Text(
                        '链接 (pointer)',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        strutStyle: galleryNormalLine(16),
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0,
                          fontSize: 16,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                  nativeButton('按钮 (pointer)', 96, enabled: true),
                  MouseRegion(
                    cursor: SystemMouseCursors.forbidden,
                    child: nativeButton(
                      '禁用 (not-allowed)',
                      123.421875,
                      enabled: false,
                    ),
                  ),
                  SizedBox(
                    width: 189,
                    height: 27,
                    child: TextField(
                      style: TextStyle(
                        fontFamily: 'IslandGalleryControls',
                        fontFamilyFallback: galleryCjkFallback,
                        fontSize: 13.333333,
                        height: 15 / 13.333333,
                        color: IslandTokens.light.ink,
                      ),
                      strutStyle: _controlLine,
                      decoration: InputDecoration(
                        constraints: const BoxConstraints.tightFor(height: 27),
                        hint: StoryText(
                          '输入框 (text)',
                          strutStyle: _controlLine,
                          style: TextStyle(
                            fontFamily: 'IslandGalleryControls',
                            fontFamilyFallback: galleryCjkFallback,
                            fontSize: 13.333333,
                            height: kTextHeightNone,
                            color: IslandTokens.light.muted,
                          ),
                        ),
                        isDense: true,
                        isCollapsed: false,
                        visualDensity: VisualDensity.standard,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        filled: true,
                        fillColor: GalleryPalette.nativeInputFill,
                        border: const OutlineInputBorder(
                          gapPadding: 0,
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(
                            color: GalleryPalette.nativeControlBorder,
                          ),
                        ),
                        enabledBorder: const OutlineInputBorder(
                          gapPadding: 0,
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(
                            color: GalleryPalette.nativeControlBorder,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          gapPadding: 0,
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(
                            color: IslandTokens.light.focus,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SelectableText(
                    '可选中文本 (默认)',
                    strutStyle: galleryNormalLine(16),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const StoryCode("""IslandCursor(child: content)
IslandCursor(variant: IslandCursorVariant.raindrop, child: content)
IslandCursor(forceAll: false, child: Column(children: [
  IslandButton(onPressed: action, child: Text('保留 pointer')),
  TextField(), // keeps its text cursor
]))"""),
      const StoryApi(
        rows: [
          ('variant', '手指箭头 / 蓝色雨滴', 'IslandCursorVariant', 'arrow'),
          ('forceAll', '强制覆盖；false 保留子控件光标', 'bool', 'true'),
          ('child *', '保持手势与焦点的子树', 'Widget', '—'),
        ],
      ),
    ],
  );
}
