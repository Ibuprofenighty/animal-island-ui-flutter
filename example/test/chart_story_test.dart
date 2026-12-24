import 'dart:ui' as ui;

import 'support/gallery_fonts.dart';

import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:island_gallery/main.dart';
import 'package:island_gallery/pages/gallery.dart';
import 'package:island_gallery/pages/stories/chart/type_switcher.dart';
import 'package:island_gallery/pages/stories/chart/widgets.dart';
import 'package:island_gallery/shared/catalog.dart';
import 'package:island_gallery/shared/palette.dart';
import 'package:island_gallery/shared/story.dart';
import 'package:island_gallery/shared/theme.dart';

/// The per-type links, in the order of the type switcher.
const chartEntries = galleryLinkedPages;

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

Future<void> pumpRoute(WidgetTester t, String id, double width) async {
  final size = Size(width, width == 375 ? 812 : 1000);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: IslandLocalizations.delegates,
      supportedLocales: IslandLocalizations.supportedLocales,
      theme: galleryTheme(),
      home: MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: true),
        child: GalleryPage(
          key: ValueKey('$id-$width'),
          path: '/$id',
          onNavigate: (_) {},
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

/// The state demo chart of a type page, titled 岛屿{label}.
Finder mainChart(String label) => find.widgetWithText(IslandChart, '岛屿$label');

/// Scrolls to the middle: the type switcher covers the top of the page.
Future<void> reveal(WidgetTester t, Finder finder) async {
  await Scrollable.ensureVisible(t.element(finder), alignment: .5);
  await t.pumpAndSettle();
}

/// The type switcher and one of its buttons.
final switcher = find.byType(ChartTypeSwitcher);
Finder switchTo(String label) =>
    find.descendant(of: switcher, matching: find.text(label));

/// The whole application with its router, as a deep link reaches it.
Future<Future<void> Function(String)> pumpApp(
  WidgetTester t, {
  Size size = const Size(1440, 1000),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await t.pumpWidget(const IslandGallery());
  return (String path) async {
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': path}),
      ),
      (_) {},
    );
    await t.pumpAndSettle();
  };
}

ScrollPosition pagePosition(WidgetTester t) =>
    Scrollable.of(t.element(find.byType(ChartStickyLayout))).position;

/// First legend entry of exampleProps(type), the series or item name.
const firstLegend = {
  'column': '本周',
  'bar': '本周',
  'line': '本周',
  'area': '本周',
  'mount': '本周',
  'mix': '本周',
  'radar': '本月',
  'scatter': '海岸活动',
  'bubble': '海岸活动',
  'arcbar': '植树目标',
  'gauge': '岛屿舒适度',
  'candle': '集市价格（示例）',
  'time': '实时到访',
  'pie': '果园',
  'ring': '果园',
  'rose': '果园',
  'funnel': '果园',
  'map': '果园',
  'word': '海风',
};

/// Records where paragraphs are painted while they are alive.
class _BaselineCanvas extends Fake implements Canvas {
  final baselines = <double>[];
  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      baselines.add(offset.dy + paragraph.alphabeticBaseline);
  @override
  void noSuchMethod(Invocation invocation) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGalleryFonts);
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  test('the menu has one chart page; all 19 kinds are links to it', () {
    expect(galleryGroups['图表统计']!.map((e) => (e.id, e.label, e.isNew)), [
      ('charts', 'Chart 图表', true),
    ]);
    expect(
      {for (final entry in chartEntries) entry.id},
      {for (final type in IslandChartType.values) 'chart-${type.name}'},
    );
  });

  for (final width in [1440.0, 375.0]) {
    testWidgets('charts overview at $width: showcase and overview', (t) async {
      await pumpRoute(t, 'charts', width);
      expect(t.takeException(), isNull);
      for (final text in [
        '岛屿统计手账',
        '图表样式精选',
        '基础概览',
        '一周到访趋势',
        '岛屿分区占比',
        '每日活动参与',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(IslandChart), findsNWidgets(11));
      expect(find.text('选择图表类型'), findsNothing);
      expect(find.text('重播入场动画'), findsNothing);
      for (final label in ['柱状图', '折线图', '环形图', '条状图', '雷达图', '气泡图', '漏斗图']) {
        expect(find.text('更多$label示例'), findsOneWidget, reason: label);
      }
      expect(find.text('更多地图统计示例'), findsOneWidget);
    });

    for (final entry in chartEntries) {
      final type = entry.id.substring(6);
      testWidgets('${entry.id} at $width: reference sections render', (
        t,
      ) async {
        await pumpRoute(t, entry.id, width);
        expect(t.takeException(), isNull);
        final label = entry.title;
        for (final text in [
          '$label · 海岛统计',
          '样式与场景',
          '基础示例与状态切换',
          '岛屿$label',
          '新增示例：悬浮对比与锁定读数',
          '交互细节体验',
          '点击图形查看数据；点击图例隐藏或恢复系列。',
          '最近点击：尚未点击数据。Enter / 空格锁定，Esc 解除。',
          'API',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        final animated = const {'candle', 'gauge', 'arcbar'}.contains(type);
        final boundary = const {'column', 'bar', 'line', 'area'}.contains(type);
        expect(
          find.text('边界示例：负值、零值与缺测'),
          boundary ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('新增示例：圆润山峰'),
          type == 'mount' ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(IslandChart),
          findsNWidgets(
            4 +
                1 +
                1 +
                (boundary ? 1 : 0) +
                (type == 'mount' ? 2 : 0) +
                (animated ? 1 : 0),
          ),
        );
        expect(find.text('查看配置'), findsNWidgets(animated ? 5 : 4));
        // One example of each type replays its drawing.
        expect(find.text('重播入场动画'), findsOneWidget);
        for (final chart in find.byType(IslandChart).evaluate()) {
          final rect = t.getRect(find.byWidget(chart.widget));
          expect(rect.left, greaterThanOrEqualTo(0), reason: '$width');
          expect(rect.right, lessThanOrEqualTo(width), reason: '$width');
        }

        // Legend toggle (every family): hiding the first entry of the state
        // demo offers 恢复全部图例 in that chart.
        final legend = find.descendant(
          of: mainChart(label),
          matching: find.text(firstLegend[type]!),
        );
        await reveal(t, legend);
        await t.tap(legend);
        await t.pumpAndSettle();
        expect(
          find.descendant(of: mainChart(label), matching: find.text('恢复全部图例')),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('state buttons switch empty, loading and stacked states', (
    t,
  ) async {
    await pumpRoute(t, 'chart-column', 1440);
    await reveal(t, find.text('查看空态'));
    await t.tap(find.text('查看空态'));
    await t.pumpAndSettle();
    expect(
      find.descendant(of: mainChart('柱状图'), matching: find.text('暂无数据')),
      findsOneWidget,
    );
    await t.tap(find.text('恢复数据'));
    await t.tap(find.text('查看加载态'));
    await t.pumpAndSettle();
    expect(find.text('正在整理数据…'), findsOneWidget);
    await t.tap(find.text('结束加载'));
    await t.tap(find.text('切换堆叠'));
    await t.pumpAndSettle();
    expect(find.text('切换分组'), findsOneWidget);
    expect(find.text('正在整理数据…'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('activating a reading reports it; keyboard reading follows', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    await pumpRoute(t, 'chart-line', 1440);
    final reading = find.semantics.byPredicate(
      (node) =>
          node.label == '本周，周一，32' &&
          node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
    );
    await reveal(t, find.text('岛屿折线图'));
    t.semantics.tap(reading.first);
    await t.pumpAndSettle();
    expect(find.text('本周 / 周一：32'), findsOneWidget);

    // The interaction demo: a pointer press focuses the reading, then the
    // arrow key moves and Enter activates the next one.
    final last = find.bySemanticsLabel('本周，周一，32').last;
    await reveal(t, last);
    await t.tapAt(t.getCenter(last));
    await t.pumpAndSettle();
    expect(find.text('最近点击：本周 / 周一：32。Enter / 空格锁定，Esc 解除。'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('最近点击：本周 / 周二：46。Enter / 空格锁定，Esc 解除。'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('interaction switches show only meaningful controls', (t) async {
    await pumpRoute(t, 'chart-pie', 1440);
    expect(find.text('比例明细'), findsOneWidget);
    expect(find.text('同分类对比'), findsNothing);
    expect(find.text('坐标辅助线'), findsNothing);
    await pumpRoute(t, 'chart-scatter', 1440);
    expect(find.text('坐标辅助线'), findsOneWidget);
    expect(find.text('同分类对比'), findsNothing);
    await pumpRoute(t, 'chart-column', 1440);
    expect(find.textContaining('TooltipTrigger.axis'), findsOneWidget);
    final toggle = find.bySemanticsLabel('同分类对比');
    await reveal(t, toggle);
    expect(
      t.getSemantics(toggle).flagsCollection.isToggled,
      ui.Tristate.isTrue,
    );
    await t.tap(toggle);
    await t.pumpAndSettle();
    expect(
      t.getSemantics(toggle).flagsCollection.isToggled,
      ui.Tristate.isFalse,
    );
    expect(find.textContaining('TooltipTrigger.item'), findsOneWidget);
  });

  testWidgets('查看配置 reveals Dart for the drawn configuration', (t) async {
    final semantics = t.ensureSemantics();
    await pumpRoute(t, 'chart-column', 1440);
    final summary = find.text('查看配置').first;
    expect(
      t
          .getSemantics(find.bySemanticsLabel('查看配置').first)
          .flagsCollection
          .isExpanded,
      ui.Tristate.isFalse,
    );
    await reveal(t, summary);
    await t.tap(summary);
    await t.pumpAndSettle();
    final code = t
        .widgetList<IslandCodeBlock>(find.byType(IslandCodeBlock))
        .map((block) => block.code)
        .firstWhere((code) => code.contains("title: '彩色单柱 · 果园收成'"));
    expect(code, contains('IslandChartData.column('));
    expect(code, contains("categories: const ['苹果', '香梨', '蜜桃', '樱桃']"));
    expect(
      code,
      contains("IslandChartValue(64, name: '苹果', color: Color(0xff3d9e88))"),
    );
    expect(code, contains('legend: false'));
    expect(code, contains('showLabels: true'));
    expect(
      t
          .getSemantics(find.bySemanticsLabel('查看配置').first)
          .flagsCollection
          .isExpanded,
      ui.Tristate.isTrue,
    );
    // Library CodeBlock `margin: 1em 0` at 12px inside the clipped details
    // content, under the 8px `.code[open] summary` margin: measured 20px in
    // the local 4.1.1 demo.
    final block = find.byWidgetPredicate(
      (w) => w is IslandCodeBlock && w.code.contains('彩色单柱 · 果园收成'),
    );
    expect(
      t.widget<IslandCodeBlock>(block).margin,
      const EdgeInsets.symmetric(vertical: 12),
    );
    expect(
      t.getRect(block).top +
          12 -
          t
              .getRect(
                find.ancestor(
                  of: summary,
                  matching: find.byType(ChartPressable),
                ),
              )
              .bottom,
      moreOrLessEquals(20, epsilon: 0.01),
    );
    semantics.dispose();
  });

  testWidgets('type page blocks collapse their CSS margins as the reference '
      'does', (t) async {
    await pumpRoute(t, 'chart-column', 1440);
    // A StoryText line box is the CSS block; its paragraph is placed by the
    // browser baseline inside it and may overhang it, as inline content does.
    Finder block(Finder f) {
      final box = find.ancestor(of: f, matching: find.byType(StoryText));
      return box.evaluate().isEmpty ? f : box.first;
    }

    double top(Finder f) => t.getRect(block(f)).top;
    double bottom(Finder f) => t.getRect(block(f)).bottom;
    // .note (margin-bottom 20) -> .gallery (margin-top 24): 24.
    expect(
      top(find.text('样式与场景')) - bottom(find.textContaining('以下为虚构演示数据。')),
      moreOrLessEquals(24, epsilon: 0.01),
    );
    // Status .note (20) -> label (marginTop 20): 20.
    expect(
      top(find.text('边界示例：负值、零值与缺测')) -
          bottom(find.text('点击图形查看数据；点击图例隐藏或恢复系列。')),
      moreOrLessEquals(20, epsilon: 0.01),
    );
    // Boundary chart -> demo CodeBlock (marginTop 36): 36 above the 使用示例
    // tab (6px label padding).
    final tabs = find.text('使用示例');
    expect(tabs, findsNWidgets(2));
    expect(
      top(tabs.first) - 6 - bottom(find.widgetWithText(IslandChart, '盈余与支出')),
      moreOrLessEquals(36, epsilon: 0.01),
    );
    // CodeBlock 1em bottom -> .interaction-demo (margin 32, border 1,
    // padding-top 24).
    final blocks = find.descendant(
      of: find.byType(StoryCode),
      matching: find.byType(IslandCodeBlock),
    );
    expect(
      top(find.text('新增示例：悬浮对比与锁定读数')) - bottom(blocks.first),
      moreOrLessEquals(32 + 1 + 24, epsilon: 0.01),
    );
    // Interaction CodeBlock (1em) -> section end (32) -> ApiTable (24): 32.
    expect(
      top(find.text('API')) - 6 - bottom(blocks.last),
      moreOrLessEquals(32, epsilon: 0.01),
    );

    // Without a boundary demo the status note precedes the code block.
    await pumpRoute(t, 'chart-pie', 1440);
    expect(
      top(find.text('使用示例').first) -
          6 -
          bottom(find.text('点击图形查看数据；点击图例隐藏或恢复系列。')),
      moreOrLessEquals(36, epsilon: 0.01),
    );

    // Mount: the MountCurve gallery (margin-bottom 32) -> the style gallery
    // (margin-top 24): 32 below its rule, which sits 28px under the actions.
    await pumpRoute(t, 'chart-mount', 1440);
    expect(
      top(find.text('样式与场景')) -
          bottom(
            find.ancestor(
              of: find.text('查看圆润山峰配置'),
              matching: find.byType(ChartPressable),
            ),
          ),
      moreOrLessEquals(28 + 1 + 32, epsilon: 0.01),
    );
    expect(
      top(find.text('新增示例：圆润山峰')) - bottom(find.textContaining('以下为虚构演示数据。')),
      moreOrLessEquals(24, epsilon: 0.01),
    );
  });

  testWidgets('gallery inks are the reference theme variables, deepened to '
      '4.5:1 where they fail', (t) async {
    await pumpRoute(t, 'charts', 1440);
    Color ink(Finder f) =>
        (t.renderObject<RenderParagraph>(f).text as TextSpan).style!.color!;
    const white = GalleryPalette.demoSurface;
    final body = ink(find.textContaining('从趋势、构成到分布与转化。'));
    expect(body, GalleryPalette.chartGalleryBody);
    expect(contrast(body, white), greaterThanOrEqualTo(4.5));
    final link = ink(find.text('更多柱状图示例'));
    expect(link, GalleryPalette.chartActionInk);
    for (final surface in [white, GalleryPalette.chartActionHover]) {
      expect(contrast(link, surface), greaterThanOrEqualTo(4.5));
    }
    // `<details class="animal-code">` takes `--animal-text-color` #794f27.
    expect(ink(find.text('查看配置').first), GalleryPalette.demoStrongInk);
  });

  testWidgets('a line mixing Latin and CJK is as tall as an all-CJK line', (
    t,
  ) async {
    await pumpRoute(t, 'chart-radar', 1440);
    expect(
      t.getSize(find.text('将量程设为 0–5，适配同单位的评分数据。')).height,
      t.getSize(find.text('三个分区共用六个维度，可通过图例单独观察。')).height,
    );
    expect(
      t.getSize(find.textContaining('4 种独立示例')).height,
      moreOrLessEquals(13 * 1.8, epsilon: 0.5),
    );
  });

  testWidgets('a map region without data reads 星沙岛：暂无数据', (t) async {
    final semantics = t.ensureSemantics();
    await pumpRoute(t, 'chart-map', 1440);
    expect(find.bySemanticsLabel('星沙岛：暂无数据'), findsWidgets);
    semantics.dispose();
  });

  // Boxes measured in the local 4.1.1 demo at device pixel ratio 1.
  for (final (width, box, tops) in [
    (1440.0, const Rect.fromLTWH(272, 178, 1128, 103.594), [191.0, 233.797]),
    (
      375.0,
      const Rect.fromLTWH(16, 214, 343, 274.781),
      [227.0, 269.797, 312.594, 355.391, 398.188, 440.984],
    ),
  ]) {
    testWidgets('type switcher at $width: place, buttons and sticky offset', (
      t,
    ) async {
      final semantics = t.ensureSemantics();
      await pumpRoute(t, 'chart-gauge', width);
      final rect = t.getRect(switcher);
      expect(rect.left, box.left);
      expect(rect.top, moreOrLessEquals(box.top, epsilon: .1));
      expect(rect.width, box.width);
      expect(rect.height, moreOrLessEquals(box.height, epsilon: .1));
      final labels = ['全部', for (final entry in chartEntries) entry.title];
      final rows = <double>{};
      var left = double.infinity;
      for (final label in labels) {
        final pill = t.getRect(
          find
              .ancestor(
                of: switchTo(label),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(pill.height, moreOrLessEquals(34.797, epsilon: .01));
        if (pill.left < left) rows.add(pill.top);
        left = pill.left;
      }
      expect(rows, hasLength(tops.length));
      for (final (i, top) in rows.indexed) {
        expect(top, moreOrLessEquals(tops[i], epsilon: .1), reason: 'row $i');
      }
      expect(
        t
            .getSize(
              find
                  .ancestor(
                    of: switchTo('全部'),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .width,
        moreOrLessEquals(56, epsilon: .5),
      );
      // The panel follows 20px below.
      expect(
        t.getRect(find.byType(StoryPanel)).top - rect.bottom,
        moreOrLessEquals(20, epsilon: .01),
      );
      expect(
        [
          for (final label in labels)
            if (t
                    .getSemantics(
                      find.descendant(
                        of: switcher,
                        matching: find.bySemanticsLabel(label),
                      ),
                    )
                    .flagsCollection
                    .isSelected ==
                ui.Tristate.isTrue)
              label,
        ],
        ['仪表盘'],
      );

      // Scrolled: 12px under the window, or 8px under the 52px mobile bar.
      final panel = t.getRect(find.byType(StoryPanel)).top;
      pagePosition(t).jumpTo(700);
      await t.pumpAndSettle();
      expect(t.getRect(find.byType(StoryPanel)).top, panel - 700);
      expect(t.getRect(switcher).top, width == 375 ? 60 : 12);
      // It takes the pointer there, not the page under it.
      expect(switchTo('柱状图').hitTestable(), findsOneWidget);
      pagePosition(t).jumpTo(0);
      await t.pumpAndSettle();
      expect(t.getRect(switcher), rect);
      semantics.dispose();
    });
  }

  testWidgets('type switcher inks reach 4.5:1 in every state', (t) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await pumpRoute(t, 'chart-column', 1440);
    final pointer = await t.createGesture(kind: PointerDeviceKind.mouse);
    await pointer.addPointer(location: Offset.zero);
    addTearDown(pointer.removePointer);
    (Color, Color) pair(String label) {
      final box = t.widget<AnimatedContainer>(
        find
            .ancestor(
              of: switchTo(label),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final ink =
          (t.renderObject<RenderParagraph>(switchTo(label)).text as TextSpan)
              .style!
              .color!;
      return ((box.decoration! as BoxDecoration).color!, ink);
    }

    final rest = [pair('柱状图'), pair('条状图')];
    await pointer.moveTo(t.getCenter(switchTo('柱状图')));
    await t.pumpAndSettle();
    final activeHover = pair('柱状图');
    expect(activeHover.$1, GalleryPalette.chartSwitcherActiveHover);
    await pointer.moveTo(t.getCenter(switchTo('条状图')));
    await t.pumpAndSettle();
    final hover = pair('条状图');
    expect(hover.$2, IslandTokens.light.link);
    for (final (fill, ink) in [...rest, activeHover, hover]) {
      expect(contrast(fill, ink), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('the switcher, links and showcase links select a type of one '
      'page', (t) async {
    final push = await pumpApp(t);
    await push('/chart-column');
    expect(find.text('柱状图 · 海岛统计'), findsOneWidget);
    final page = t.element(find.byType(ChartStickyLayout));

    // A demo state stays on the page while the type changes, as the
    // reference keeps its page component; the page returns to the top.
    await reveal(t, find.text('查看空态'));
    await t.tap(find.text('查看空态'));
    await t.pumpAndSettle();
    await reveal(t, find.text('切换堆叠'));
    await t.tap(find.text('切换堆叠'));
    await t.pumpAndSettle();
    expect(pagePosition(t).pixels, greaterThan(0));
    await t.tap(switchTo('条状图'));
    await t.pumpAndSettle();
    expect(find.text('条状图 · 海岛统计'), findsOneWidget);
    expect(find.text('柱状图 · 海岛统计'), findsNothing);
    expect(find.text('恢复数据'), findsOneWidget);
    expect(find.text('切换分组'), findsOneWidget);
    expect(pagePosition(t).pixels, 0);
    expect(t.element(find.byType(ChartStickyLayout)), same(page));
    final router =
        Router.of(page).routerDelegate.currentConfiguration as String;
    expect(router, '/chart-bar');

    // Leaving for the overview or another page drops it.
    await t.tap(switchTo('全部'));
    await t.pumpAndSettle();
    expect(find.text('岛屿统计手账'), findsOneWidget);
    await push('/chart-bar');
    expect(find.text('查看空态'), findsOneWidget);

    await push('/charts');
    final link = find.text('更多漏斗图示例');
    await reveal(t, link);
    await t.tap(link);
    await t.pumpAndSettle();
    expect(find.text('漏斗图 · 海岛统计'), findsOneWidget);

    // Keyboard: Space on a focused link does not follow it; Enter does.
    await push('/charts');
    await reveal(t, link);
    Focus.of(t.element(link)).requestFocus();
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pumpAndSettle();
    expect(find.text('漏斗图 · 海岛统计'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('漏斗图 · 海岛统计'), findsOneWidget);

    await push('/chart-unknown');
    expect(find.text('页面不存在'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a target reached backwards by keyboard is not left under the '
      'switcher', (t) async {
    await pumpRoute(t, 'chart-column', 375);
    await reveal(t, find.text('切换堆叠'));
    Focus.of(t.element(find.text('切换堆叠'))).requestFocus();
    await t.pump();
    for (var i = 0; i < 12; i++) {
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      final node = FocusManager.instance.primaryFocus!;
      if (node.context!.findAncestorWidgetOfExactType<ChartTypeSwitcher>() !=
          null) {
        break;
      }
      expect(
        node.rect.top,
        greaterThanOrEqualTo(t.getRect(switcher).bottom),
        reason: 'stop $i ${node.debugLabel}',
      );
    }
  });

  testWidgets('candle page: market data with all tools, volume example and '
      'tool rows of the API', (t) async {
    await pumpRoute(t, 'chart-candle', 1440);
    IslandChart chart(String title) =>
        t.widget(find.widgetWithText(IslandChart, title));
    final market = chart('海岛航运 · 日 K');
    expect(market.initialCandleFeatures, IslandChartCandleFeature.values);
    expect(market.height, 380);
    expect(chart('局部量程 · 平稳交易').initialCandleFeatures, {
      IslandChartCandleFeature.volume,
    });
    expect(chart('岛屿K线图').initialCandleFeatures, isEmpty);
    expect(
      find.text('以下为虚构演示数据。查看开收盘与高低价，可叠加 5 期均线、成交量副图和手绘趋势线。'),
      findsOneWidget,
    );
    for (final name in [
      'IslandChartCandle.volume',
      'initialCandleFeatures',
      'candleFeatures',
      'onCandleFeaturesChanged',
      'entryDuration',
      'gaugeNeedleDuration',
      'arcProgressDuration',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    final summary = find.text('查看配置').first;
    await reveal(t, summary);
    await t.tap(summary);
    await t.pumpAndSettle();
    final code = t
        .widgetList<IslandCodeBlock>(find.byType(IslandCodeBlock))
        .map((block) => block.code)
        .firstWhere((code) => code.contains('海岛航运 · 日 K'));
    expect(
      code,
      contains(
        'initialCandleFeatures: IslandChartCandleFeature.values.toSet()',
      ),
    );
    expect(code, contains("high: 103.1, volume: 18400, name: '07/13')"));
    expect('IslandChartCandle('.allMatches(code), hasLength(30));

    await pumpRoute(t, 'chart-column', 1440);
    expect(find.text('candleFeatures'), findsNothing);
  });

  // Baselines of the texts of a chart's plot, in paint order.
  List<double> baselines(WidgetTester t, Finder chart) {
    final plot = find.descendant(
      of: chart,
      matching: find.byWidgetPredicate(
        (w) =>
            w is CustomPaint && '${w.painter.runtimeType}' == '_ChartPainter',
      ),
    );
    final canvas = _BaselineCanvas();
    t.widget<CustomPaint>(plot).painter!.paint(canvas, t.getSize(plot));
    return canvas.baselines;
  }

  testWidgets('words and the ring centre sit on the central baseline of the '
      'primary font', (t) async {
    // Reference `dominant-baseline: central`, measured in Chrome on the local
    // 4.1.1 demo: 海风 at 44px is centred at y 120 in a 60px box (ascent 44,
    // descent 16), so its baseline is at 134; 24px and 12px ring texts have
    // theirs 8 and 4 below their points.
    await pumpRoute(t, 'chart-word', 1440);
    final cloud = find.byType(IslandChart).first;
    expect(baselines(t, cloud).first, closeTo(134, .01));

    await pumpRoute(t, 'chart-ring', 1440);
    final ring = baselines(t, find.byType(IslandChart).first);
    // `220` around y 112 and 合计 around y 136.
    expect(ring, containsAll([closeTo(120, .01), closeTo(140, .01)]));
  });

  testWidgets('a locked tooltip has the reference size and one baseline for '
      'its name and 已锁定', (t) async {
    final semantics = t.ensureSemantics();
    await pumpRoute(t, 'chart-column', 1440);
    final chart = mainChart('柱状图');
    await reveal(t, chart);
    t.semantics.tap(
      find.semantics
          .byPredicate((node) => RegExp('^本周，周六，').hasMatch(node.label))
          .first,
    );
    await t.pumpAndSettle();
    final locked = find.descendant(of: chart, matching: find.text('已锁定'));
    expect(locked, findsOneWidget);
    final panel = find
        .ancestor(of: locked, matching: find.byType(SingleChildScrollView))
        .first;
    // Measured in the local 4.1.1 demo: 260 wide; a 20.8px name line, 19.2px
    // rows 10px apart and a 17.6px hint line, whatever font draws them.
    final rows =
        t
            .widgetList(
              find.descendant(of: panel, matching: find.byType(Expanded)),
            )
            .length ~/
        2;
    expect(t.getSize(panel).width, 260);
    expect(
      t.getSize(panel).height,
      closeTo(28 + 29.797 + rows * 29.1875 + 38.594, .02),
    );
    double baseline(Finder text) =>
        t.getTopLeft(text).dy +
        (t.renderObject(
          find.descendant(of: text, matching: find.byType(RichText)),
        ) as RenderParagraph).getDryBaseline(
          BoxConstraints.loose(t.getSize(text)),
          TextBaseline.alphabetic,
        )!;
    final name = find.descendant(of: panel, matching: find.text('周六'));
    expect(baseline(locked), closeTo(baseline(name), .01));
    semantics.dispose();
  });

  testWidgets('the 查看数据 marker is the native disclosure triangle', (t) async {
    await pumpRoute(t, 'chart-ring', 1440);
    // Chrome at 12px: a 7.92px box and .4em before the label (12.7px in all).
    final label = find.textContaining('查看数据').first;
    final marker = find
        .descendant(
          of: find.ancestor(of: label, matching: find.byType(Row)).first,
          matching: find.byType(CustomPaint),
        )
        .first;
    final box = t.getRect(marker);
    expect(box.width, closeTo(7.92, .01));
    expect(t.getTopLeft(label).dx - box.left, closeTo(12.72, .01));
    final row = t.getRect(
      find.ancestor(of: label, matching: find.byType(Row)).first,
    );
    expect(box.top - row.top, closeTo(6.3, .01));
    expect(
      marker,
      paints..path(
        includes: [const Offset(.2, 4), const Offset(6.6, 3.96)],
        excludes: [const Offset(7, 3.96), const Offset(4, .5)],
      ),
    );
  });

  testWidgets('a 更多…示例 link is underlined 4px under its baseline', (t) async {
    await pumpRoute(t, 'charts', 1440);
    final link = find.textContaining('更多柱状图').first;
    expect(
      t.widget<Text>(link).textSpan!.style!.decoration,
      isNot(TextDecoration.underline),
    );
    final line = find.ancestor(of: link, matching: find.byType(StoryText));
    // Reference `text-underline-offset: 4px` at 12px / 1.6: the baseline is 13
    // down the 19.2px line, the 1px underline starts at 17 and spans the text.
    final box = t.getRect(line);
    final shift = (box.top + 13).roundToDouble() - box.top - 13;
    expect(
      line,
      paints..rect(
        rect: Rect.fromLTWH(0, 17 + shift, box.width, 1),
        color: GalleryPalette.chartActionInk,
      ),
    );
  });

  testWidgets('required rows carry the reference mark and default', (t) async {
    await pumpRoute(t, 'chart-pie', 1440);
    final api = t.widget<StoryApi>(find.byType(StoryApi));
    expect(
      [
        for (final row in api.rows)
          if (row.$1.endsWith(' *')) (row.$1, row.$4),
      ],
      [('data *', '-'), ('series *', '-')],
    );
    await pumpRoute(t, 'scrollbar', 1440);
    expect(t.widget<StoryApi>(find.byType(StoryApi)).rows.last.$1, 'child *');
    expect(find.text('必填'), findsNothing);
  });

  testWidgets('reading demos step the value and switch the update duration', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    await pumpRoute(t, 'chart-arcbar', 1440);
    final demo = find.widgetWithText(IslandChart, '果园采收进度');
    IslandChart chart() => t.widget(demo);
    // The arc announces the current step.
    Finder reading(int value) => find.descendant(
      of: demo,
      matching: find.bySemanticsLabel(RegExp('，$value%\$')),
    );
    expect(reading(25), findsWidgets);
    expect(chart().arcProgressDuration, isNull);
    for (final next in [85, 0, 25]) {
      final button = find.text('切换至 $next%');
      await reveal(t, button);
      await t.tap(button);
      await t.pumpAndSettle();
      expect(reading(next), findsWidgets);
    }
    Future<void> choose(String from, String to) async {
      await reveal(t, find.text(from));
      await t.tap(find.text(from));
      await t.pumpAndSettle();
      await t.tap(find.text(to).last);
      await t.pumpAndSettle();
    }

    await choose('读数更新 · 350 ms', '读数更新 · 900 ms');
    expect(chart().arcProgressDuration, const Duration(milliseconds: 900));
    final first = t.element(demo);
    await choose('入场 · 默认', '入场 · 1.2 秒');
    expect(chart().entryDuration, const Duration(milliseconds: 1200));
    expect(t.element(demo), isNot(same(first)));
    final second = t.element(demo);
    await reveal(t, find.text('重播入场动画'));
    await t.tap(find.text('重播入场动画'));
    await t.pumpAndSettle();
    expect(t.element(demo), isNot(same(second)));
    await choose('读数更新 · 900 ms', '关闭圆弧动画');
    expect(chart().arcProgressDuration, Duration.zero);
    expect(chart().entryDuration, Duration.zero);
    expect(find.text('重播入场动画'), findsNothing);
    semantics.dispose();
  });
}
